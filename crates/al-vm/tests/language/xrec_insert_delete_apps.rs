//! The cross-app order of table extension insert and modify triggers (`ext_validate_order.rs` `Session::ext_triggers_in_order`):
//! served only where every app is as in an order cell of corpus PRs 1802 and 1812, either known apps outside Microsoft's
//! that are not the table's app (assumption `cross-app-table-ext-trigger-order`, insert and delete triggers), or the table
//! and one extension in one dependency app with the others in their own apps (assumption `table-ext-same-dependency-app`,
//! also the modify triggers); every other placement keeps main's id order, unflagged.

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
/// dependency of W) first, against the id order: flagged (corpus PR 1802 `Multi3_*`, B before the test app).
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
    assert_eq!(run(shape), ("A;W;".into(), Some(Assumption::TableExtSameDependencyApp)));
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
            ("A;B;W;".into(), Some(Assumption::TableExtSameDependencyApp)),
            "{go}"
        );
    }
}

/// A Modify across apps none of which is the table's: no cell measures it, main's id order, unflagged.
#[test]
fn a_modify_outside_the_table_app_keeps_the_id_order() {
    let shape = Shape {
        go: "GoModify",
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;B;".into(), None));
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
        ("A;B;W;".into(), Some(Assumption::TableExtSameDependencyApp))
    );
}

/// A subscriber in a Microsoft app: no cell has one (XRecSameDepSubTests.al header "Not measured"), main's id order,
/// unflagged.
#[test]
fn a_subscriber_in_a_microsoft_app_keeps_the_id_order() {
    let shape = Shape {
        in_a: true,
        in_b: false,
        b_publisher: "Microsoft",
        subscriber: Sub::InB,
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;A;".into(), None));
}

/// A subscriber in a second app under test: the cells have one app under test, main's id order, unflagged.
#[test]
fn a_subscriber_in_a_second_app_under_test_keeps_the_id_order() {
    let shape = Shape {
        in_a: true,
        subscriber: Sub::InSecondRoot,
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;A;B;".into(), None));
}

/// An OnAfterInsert subscriber that raises an error keeps main's answer, the error, on a table placed as in the cell (owner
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
        ("error".into(), Some(Assumption::TableExtSameDependencyApp))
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

/// An extension in a Microsoft app: no order cell has one, so main's id order runs, unflagged (review of PR 9915 r5, H2),
/// also next to an extension in the table's app.
#[test]
fn an_extension_in_a_microsoft_app_keeps_the_id_order() {
    let shape = Shape {
        b_publisher: "Microsoft",
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;B;".into(), None));
    let shape = Shape {
        in_a: true,
        b_publisher: "Microsoft",
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;A;B;".into(), None));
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
    assert_eq!(run(shape), ("A;W;".into(), Some(Assumption::TableExtSameDependencyApp)));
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
    stand_in_table_with(table_id, ms, deps, main, "")
}

/// [`stand_in_table`], the table declaring `triggers`.
fn stand_in_table_with(
    table_id: u32,
    ms: &str,
    deps: bool,
    main: usize,
    triggers: &str,
) -> (Result<al_builtins::value::Value, Signal>, String) {
    const D: &str = "f0000000-0000-0000-0000-000000000006";
    const C: &str = "a1000000-0000-0000-0000-000000000007";
    let table = r#"
table TABLE_ID "XO Hdr"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
    TRIGGERS
}
codeunit 36 "XO Log"
{
    SingleInstance = true;
    var L: Text;
    procedure Add(T: Text) begin L += T + ';'; end;
    procedure Get(): Text begin exit(L); end;
}
"#
    .replace("TABLE_ID", &table_id.to_string())
    .replace("TRIGGERS", triggers);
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

/// Two extensions of one app that declare the same trigger: no order cell measures them (XRecMsTablesTests.al:109-612), so
/// main's id order; the xRec is the operation's one xRec (al-vm `records/xrec.rs`, assumption `xrec-one-per-operation`).
#[test]
fn two_extensions_of_one_app_on_one_trigger_of_a_microsoft_table_run_in_id_order_on_the_operations_xrec() {
    let (got, log) = stand_in_table(36, al_ir::BASE_APPLICATION_APP_ID, true, 2);
    assert!(got.is_ok(), "{got:?} {log}");
    assert_eq!(log, "M1=CALLER;M2=CALLER;B=CALLER;C=CALLER;D=CALLER;");
}

/// The measured layout (one declaring extension per app) on table 36 of Base Application's app id runs in the cells' order,
/// app by dependency (XRecMsTablesTests.al:109-612, assumption `xrec-insert-delete-call`).
#[test]
fn one_declaring_extension_per_app_on_base_applications_table_runs_in_app_order() {
    let (got, log) = stand_in_table(36, al_ir::BASE_APPLICATION_APP_ID, true, 1);
    assert!(got.is_ok(), "{got:?} {log}");
    assert_eq!(log, "B=CALLER;D=CALLER;C=CALLER;M1=CALLER;");
}

/// The same layout on a table 36 of another app published as "Microsoft": the extension triggers read the operation's one
/// xRec (al-vm `records/xrec.rs`), in the same order.
#[test]
fn a_table_of_a_measured_id_in_another_microsoft_app_runs_on_the_operations_xrec() {
    let (got, log) = stand_in_table(36, "e0000000-0000-0000-0000-000000000005", true, 1);
    assert!(got.is_ok(), "{got:?} {log}");
    assert_eq!(log, "B=CALLER;D=CALLER;C=CALLER;M1=CALLER;");
}

/// One OnAfterInsert extension on Customer (18) or Vendor (23) of a Microsoft app, the table without an OnInsert of its own:
/// the extension trigger reads the operation's one xRec, the record at the call, as main gave it (al-vm `records/xrec.rs`;
/// XRecWholeTests.al Cust_Fresh_InsertTrue:7201 `E.BI`, `E.I`, `E.AI` read `x=XRM2/FA//NC/L0/`).
#[test]
fn customer_and_vendor_of_a_microsoft_app_keep_mains_answer() {
    for table in [18, 23] {
        for ms in [al_ir::BASE_APPLICATION_APP_ID, "e0000000-0000-0000-0000-000000000005"] {
            let (got, log) = stand_in_table(table, ms, false, 1);
            assert!(got.is_ok(), "{table} {ms}: {got:?} {log}");
            assert_eq!(log, "M1=CALLER;", "{table} {ms}");
        }
    }
}

/// Customer (18) or Vendor (23) with Base Application's app id and an OnInsert of its own, as Base Application's tables run the
/// contact update there: the extension trigger keeps main's refusing xRec (al-vm `records/xrec.rs` `keeps_main_ext_xrec`;
/// XRecWholeTests.al Cust_Fresh_InsertTrue:7201, BaseApp_CustInsertTrue:10335, BaseApp_VendInsertTrue:10407; runner issue
/// 10097). The same table of another Microsoft app, or table 36 with an OnInsert, reads the operation's one xRec.
#[test]
fn base_applications_customer_and_vendor_with_an_oninsert_keep_mains_refusing_xrec() {
    const ON_INSERT: &str = "trigger OnInsert() begin end;";
    for table in [18, 23] {
        let (got, log) = stand_in_table_with(table, al_ir::BASE_APPLICATION_APP_ID, false, 1, ON_INSERT);
        assert!(matches!(got, Err(Signal::Unsupported(_))), "{table}: {got:?} {log}");
        let (got, log) = stand_in_table_with(table, "e0000000-0000-0000-0000-000000000005", false, 1, ON_INSERT);
        assert!(got.is_ok(), "{table} other app: {got:?} {log}");
        assert_eq!(log, "M1=CALLER;", "{table} other app");
    }
    let (got, log) = stand_in_table_with(36, al_ir::BASE_APPLICATION_APP_ID, false, 1, ON_INSERT);
    assert!(got.is_ok(), "36: {got:?} {log}");
    assert_eq!(log, "M1=CALLER;");
}
