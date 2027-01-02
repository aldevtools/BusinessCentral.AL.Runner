//! The cross-app order of table extension insert and modify triggers (`ext_validate_order.rs` `Session::ext_triggers_in_order`):
//! one list of the table's extensions for every placement (assumption `cross-app-table-ext-trigger-order`: the apps that hold
//! an extension, dependencies first, ascending app id; corpus PRs 1802 and 1812 and 2284 measure the cells). A run whose
//! bodies with code run in another order than main's id order is flagged with that assumption, never clean, whatever the
//! placement; the order no longer reads `table-ext-same-dependency-app`.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_sema::workspace::{AppKind, AppSource};

const A: &str = "a0000000-0000-0000-0000-000000000001";
const B: &str = "b0000000-0000-0000-0000-000000000002";
const W: &str = "c0000000-0000-0000-0000-000000000003";
const W2: &str = "d0000000-0000-0000-0000-000000000004";

const TABLE: &str = r#"
table 50100 "XO Row"
{
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}
codeunit 50101 "XO Log"
{
    SingleInstance = true;
    var L: Text;
    procedure Add(T: Text) begin L += T + ';'; end;
    procedure Get(): Text begin exit(L); end;
}
"#;

fn ext(id: u32, tag: &str) -> String {
    format!(
        r#"tableextension {id} "XO Ext {tag}" extends "XO Row"
{{
    trigger OnInsert() var Log: Codeunit "XO Log"; begin Log.Add('{tag}'); end;
    trigger OnModify() var Log: Codeunit "XO Log"; begin Log.Add('{tag}'); end;
}}
"#
    )
}

/// B's extension with the triggers of [`ext`], their bodies empty.
const EMPTY_B_EXT: &str = r#"
tableextension 50200 "XO Ext B" extends "XO Row"
{
    trigger OnInsert() begin end;
    trigger OnModify() begin end;
}
"#;

const RUN: &str = r#"
codeunit 50051 "XO Run"
{
    procedure Go(): Text
    var R: Record "XO Row"; Log: Codeunit "XO Log";
    begin
        R."Entry No." := 1;
        R.Insert(true);
        exit(Log.Get());
    end;

    procedure GoModify(): Text
    var R: Record "XO Row"; Log: Codeunit "XO Log";
    begin
        R."Entry No." := 1;
        R.Insert(false);
        R.Modify(true);
        exit(Log.Get());
    end;
}
"#;

/// A subscriber of the table's OnAfterInsertEvent in codeunit `id` of the app that holds it; `body` is its statements.
fn subscriber_codeunit(id: u32, body: &str) -> String {
    format!(
        r#"codeunit {id} "XO Sub {id}"
{{
    [EventSubscriber(ObjectType::Table, Database::"XO Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "XO Row")
    begin
        {body}
    end;
}}
"#
    )
}

/// Where a subscriber of the table's events stands, and whether it raises an error.
#[derive(Clone, Copy)]
enum Sub {
    None,
    /// In the app under test.
    InW,
    /// In dependency app B.
    InB,
    /// In the app under test, raising an error.
    RaisingInW,
    /// In a second app under test (on A).
    InSecondRoot,
}

/// The shape of one run: extensions in A and B, B's publisher, the procedure of "XO Run", where a subscriber stands.
struct Shape {
    in_a: bool,
    in_b: bool,
    b_publisher: &'static str,
    go: &'static str,
    subscriber: Sub,
    /// B's extension declares the triggers with empty bodies.
    empty_b: bool,
}

const SHAPE: Shape = Shape {
    in_a: false,
    in_b: true,
    b_publisher: "Partner",
    go: "Go",
    subscriber: Sub::None,
    empty_b: false,
};

/// Runs `go` (an `Insert(true)`, or a `Modify(true)`) on "XO Row" (table of dependency app A) with an extension in A when
/// `in_a`, one in dependency app B (on A) when `in_b`, and one in the app under test W (id 50050, the lowest); B's publisher
/// is `b_publisher`. The log of the extensions' trigger, and the order assumption noted, if any.
fn run(s: Shape) -> (String, Option<Assumption>) {
    let Shape {
        in_a,
        in_b,
        b_publisher,
        go,
        subscriber,
        empty_b,
    } = s;
    let app = |id: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: format!("App {id}"),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    };
    let a_src = format!("{TABLE}{}", if in_a { ext(50102, "A") } else { String::new() });
    let mut b_src = match (in_b, empty_b) {
        (true, false) => ext(50200, "B"),
        (true, true) => EMPTY_B_EXT.to_string(),
        (false, _) => String::new(),
    };
    let mut w_src = format!("{}{RUN}", ext(50050, "W"));
    match subscriber {
        Sub::None => {}
        Sub::InW => w_src += &subscriber_codeunit(50052, ""),
        Sub::InB => b_src += &subscriber_codeunit(50201, ""),
        Sub::RaisingInW => w_src += &subscriber_codeunit(50052, "Error('raised');"),
        Sub::InSecondRoot => {}
    }
    let mut apps = vec![app(A, &[], a_src), app(B, &[A], b_src), app(W, &[A, B], w_src)];
    let mut kinds = vec![AppKind::Dependency, AppKind::Dependency, AppKind::Workspace];
    if let Sub::InSecondRoot = subscriber {
        apps.push(app(W2, &[A], subscriber_codeunit(50060, "")));
        kinds.push(AppKind::Workspace);
    }
    let (w, mut l) = al_sema::lower::compile_apps_with(apps, kinds, &Default::default(), None, Default::default());
    assert!(w.diagnostics.is_empty(), "{:?}", w.diagnostics);
    for a in &mut std::sync::Arc::make_mut(&mut l.program).apps {
        a.publisher = if a.id == B { b_publisher } else { "Partner" }.to_string();
    }
    let _ = take_hits();
    let got = al_testkit::Built::new(l).run_in("XO Run", go);
    let hits = take_hits();
    let hit = [
        Assumption::CrossAppTableExtTriggerOrder,
        Assumption::TableExtSameDependencyApp,
    ]
    .into_iter()
    .find(|a| hits.contains(a));
    let outcome = match got {
        Err(Signal::Unsupported(_)) => "refused".to_string(),
        Err(Signal::Error(_)) => "error".to_string(),
        other => al_testkit::text(other),
    };
    (outcome, hit)
}

/// The measured placement: the table in A, the extensions in B and in the app under test. The visit order puts B (a
/// dependency of W) first, against the id order: flagged (corpus PR 1802 `Multi3_*`, B before the test app; the order is not
/// served clean while corpus PR 2284 is not pinned).
#[test]
fn extensions_outside_the_table_app_run_in_the_visit_order() {
    assert_eq!(
        run(SHAPE),
        ("B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// The table and an extension in dependency app A, one more in the app under test: A first, against the id order
/// (corpus PR 1812 XRecSameDepTests.al `SameAM_Insert_True`).
#[test]
fn an_extension_in_the_table_app_runs_first() {
    let shape = Shape {
        in_a: true,
        in_b: false,
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("A;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// A, then B, then the app under test, for Insert and Modify (corpus PR 1812 XRecSameDepTests.al `SameABM_Insert_True`,
/// `SameABM_Modify_True`).
#[test]
fn the_table_app_then_its_dependents_on_insert_and_modify() {
    for go in ["Go", "GoModify"] {
        let shape = Shape {
            in_a: true,
            go,
            ..SHAPE
        };
        assert_eq!(
            run(shape),
            ("A;B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder)),
            "{go}"
        );
    }
}

/// A Modify across apps none of which is the table's: the same visit order as an Insert (corpus PR 2262
/// TableExtChainTests.al `Cell_M2`, no extension in the table's app), flagged.
#[test]
fn a_modify_outside_the_table_app_runs_in_the_visit_order() {
    let shape = Shape {
        go: "GoModify",
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// A subscriber of the table's events in the app under test, with an extension in the table's app: the table's app, then
/// its dependents, as without one (corpus PR 1812 XRecSameDepSubTests.al `SubABM_Insert_True`: subscribers in XApp A, XApp
/// B and the main app, the extensions in the order A, B, main).
#[test]
fn a_subscriber_with_an_extension_in_the_table_app_runs_the_table_app_first() {
    let shape = Shape {
        in_a: true,
        subscriber: Sub::InW,
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("A;B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// A subscriber in a Microsoft app: the order reads the apps of the extensions only, not the subscribers.
#[test]
fn a_subscriber_in_a_microsoft_app_does_not_move_the_order() {
    let shape = Shape {
        in_a: true,
        in_b: false,
        b_publisher: "Microsoft",
        subscriber: Sub::InB,
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("A;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// A subscriber in a second app under test: the order reads the apps of the extensions only, not the subscribers.
#[test]
fn a_subscriber_in_a_second_app_under_test_does_not_move_the_order() {
    let shape = Shape {
        in_a: true,
        subscriber: Sub::InSecondRoot,
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("A;B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// An OnAfterInsert subscriber that raises an error keeps main's answer, the error, on any placement (owner
/// rule: a fix never adds a refusal; review of PR 9954 r1). The extensions' triggers ran before it, so the order they ran in
/// is flagged by the entry of its placement.
#[test]
fn a_subscriber_that_raises_keeps_the_error_in_the_cell() {
    let shape = Shape {
        in_a: true,
        subscriber: Sub::RaisingInW,
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("error".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
    let shape = Shape {
        subscriber: Sub::RaisingInW,
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("error".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// An extension in a Microsoft app: only corpus PR 2284 K6 (`Publisher_MicrosoftAppBetweenS1AndS2_K6`) measures it, so the
/// walk's order runs under the assumption, never clean (the pinned cells of PRs 1802 and 1812 have no such app), also next
/// to an extension in the table's app.
#[test]
fn an_extension_in_a_microsoft_app_runs_flagged_never_clean() {
    let shape = Shape {
        b_publisher: "Microsoft",
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
    let shape = Shape {
        in_a: true,
        b_publisher: "Microsoft",
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("A;B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// An extension whose trigger body is empty cannot show the order it runs in: where the extensions with code run in main's id
/// order, main's order runs, unflagged (owner rule "refuse only observable use"; review of PR 9954 r2, H2), for both order
/// entries. Two bodies with code in an order other than the id order stay flagged.
#[test]
fn an_order_that_moves_only_empty_bodies_keeps_the_id_order_unflagged() {
    let shape = Shape { empty_b: true, ..SHAPE };
    assert_eq!(run(shape), ("W;".into(), None));
    let shape = Shape {
        in_a: true,
        empty_b: true,
        ..SHAPE
    };
    assert_eq!(
        run(shape),
        ("A;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// Stand-in table `table_id` (36: Sales Header, 18: Customer) of the Microsoft app with app id `ms`; with `deps`, one
/// OnAfterInsert extension in each of B, D and C (C on B and D); `main` OnAfterInsert extensions in the app under test, the
/// lowest ids. The insert's result and the log of the extensions' triggers.
fn stand_in_table(
    table_id: u32,
    ms: &str,
    deps: bool,
    main: usize,
) -> (Result<al_builtins::value::Value, Signal>, String) {
    const D: &str = "f0000000-0000-0000-0000-000000000006";
    const C: &str = "a1000000-0000-0000-0000-000000000007";
    let table = r#"
table TABLE_ID "XO Hdr"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}
codeunit 36 "XO Log"
{
    SingleInstance = true;
    var L: Text;
    procedure Add(T: Text) begin L += T + ';'; end;
    procedure Get(): Text begin exit(L); end;
}
"#
    .replace("TABLE_ID", &table_id.to_string());
    let ext = |id: u32, tag: &str| {
        format!(
            r#"tableextension {id} "XO Hdr {tag}" extends "XO Hdr"
{{
    trigger OnAfterInsert() var Log: Codeunit "XO Log"; begin Log.Add('{tag}=' + xRec.Name); end;
}}
"#
        )
    };
    let test = r#"
codeunit 50060 "XO Hdr Test"
{
    Subtype = Test;
    [Test]
    procedure Go()
    var R: Record "XO Hdr";
    begin
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
    end;

    procedure Read(): Text
    var Log: Codeunit "XO Log";
    begin
        exit(Log.Get());
    end;
}
"#;
    let app = |id: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: format!("App {id}"),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    };
    let apps = vec![
        app(ms, &[], table),
        app(B, &[ms], if deps { ext(60100, "B") } else { String::new() }),
        app(D, &[ms], if deps { ext(60300, "D") } else { String::new() }),
        app(C, &[ms, B, D], if deps { ext(60200, "C") } else { String::new() }),
        app(
            W,
            &[ms, C],
            format!(
                "{}{test}",
                (1..=main)
                    .map(|i| ext(50000 + i as u32, &format!("M{i}")))
                    .collect::<String>()
            ),
        ),
    ];
    let kinds = vec![
        AppKind::Dependency,
        AppKind::Dependency,
        AppKind::Dependency,
        AppKind::Dependency,
        AppKind::Workspace,
    ];
    let (w, mut l) = al_sema::lower::compile_apps_with(apps, kinds, &Default::default(), None, Default::default());
    assert!(w.diagnostics.is_empty(), "{:?}", w.diagnostics);
    for a in &mut std::sync::Arc::make_mut(&mut l.program).apps {
        a.publisher = if a.id == ms { "Microsoft" } else { "Partner" }.to_string();
    }
    let mut built = al_testkit::Built::new(l);
    let got = built.run_in("XO Hdr Test", "Go");
    let log = al_testkit::text(built.run_in("XO Hdr Test", "Read"));
    (got, log)
}

/// Two OnAfterInsert extensions of the app under test next to one each in B, D and C on table 36 of Base Application's app
/// id run app by app, in id order within the app, and each reads the caller's record as xRec: the probe of al-runner PR
/// 10249, corpus PR 1928, XRecExtOrderTests.al Territory :255 (a Base Application table, two extensions per app in four
/// apps, `x=` the record as the caller passed it) and XOneEach :431 (one each in B, D and C, two in the main app);
/// assumptions `cross-app-table-ext-trigger-order` and `xrec-insert-delete-call`.
#[test]
fn two_extensions_of_one_app_on_one_trigger_of_a_microsoft_table_run_in_app_order() {
    let (got, log) = stand_in_table(36, al_ir::BASE_APPLICATION_APP_ID, true, 2);
    assert!(got.is_ok(), "{got:?} {log}");
    assert_eq!(log, "B=CALLER;D=CALLER;C=CALLER;M1=CALLER;M2=CALLER;");
}

/// The measured layout (one declaring extension per app) on table 36 of Base Application's app id runs in the cells' order,
/// app by dependency (XRecMsTablesTests.al:109-612, assumption `xrec-insert-delete-call`).
#[test]
fn one_declaring_extension_per_app_on_base_applications_table_runs_in_app_order() {
    let (got, log) = stand_in_table(36, al_ir::BASE_APPLICATION_APP_ID, true, 1);
    assert!(got.is_ok(), "{got:?} {log}");
    assert_eq!(log, "B=CALLER;D=CALLER;C=CALLER;M1=CALLER;");
}

/// The same layout on a table 36 of another app published as "Microsoft" runs the same way: which table and which apps are
/// no fact of the xRec (`write_call_xrec.rs` `write_call_miss` reads neither; every table the probes ran gave the record at the call,
/// corpus PR 1885 XRecSitesPurchLineTests.al:94 on Purchase Line, assumption `xrec-insert-delete-call`).
#[test]
fn a_table_of_a_measured_id_in_another_microsoft_app_runs_in_app_order() {
    let (got, log) = stand_in_table(36, "e0000000-0000-0000-0000-000000000005", true, 1);
    assert!(got.is_ok(), "{got:?} {log}");
    assert_eq!(log, "B=CALLER;D=CALLER;C=CALLER;M1=CALLER;");
}

/// One OnAfterInsert extension in the app under test on Customer (table 18): on the table of Base Application's app id it
/// runs (corpus PR 1812, XRecPartialMsTests.al), and on a table 18 of another app published as "Microsoft" the same.
#[test]
fn customer_of_any_microsoft_app_runs() {
    for ms in [al_ir::BASE_APPLICATION_APP_ID, "e0000000-0000-0000-0000-000000000005"] {
        let (got, log) = stand_in_table(18, ms, false, 1);
        assert!(got.is_ok(), "{ms}: {got:?} {log}");
        assert_eq!(log, "M1=CALLER;", "{ms}");
    }
}

/// A table without extensions is no layout of the served call: its `OnInsert` keeps main's path and raises no
/// `xrec-insert-delete-call`, although a procedure of the table names xRec (corpus PR 1891,
/// XRecManualBindInsTests.al `Ins_ST` :46-65; runner issue 12169).
#[test]
fn a_table_without_extensions_keeps_mains_answer_unflagged() {
    let table = r#"
table 50100 "XO Bare"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
    trigger OnInsert() begin end;
    procedure ReadX(): Text begin exit(xRec.Name); end;
}
"#;
    let test = r#"
codeunit 50061 "XO Bare Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XO Bare", 'OnBeforeInsertEvent', '', false, false)]
    local procedure Before(var Rec: Record "XO Bare")
    begin
        Rec.Name := 'SUB';
    end;
}
codeunit 50062 "XO Bare Test"
{
    Subtype = Test;
    [Test]
    procedure Go()
    var R: Record "XO Bare";
    begin
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
    end;
}
"#;
    let apps = vec![AppSource {
        id: W.into(),
        name: "App W".into(),
        dependencies: Vec::new(),
        files: vec![("w.al".into(), format!("{table}{test}"))],
    }];
    let (w, l) = al_sema::lower::compile_apps_with(
        apps,
        vec![AppKind::Workspace],
        &Default::default(),
        None,
        Default::default(),
    );
    assert!(w.diagnostics.is_empty(), "{:?}", w.diagnostics);
    let _ = take_hits();
    let got = al_testkit::Built::new(l).run_in("XO Bare Test", "Go");
    assert!(got.is_ok(), "{got:?}");
    assert!(!take_hits().contains(&Assumption::XRecInsertDeleteCall));
}

/// A DelayedInsert card over Location (table 14 of Base Application's app id), `ext` being the table extensions of the app
/// under test: the action logs whether the typed row is stored when its OnAction runs.
fn location_card_action(ext: &str) -> (Result<al_builtins::value::Value, Signal>, String, Vec<Assumption>) {
    const MS: &str = al_ir::BASE_APPLICATION_APP_ID;
    let table = r#"
table 14 Location
{
    fields { field(1; Code; Code[10]) { } field(2; Name; Text[100]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}
"#;
    let test = r#"
codeunit 50060 "XO Log"
{
    SingleInstance = true;
    var L: Text;
    procedure Add(T: Text) begin L += T + ';'; end;
    procedure Get(): Text begin exit(L); end;
}
page 50100 "XO Card"
{
    PageType = Card;
    SourceTable = Location;
    DelayedInsert = true;
    layout { area(Content) { field(Code; Rec.Code) { } } }
    actions
    {
        area(Processing)
        {
            action(Look)
            {
                trigger OnAction()
                var
                    Location: Record Location;
                    Log: Codeunit "XO Log";
                begin
                    Log.Add(Format(not Location.IsEmpty()));
                end;
            }
        }
    }
}
codeunit 50061 "XO Card Test"
{
    Subtype = Test;
    [Test]
    procedure Go()
    var Card: TestPage "XO Card";
    begin
        Card.OpenNew();
        Card.Code.SetValue('A');
        Card.Look.Invoke();
        Card.Close();
    end;

    procedure Read(): Text
    var Log: Codeunit "XO Log";
    begin
        exit(Log.Get());
    end;
}
"#;
    let app = |id: &str, deps: Vec<String>, src: String| AppSource {
        id: id.into(),
        name: format!("App {id}"),
        dependencies: deps,
        files: vec![(format!("{id}.al"), src)],
    };
    let apps = vec![
        app(MS, Vec::new(), table.into()),
        app(W, vec![MS.into()], format!("{ext}{test}")),
    ];
    let kinds = vec![AppKind::Dependency, AppKind::Workspace];
    let (w, mut l) = al_sema::lower::compile_apps_with(apps, kinds, &Default::default(), None, Default::default());
    assert!(w.diagnostics.is_empty(), "{:?}", w.diagnostics);
    for a in &mut std::sync::Arc::make_mut(&mut l.program).apps {
        a.publisher = if a.id == MS { "Microsoft" } else { "Partner" }.to_string();
    }
    let _ = take_hits();
    let mut built = al_testkit::Built::new(l);
    let got = built.run_in("XO Card Test", "Go");
    let hits = take_hits().into_iter().collect();
    let log = al_testkit::text(built.run_in("XO Card Test", "Read"));
    (got, log, hits)
}

/// `n` table extensions of Location with a field and no trigger.
fn field_only_extensions(n: u32) -> String {
    (0..n)
        .map(|i| {
            let id = 50100 + i;
            format!("tableextension {id} \"XO Ext {i}\" extends Location {{ fields {{ field({id}; F{i}; Integer) {{ }} }} }}\n")
        })
        .collect()
}

fn assert_location_card_action(ext: &str, stored: bool) {
    let (got, log, hits) = location_card_action(ext);
    assert!(got.is_ok(), "{got:?}");
    assert_eq!(log, if stored { "Yes;" } else { "No;" });
    assert_eq!(
        hits.contains(&Assumption::XRecExtTriggersPageCaller),
        stored,
        "{hits:?}"
    );
}

/// A Location card whose table has no extension outside Base Application keeps main's answer: no save before the action
/// and no `xrec-ext-triggers-page-caller`, since no extension trigger could read that xRec (runner PR 12197 review).
#[test]
fn a_delayed_location_card_without_extensions_stores_nothing_at_an_action() {
    assert_location_card_action("", false);
}

/// Five extensions without a trigger are a layout main does not serve, and no cell holds a card without an extension's
/// insert trigger: main's answer stays.
#[test]
fn a_delayed_location_card_of_five_field_only_extensions_stores_nothing_at_an_action() {
    assert_location_card_action(&field_only_extensions(5), false);
}

/// One extension without a trigger is a layout main serves (`layout_measured`): its answer stays, the save and the flag.
#[test]
fn a_delayed_location_card_of_one_field_only_extension_stores_the_row_at_an_action() {
    assert_location_card_action(&field_only_extensions(1), true);
}

/// With an extension's insert trigger the fifth extension changes nothing: the action stores the typed row first (corpus
/// PR 2189 `CardDel_OpenNew_Key_Action`, assumption `xrec-ext-triggers-page-caller`).
#[test]
fn a_delayed_location_card_of_five_extensions_with_an_insert_trigger_stores_the_row_at_an_action() {
    let trigger = "tableextension 50110 \"XO Trigger\" extends Location { trigger OnAfterInsert() begin end; }";
    assert_location_card_action(&format!("{}{trigger}", field_only_extensions(4)), true);
}
