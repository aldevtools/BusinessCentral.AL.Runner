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
    fields { field(1; "No."; Integer) { } field(2; Qty; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 61403 "Mod Go"
{
    procedure Go(): Text
    var R: Record "Mod Row"; L: Codeunit "Mod Log";
    begin
        R."No." := 1; R.Insert(false); L.Take();
        R.Qty := 1; R.Modify(true);
        exit(L.Take());
    end;
}
"#;

fn modify_ext(id: u32, tag: &str) -> String {
    format!(
        "tableextension {id} \"Mod Row {tag}\" extends \"Mod Row\" {{ trigger OnModify() var L: Codeunit \"Mod Log\"; begin L.Add('{tag}'); end; }}"
    )
}

/// The marks of a `Modify` on a table with an extension in app "a" and one in app "b" (independent; "b" has the lower
/// extension id), and an app "0" of the lowest id that extends nothing and depends on "b" only through an implied
/// dependency. The list of the table's extensions is A then B with and without that edge (an app without an extension is
/// no root); Modify is never pinned, so the pin check must not read the graph: no mark (review of PR 10793 r7, H5).
#[test]
fn an_implied_edge_of_an_app_without_extension_is_not_marked_on_a_modify_the_pin_cannot_serve() {
    let app = |id: &str, name: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: name.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{name}.al"), src)],
    };
    let apps = vec![
        app("m-table", "Mod Table", &[], MODIFY_TABLE_APP.into()),
        app("a-ext", "Mod A", &["m-table"], modify_ext(61420, "A")),
        app("b-ext", "Mod B", &["m-table"], modify_ext(61410, "B")),
        app(
            "0-nothing",
            "Mod Z",
            &["m-table"],
            "codeunit 61430 \"Mod Z Cu\" { }".into(),
        ),
    ];
    let mut lowered = al_testkit::compile_apps(apps);
    let program = Arc::make_mut(&mut lowered.program);
    let at = program
        .apps
        .iter()
        .position(|a| a.id == "0-nothing")
        .expect("the app that extends nothing");
    program.apps[at].implied_dependencies = vec!["b-ext".into()];
    let mut b = al_testkit::Built::new(lowered);
    assumptions::clear_hits();
    let log = al_testkit::text(b.run_in("Mod Go", "Go"));
    let hits = assumptions::take_hits();
    assert_eq!(log, "A;B;");
    assert!(
        !hits.contains(&Assumption::ApplicationFloorImpliesDependencies),
        "{hits:?}"
    );
}
