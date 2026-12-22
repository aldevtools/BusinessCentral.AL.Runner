//! The order of the insert triggers of two table extensions in two apps when one app sees the other only through a
//! dependency a corpus run added for its floors (`AppInfo::implied_dependencies`, assumption
//! `application-floor-implies-dependencies`): the one list of table extensions (`ext_validate_order.rs` `Session::ext_lists`)
//! is worked out once per table, and every run of a trigger that it orders differently without that dependency is marked,
//! not only the first one. The extension order itself is the assumption `cross-app-table-ext-trigger-order` (corpus PR 2284
//! `ExtensionTriggers_FiveApps_DependenciesFirst`: the dependencies of an app come before it).

use al_builtins::assumptions::{self, Assumption};
use al_sema::workspace::AppSource;
use std::sync::Arc;

const TABLE_APP: &str = r#"
codeunit 61300 "Ext Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Take(): Text var R: Text; begin R := Log; Log := ''; exit(R); end;
}
table 61301 "Ext Row"
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
tableextension 61302 "Ext Row Z" extends "Ext Row"
{
    trigger OnInsert() var L: Codeunit "Ext Log"; begin L.Add('Z'); end;
}
codeunit 61303 "Ext Go"
{
    procedure Go(): Text
    var R: Record "Ext Row"; L: Codeunit "Ext Log";
    begin
        R."No." := 1; R.Insert(true); R.Delete(false);
        R."No." := 2; R.Insert(true);
        exit(L.Take());
    end;
}
"#;

const DEPENDENT: &str = r#"
tableextension 61310 "Ext Row B" extends "Ext Row"
{
    trigger OnInsert() var L: Codeunit "Ext Log"; begin L.Add('B'); end;
}
"#;

/// The log of two inserts in a program of app `table` and app `dependent`, which depends on it only through an implied
/// dependency, and the marks of two runs on one engine (the list of the table's extensions is worked out in the first).
fn go(table: &str, dependent: &str) -> (String, Vec<Assumption>, Vec<Assumption>) {
    let apps = vec![
        AppSource {
            id: table.into(),
            name: "Ext Table".into(),
            dependencies: vec![],
            files: vec![("t.al".into(), TABLE_APP.into())],
        },
        AppSource {
            id: dependent.into(),
            name: "Ext Dependent".into(),
            dependencies: vec![table.into()],
            files: vec![("d.al".into(), DEPENDENT.into())],
        },
    ];
    let mut lowered = al_testkit::compile_apps(apps);
    let program = Arc::make_mut(&mut lowered.program);
    let at = program
        .apps
        .iter()
        .position(|a| a.id == dependent)
        .expect("the dependent app");
    program.apps[at].implied_dependencies = vec![table.into()];
    let mut b = al_testkit::Built::new(lowered);
    assumptions::clear_hits();
    let log = al_testkit::text(b.run_in("Ext Go", "Go"));
    let first = assumptions::take_hits();
    assumptions::clear_hits();
    al_testkit::text(b.run_in("Ext Go", "Go"));
    (log, first, assumptions::take_hits())
}

#[test]
fn an_extension_order_that_differs_without_the_implied_dependency_is_marked_on_every_run() {
    // With the dependency the table's app Z runs first; without it the lower app id ("b...") is the first root.
    // The list is worked out once, in the first run; the second run of the engine reads it and is marked as well.
    let (log, first, second) = go("z-ext-table", "b-ext-dependent");
    assert_eq!(log, "Z;B;Z;B;");
    assert!(
        first.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{first:?}"
    );
    assert!(
        second.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{second:?}"
    );
}

#[test]
fn an_extension_order_that_is_the_same_without_the_implied_dependency_is_clean() {
    let (log, first, second) = go("a-ext-table", "b-ext-dependent");
    assert_eq!(log, "Z;B;Z;B;");
    for hits in [first, second] {
        assert!(
            !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
            "{hits:?}"
        );
    }
}

const MODIFY_TABLE_APP: &str = r#"
codeunit 61400 "Mod Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(S: Text) begin Log += S + ';'; end;
    procedure Take(): Text var R: Text; begin R := Log; Log := ''; exit(R); end;
}
table 61401 "Mod Row"
{
    fields { field(1; "No."; Integer) { } field(2; Qty; Integer) { } field(3; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 61403 "Mod Go"
{
    procedure GoInsert(): Text
    var R: Record "Mod Row"; L: Codeunit "Mod Log";
    begin
        R."No." := 1; R.Insert(true);
        R.Delete(false);
        exit(L.Take());
    end;

    procedure GoModify(): Text
    var R: Record "Mod Row"; L: Codeunit "Mod Log";
    begin
        R."No." := 1; R.Insert(false); L.Take();
        R.Qty := 1; R.Modify(true);
        R.Delete(false);
        exit(L.Take());
    end;

    procedure GoValidate(): Text
    var R: Record "Mod Row"; L: Codeunit "Mod Log";
    begin
        R."No." := 1; R.Insert(false); L.Take();
        R.Validate(Name, 'x');
        R.Delete(false);
        exit(L.Take());
    end;
}
"#;

/// An extension of "Mod Row" that logs `tag` from OnInsert, OnModify and the Validate triggers of `Name`.
fn mod_ext(id: u32, tag: &str) -> String {
    format!(
        "tableextension {id} \"Mod Row {tag}\" extends \"Mod Row\" {{
            fields {{ modify(Name) {{
                trigger OnBeforeValidate() var L: Codeunit \"Mod Log\"; begin L.Add('{tag}b'); end;
                trigger OnAfterValidate() var L: Codeunit \"Mod Log\"; begin L.Add('{tag}a'); end;
            }} }}
            trigger OnInsert() var L: Codeunit \"Mod Log\"; begin L.Add('{tag}'); end;
            trigger OnModify() var L: Codeunit \"Mod Log\"; begin L.Add('{tag}'); end;
        }}"
    )
}

/// The log and the marks of `go` of two runs on one engine, on a table of "m-table" with an extension in each of the apps
/// `exts` ((app id, extension id, tag)), the apps `extra` that extend nothing, every app depending on the table's, and the
/// implied dependencies `implied` ((app, on app)). The extension list is worked out in the first run, read in the second.
fn marks_of(exts: &[(&str, u32, &str)], extra: &[&str], implied: &[(&str, &str)], go: &str) -> (String, [bool; 2]) {
    let app = |id: &str, src: String| AppSource {
        id: id.into(),
        name: format!("Mod {id}"),
        dependencies: match id {
            "m-table" => vec![],
            // The edge the corpus run added is a dependency of the app: only the declared view drops it.
            _ => std::iter::once("m-table")
                .chain(implied.iter().filter(|&&(from, _)| from == id).map(|&(_, on)| on))
                .map(String::from)
                .collect(),
        },
        files: vec![(format!("{id}.al"), src)],
    };
    let mut apps = vec![app("m-table", MODIFY_TABLE_APP.into())];
    apps.extend(exts.iter().map(|&(id, ext, tag)| app(id, mod_ext(ext, tag))));
    apps.extend(
        extra
            .iter()
            .map(|&id| app(id, "codeunit 61430 \"Mod Z Cu\" { }".into())),
    );
    let mut lowered = al_testkit::compile_apps(apps);
    let program = Arc::make_mut(&mut lowered.program);
    for &(from, on) in implied {
        let at = program
            .apps
            .iter()
            .position(|a| a.id == from)
            .expect("the app with the implied edge");
        program.apps[at].implied_dependencies = vec![on.into()];
    }
    let mut b = al_testkit::Built::new(lowered);
    let run = |b: &mut al_testkit::Built| {
        assumptions::clear_hits();
        let log = al_testkit::text(b.run_in("Mod Go", go));
        (
            log,
            assumptions::take_hits().contains(&Assumption::ApplicationFloorImpliesDependencies),
        )
    };
    let (log, first) = run(&mut b);
    let (again, second) = run(&mut b);
    assert_eq!(log, again);
    (log, [first, second])
}

/// An implied edge of an app that extends nothing (an app of the lowest id, depending on "b-ext"): it is no root, so the list
/// of the table's extensions is A then B with and without it; no mark on Insert, Modify and Validate, whether or not the
/// edge changes a walk from every app (review of PR 10793 r7 H5 and r8 H2).
#[test]
fn an_implied_edge_of_an_app_without_extension_is_not_marked() {
    let exts = [("a-ext", 61420, "A"), ("b-ext", 61410, "B")];
    for (go, log) in [
        ("GoInsert", "A;B;"),
        ("GoModify", "A;B;"),
        ("GoValidate", "Ab;Bb;Aa;Ba;"),
    ] {
        let (got, marks) = marks_of(&exts, &["0-nothing"], &[("0-nothing", "b-ext")], go);
        assert_eq!((got.as_str(), marks), (log, [false, false]), "{go}");
    }
}

/// Two independent extensions, "n-ext" of the lower app id (extension id 61420) and "p-ext" of the lower extension id
/// (61410), where "n-ext" depends on "p-ext" only through an implied dependency. The served list is P then N, the id order
/// too; the list of the declared edges is N then P. Both runs of every trigger are marked, though the served list equals the
/// id order (review of PR 10793 r8 H3).
#[test]
fn an_implied_edge_between_extension_apps_is_marked_on_every_run_even_where_the_id_order_agrees() {
    let exts = [("n-ext", 61420, "N"), ("p-ext", 61410, "P")];
    for (go, log) in [
        ("GoInsert", "P;N;"),
        ("GoModify", "P;N;"),
        ("GoValidate", "Pb;Nb;Pa;Na;"),
    ] {
        let (got, marks) = marks_of(&exts, &[], &[("n-ext", "p-ext")], go);
        assert_eq!((got.as_str(), marks), (log, [true, true]), "{go}");
    }
}

/// An extension may name an app that `Program::apps` does not hold (the default is empty): the list of the table's
/// extensions then leaves that app unplaced instead of indexing out of bounds, and the object id orders them.
#[test]
fn a_program_without_app_facts_orders_the_extensions_by_object_id() {
    let mut lowered = al_testkit::compile_apps(vec![AppSource {
        id: "a-ext-table".into(),
        name: "Ext Table".into(),
        dependencies: vec![],
        files: vec![("t.al".into(), TABLE_APP.into()), ("d.al".into(), DEPENDENT.into())],
    }]);
    Arc::make_mut(&mut lowered.program).apps.clear();
    let mut b = al_testkit::Built::new(lowered);
    assert_eq!(al_testkit::text(b.run_in("Ext Go", "Go")), "Z;B;Z;B;");
}
