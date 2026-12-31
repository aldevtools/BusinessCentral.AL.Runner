//! Report extensions of different apps that change the run, when a dependency path orders the apps (al-runner issue 6653): the
//! base report's triggers, then the extensions' in dependency order (corpus writer Y64, branch al-runtime-rs-staging-y64 85d86e7b,
//! corpus:"LT Y64 Xapp Run Order" with the fixtures in al-language-xapp-a, -b and -c: apps A <- B <- C <- the
//! test app, extension ids rising along the chain). Pinned only where the dependency order and the object id order agree. Two
//! apps with no dependency path between them: by app id, one extension per app, whatever the app names (al-runner issue 7358,
//! corpus:"RPT Order Rule Tests", corpus:"RPT Indep Ext Tests"); with a path between two of them, or ids against the dependency order, refused.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::{AppKind, AppSource};
use al_test_cli::report::Outcome;
use al_test_cli::runtime::run_codeunit_full;
use al_vm::Engine;

/// Runs codeunit `T` of the last app; each app depends on the ones listed by index in `deps`.
fn run(apps: &[(&str, &[usize])]) -> Vec<(String, Outcome)> {
    let names: Vec<String> = (0..apps.len()).map(|i| format!("app{i}")).collect();
    run_named(apps, &names)
}

/// [`run`] with the app names `names` (the app ids stay `app0`, `app1`, ...).
fn run_named(apps: &[(&str, &[usize])], names: &[String]) -> Vec<(String, Outcome)> {
    run_marked(apps, names).0
}

/// The unprobed assumptions each test passed through, by test name.
pub(crate) type Hits = Vec<(String, Vec<Assumption>)>;

/// [`run_named`] that also returns the unprobed assumptions each test passed through.
pub(crate) fn run_marked(apps: &[(&str, &[usize])], names: &[String]) -> (Vec<(String, Outcome)>, Hits) {
    let ids: Vec<String> = (0..apps.len()).map(|i| format!("app{i}")).collect();
    let sources = apps
        .iter()
        .enumerate()
        .map(|(i, (src, deps))| AppSource {
            id: ids[i].clone(),
            name: names[i].clone(),
            dependencies: deps.iter().map(|&d| ids[d].clone()).collect(),
            files: vec![(format!("{}.al", ids[i]), src.to_string())],
        })
        .collect();
    let mut kinds = vec![AppKind::Dependency; apps.len()];
    *kinds.last_mut().unwrap() = AppKind::Workspace;
    let (ws, l) = al_sema::lower::compile_apps(sources, kinds, &Default::default());
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let oi = l.program.objects.iter().position(|o| o.name == "T").unwrap();
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let mut hits = Vec::new();
    let outcomes = run_codeunit_full(
        &Engine::new(l.program.clone(), blocked),
        &l,
        oi,
        None,
        al_test_cli::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    (outcomes, hits)
}

const BASE: &str = r#"
table 62900 "XO Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 62901 "XO Log" { SingleInstance = true; var L: Text; procedure Add(E: Text) begin L += E + ';'; end; procedure Take(): Text begin exit(L); end; }
report 62902 "XO Report"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Row; "XO Row")
        {
            trigger OnPreDataItem() var Log: Codeunit "XO Log"; begin Log.Add('base:predataitem'); end;
            trigger OnAfterGetRecord() var Log: Codeunit "XO Log"; begin Log.Add('base:aftergetrecord'); end;
        }
    }
}
"#;

fn ext(id: u32, tag: &str) -> String {
    format!(
        r#"
reportextension {id} "XO Ext {tag}" extends "XO Report"
{{
    dataset
    {{
        modify(Row)
        {{
            trigger OnBeforePreDataItem() var Log: Codeunit "XO Log"; begin Log.Add('{tag}:beforepredataitem'); end;
            trigger OnAfterAfterGetRecord() var Log: Codeunit "XO Log"; begin Log.Add('{tag}:afteraftergetrecord'); end;
        }}
    }}
}}"#
    )
}

const TEST: &str = r#"
codeunit 62990 T
{
    Subtype = Test;
    [Test] procedure Run()
    var R: Record "XO Row"; Log: Codeunit "XO Log"; Rep: Report "XO Report"; Got: Text;
    begin
        R.Id := 1; R.Insert();
        Log.Take();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'A:beforepredataitem;B:beforepredataitem;M:beforepredataitem;base:predataitem;base:aftergetrecord;A:afteraftergetrecord;B:afteraftergetrecord;M:afteraftergetrecord;' then
            Error('order: %1', Got);
    end;
}"#;

#[test]
fn extensions_along_a_dependency_chain_run_in_dependency_order() {
    let a = format!("{BASE}{}", ext(62910, "A"));
    let b = ext(62920, "B");
    let m = format!("{}{TEST}", ext(62930, "M"));
    let o = run(&[(&a, &[]), (&b, &[0]), (&m, &[0, 1])]);
    assert_eq!(o, vec![("Run".to_string(), Outcome::Pass)]);
}

const TEST_TWO: &str = r#"
codeunit 62990 T
{
    Subtype = Test;
    [Test] procedure Run()
    var R: Record "XO Row"; Log: Codeunit "XO Log"; Rep: Report "XO Report"; Got: Text;
    begin
        R.Id := 1; R.Insert();
        Log.Take();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'B:beforepredataitem;M:beforepredataitem;base:predataitem;base:aftergetrecord;B:afteraftergetrecord;M:afteraftergetrecord;' then
            Error('order: %1', Got);
    end;
}"#;

#[test]
fn apps_without_a_path_run_in_app_id_order_whatever_their_names() {
    let a = BASE.to_string();
    // B (app1) and M (app2) have no dependency path between them; B's extension has the higher object id.
    let b = ext(62940, "B");
    let m = format!("{}{TEST_TWO}", ext(62930, "M"));
    for names in [["app0", "app1", "app2"], ["base", "zulu", "alpha"]] {
        let names: Vec<String> = names.iter().map(|n| n.to_string()).collect();
        let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&m, &[0])], &names);
        assert_eq!(o, vec![("Run".to_string(), Outcome::Pass)], "{names:?}");
        assert!(hits.is_empty(), "{names:?}: {hits:?}");
    }
}

const TEST_SEVERAL: &str = r#"
codeunit 62990 T
{
    Subtype = Test;
    [Test] procedure Run()
    var R: Record "XO Row"; Log: Codeunit "XO Log"; Rep: Report "XO Report"; Got: Text;
    begin
        R.Id := 1; R.Insert();
        Log.Take();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'B1:beforepredataitem;B2:beforepredataitem;M:beforepredataitem;base:predataitem;base:aftergetrecord;B1:afteraftergetrecord;B2:afteraftergetrecord;M:afteraftergetrecord;' then
            Error('order: %1', Got);
    end;
}"#;

const TEST_SEVERAL_THREE: &str = r#"
codeunit 62991 T
{
    Subtype = Test;
    [Test] procedure Run()
    var R: Record "XO Row"; Log: Codeunit "XO Log"; Rep: Report "XO Report"; Got: Text;
    begin
        R.Id := 1; R.Insert();
        Log.Take();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'B1:beforepredataitem;B2:beforepredataitem;D:beforepredataitem;M:beforepredataitem;base:predataitem;base:aftergetrecord;B1:afteraftergetrecord;B2:afteraftergetrecord;D:afteraftergetrecord;M:afteraftergetrecord;' then
            Error('order: %1', Got);
    end;
}"#;

const TEST_HOLDER: &str = r#"
codeunit 62992 T
{
    Subtype = Test;
    [Test] procedure Run()
    var R: Record "XO Row"; Log: Codeunit "XO Log"; Rep: Report "XO Report"; Got: Text;
    begin
        R.Id := 1; R.Insert();
        Log.Take();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'A1:beforepredataitem;B1:beforepredataitem;M:beforepredataitem;base:predataitem;base:aftergetrecord;A1:afteraftergetrecord;B1:afteraftergetrecord;M:afteraftergetrecord;' then
            Error('order: %1', Got);
    end;
}"#;

/// Several extensions in one of two apps without a path: the open probe (SeveralExtensionsOrder.al TwoApps_*) measures the
/// app id order whatever the names; a flagged pass (assumption `report-ext-independent-app-order`).
#[test]
fn several_extensions_in_one_of_two_apps_without_a_path_are_a_flagged_pass() {
    let a = BASE.to_string();
    // B (app1) holds two extensions, M (app2) one with the lowest object id.
    let b = format!("{}{}", ext(62940, "B2"), ext(62935, "B1"));
    let m = format!("{}{TEST_SEVERAL}", ext(62930, "M"));
    for names in [["app0", "app1", "app2"], ["base", "zulu", "alpha"]] {
        let names: Vec<String> = names.iter().map(|n| n.to_string()).collect();
        let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&m, &[0])], &names);
        assert_eq!(o, vec![("Run".to_string(), Outcome::Pass)], "{names:?}");
        assert_eq!(
            hits,
            vec![("Run".to_string(), vec![Assumption::ReportExtIndependentAppOrder])],
            "{names:?}"
        );
    }
}

/// Three apps without a path where one holds several extensions: the same app id order (SeveralExtensionsOrder.al ThreeApps_*).
#[test]
fn several_extensions_in_one_of_three_apps_without_a_path_are_a_flagged_pass() {
    let a = BASE.to_string();
    let b = format!("{}{}", ext(62940, "B2"), ext(62935, "B1"));
    let d = ext(62950, "D");
    let m = format!("{}{TEST_SEVERAL_THREE}", ext(62930, "M"));
    let names: Vec<String> = ["app0", "app1", "app2", "app3"].iter().map(|n| n.to_string()).collect();
    let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&d, &[0]), (&m, &[0])], &names);
    assert_eq!(o, vec![("Run".to_string(), Outcome::Pass)]);
    assert_eq!(
        hits,
        vec![("Run".to_string(), vec![Assumption::ReportExtIndependentAppOrder])]
    );
}

/// The app that holds the report's extensions applies first, the apps that depend on it and not on each other follow by app id
/// (SeveralExtensionsOrder.al DependencyPath_A2B2D1_*); a dependent app's extension with a lower object id than the holder's stays refused.
#[test]
fn a_holder_app_applies_first_then_the_independent_dependents() {
    let a = format!("{BASE}{}", ext(62925, "A1"));
    let b = ext(62940, "B1");
    let m = format!("{}{TEST_HOLDER}", ext(62945, "M"));
    let names: Vec<String> = ["app0", "app1", "app2"].iter().map(|n| n.to_string()).collect();
    let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&m, &[0])], &names);
    assert_eq!(o, vec![("Run".to_string(), Outcome::Pass)]);
    assert_eq!(
        hits,
        vec![("Run".to_string(), vec![Assumption::ReportExtIndependentAppOrder])]
    );
    // Both dependents' ids below the holder's, the ids of corpus pull request 2134 (DependencyPath_A2B2D1_*).
    let b = ext(62920, "B1");
    let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&m, &[0])], &names);
    assert_eq!(o, vec![("Run".to_string(), Outcome::Pass)]);
    assert_eq!(
        hits,
        vec![("Run".to_string(), vec![Assumption::ReportExtIndependentAppOrder])]
    );
}

/// [`TEST`] for the extensions tagged `tags`, in that order.
fn test_for(tags: &[&str]) -> String {
    let each = |trigger: &str| tags.iter().map(|t| format!("{t}:{trigger};")).collect::<String>();
    let expected = format!(
        "{}base:predataitem;base:aftergetrecord;{}",
        each("beforepredataitem"),
        each("afteraftergetrecord")
    );
    let start = TEST.find("if Got <> '").unwrap() + "if Got <> '".len();
    let end = start + TEST[start..].find('\'').unwrap();
    format!("{}{expected}{}", &TEST[..start], &TEST[end..])
}

/// Apps on one dependency path apply dependency first, whatever the object ids (corpus pull request 2134,
/// DependencyPath_A2B2D1_*, a flagged pass).
#[test]
fn apps_with_a_path_and_ids_against_it_run_in_dependency_order() {
    let names: Vec<String> = ["app0", "app1", "app2"].iter().map(|n| n.to_string()).collect();
    let marked = vec![("Run".to_string(), vec![Assumption::ReportExtIndependentAppOrder])];
    let pass = vec![("Run".to_string(), Outcome::Pass)];
    // Two apps.
    let b = ext(62940, "B");
    let m = format!("{}{}", ext(62930, "M"), test_for(&["B", "M"]));
    let (o, hits) = run_marked(&[(BASE, &[]), (&b, &[0]), (&m, &[0, 1])], &names);
    assert_eq!((o, hits), (pass.clone(), marked.clone()));
    // Three apps.
    let a = format!("{BASE}{}", ext(62950, "A"));
    let m = format!("{}{}", ext(62930, "M"), test_for(&["A", "B", "M"]));
    let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&m, &[0, 1])], &names);
    assert_eq!((o, hits), (pass.clone(), marked.clone()));
    // Two extensions of one app around one of its dependent.
    let a = format!("{BASE}{}{}", ext(62910, "A"), ext(62930, "M"));
    let b = format!("{}{}", ext(62920, "B"), test_for(&["A", "M", "B"]));
    let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0])], &names[..2]);
    assert_eq!((o, hits), (pass, marked));
}

/// A table that declares a global variable of the report, as Base Application's General Ledger Setup declares one of
/// "Adjust Add. Reporting Currency".
const HOLDER: &str = r#"
table 62903 "XO Holder"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
    var Rep: Report "XO Report";
    procedure Answer(): Integer begin exit(42); end;
    procedure RunIt() begin Rep.UseRequestPage(false); Rep.RunModal(); end;
}"#;

/// A codeunit that declares a local variable of the report in each procedure, and one that declares a global of it.
const USERS: &str = r#"
codeunit 62904 "XO Local User"
{
    procedure Answer(): Integer
    var Rep: Report "XO Report";
    begin
        exit(42);
    end;
    procedure RunIt()
    var Rep: Report "XO Report";
    begin
        Rep.UseRequestPage(false); Rep.RunModal();
    end;
}
codeunit 62905 "XO Global User"
{
    var Rep: Report "XO Report";
    procedure Answer(): Integer begin exit(42); end;
    procedure RunIt() begin Rep.UseRequestPage(false); Rep.RunModal(); end;
}"#;

/// Test codeunit `T` for `user`, the type of an object that declares a variable of the report: `OtherCodeRuns` calls its
/// `Answer`, `RunningTheReport` its `RunIt`.
fn user_tests(user: &str) -> String {
    format!(
        r#"
codeunit 62990 T
{{
    Subtype = Test;
    [Test] procedure OtherCodeRuns()
    var U: {user};
    begin
        if U.Answer() <> 42 then Error('answer');
    end;
    [Test] procedure RunningTheReport()
    var U: {user}; R: Record "XO Row";
    begin
        R.Id := 1; R.Insert();
        U.RunIt();
    end;
}}"#
    )
}

/// The reason `ext_order.rs` refuses the order of the extensions for.
const ORDER_REASON: &str = "their order across apps is not pinned";

/// Runs the tests of `user` with extensions of four apps: `a` holds one, B and D depend on it alone, C depends on it and on B,
/// so only some of the other apps have a path.
fn run_partly_ordered(a: &str, ext: fn(u32, &str) -> String, user: &str) -> Vec<(String, Outcome)> {
    let (b, d, c) = (ext(62940, "B"), ext(62945, "D"), ext(62935, "C"));
    run(&[(a, &[]), (&b, &[0]), (&d, &[0]), (&c, &[0, 1]), (user, &[0, 1, 2, 3])])
}

/// A report whose extensions come from apps of which only some have a dependency path runs (corpus-pr3054:"RXI Tests" O1
/// and O6), and an object that holds a variable of it (a table, a codeunit's local and global) runs its other code.
#[test]
fn a_report_extended_by_apps_of_which_only_some_have_a_path_runs() {
    let a = format!("{BASE}{HOLDER}{USERS}{}", ext(62950, "A"));
    for user in [
        r#"Record "XO Holder""#,
        r#"Codeunit "XO Local User""#,
        r#"Codeunit "XO Global User""#,
    ] {
        let o = run_partly_ordered(&a, ext, &user_tests(user));
        assert!(
            matches!(&o[..], [(first, Outcome::Pass), (second, Outcome::Pass)]
                if first == "OtherCodeRuns" && second == "RunningTheReport"),
            "{user}: {o:?}"
        );
    }
}

/// A report with a reason of its own besides the order: `MaxIteration = 0` (al-sema `reports.rs` admits a positive number).
const REFUSED_REPORT: &str = r#"
report 62906 "XO Refused Report"
{
    ProcessingOnly = true;
    dataset { dataitem(Row; "XO Row") { MaxIteration = 0; } }
}
codeunit 62907 "XO Refused User"
{
    var Rep: Report "XO Refused Report";
    procedure Answer(): Integer begin exit(42); end;
    procedure RunIt() begin Rep.UseRequestPage(false); Rep.RunModal(); end;
}"#;

/// [`ext`] of "XO Refused Report".
fn refused_ext(id: u32, tag: &str) -> String {
    ext(id, tag)
        .replace("\"XO Report\"", "\"XO Refused Report\"")
        .replace("XO Ext", "XO Refused Ext")
}

/// Leaving the order out of the reasons a variable is refused for keeps the report's other reasons: its variable still
/// refuses the object that declares it, for that reason, and so does a run.
#[test]
fn a_refused_order_and_a_reason_of_its_own_refuse_the_variable_for_that_reason() {
    let a = format!("{BASE}{REFUSED_REPORT}{}", refused_ext(62950, "A"));
    let o = run_partly_ordered(&a, refused_ext, &user_tests(r#"Codeunit "XO Refused User""#));
    assert!(
        matches!(&o[..], [(_, Outcome::NotRun(first)), (_, Outcome::NotRun(second))]
            if [first, second].iter().all(|w| w.contains("maxiteration") && !w.contains(ORDER_REASON))),
        "{o:?}"
    );
}

/// A report with a procedure and a request page OnInit of its own, which [`init_ext`] extends with one more.
const INIT_REPORT: &str = r#"
report 62908 "XO Init Report"
{
    ProcessingOnly = true;
    dataset { dataitem(Row; "XO Row") { } }
    requestpage { trigger OnInit() var Log: Codeunit "XO Log"; begin Log.Add('base:oninit'); end; }
    procedure Answer(): Integer begin exit(42); end;
}"#;

/// A reportextension of "XO Init Report" that changes the run and adds a request page OnInit.
fn init_ext(id: u32, tag: &str) -> String {
    format!(
        r#"
reportextension {id} "XO Init Ext {tag}" extends "XO Init Report"
{{
    dataset
    {{
        modify(Row)
        {{
            trigger OnBeforePreDataItem() var Log: Codeunit "XO Log"; begin Log.Add('{tag}:beforepredataitem'); end;
        }}
    }}
    requestpage
    {{
        trigger OnInit() var Log: Codeunit "XO Log"; begin Log.Add('{tag}:oninit'); end;
    }}
}}"#
    )
}

/// A procedure call on a variable of the report, which runs OnInitReport and the request page's OnInit first, with no run.
const TEST_INIT: &str = r#"
codeunit 62990 T
{
    Subtype = Test;
    [Test] procedure CallAProcedure()
    var Rep: Report "XO Init Report";
    begin
        if Rep.Answer() <> 42 then Error('answer');
    end;
}"#;

/// The request page's OnInit runs when a procedure first uses the report (reports/request-page/
/// corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_TwoProceduresThenRun, corpus:"LT Y2 RP OnInit First Use"/OkHandler). When and in which order an OnInit a reportextension adds runs there is not pinned,
/// so the call is refused, also where no run follows that would refuse it: here with a refused order of the extensions.
#[test]
fn a_procedure_call_refuses_the_request_page_oninit_extensions_add_in_a_refused_order() {
    let a = format!("{BASE}{INIT_REPORT}{}", init_ext(62950, "A"));
    let o = run_partly_ordered(&a, init_ext, TEST_INIT);
    assert!(
        matches!(&o[..], [(_, Outcome::NotRun(why))]
            if why.contains("OnInit a reportextension adds") && why.contains("first uses")),
        "{o:?}"
    );
}

/// The same with one extension, whose order is pinned.
#[test]
fn a_procedure_call_refuses_the_request_page_oninit_one_extension_adds() {
    let a = format!("{BASE}{INIT_REPORT}");
    let b = init_ext(62950, "B");
    let o = run(&[(&a, &[]), (&b, &[0]), (TEST_INIT, &[0, 1])]);
    assert!(
        matches!(&o[..], [(_, Outcome::NotRun(why))]
            if why.contains("OnInit a reportextension adds") && why.contains("first uses")),
        "{o:?}"
    );
}

/// `ir::Report::independent_extension_apps` of "XO Report" for apps (each depends on the ones listed by index in `deps`).
fn independent_extension_apps(apps: &[(&str, &[usize])]) -> bool {
    let sources = apps
        .iter()
        .enumerate()
        .map(|(i, (src, deps))| AppSource {
            id: format!("app{i}"),
            name: format!("app{i}"),
            dependencies: deps.iter().map(|&d| format!("app{d}")).collect(),
            files: vec![(format!("app{i}.al"), src.to_string())],
        })
        .collect();
    let mut kinds = vec![AppKind::Dependency; apps.len()];
    *kinds.last_mut().unwrap() = AppKind::Workspace;
    let (ws, l) = al_sema::lower::compile_apps(sources, kinds, &Default::default());
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let report = l.program.objects.iter().find(|o| o.name == "XO Report").unwrap();
    report.report.as_ref().unwrap().independent_extension_apps
}

/// The label writer and the request page gate read `independent_extension_apps` for the shape the cells pin: one extension in
/// each of apps with no dependency path (corpus:"RPT Order Rule Tests"). A layout with several extensions in one app or a holder
/// app rests on the assumption and does not carry the bit (the open probe measures the order only).
#[test]
fn only_one_extension_per_independent_app_carries_the_independent_apps_bit() {
    let a = BASE.to_string();
    let (b, d) = (ext(62940, "B"), ext(62950, "D"));
    assert!(independent_extension_apps(&[
        (&a, &[]),
        (&b, &[0]),
        (&d, &[0]),
        (TEST, &[0])
    ]));
    let b2 = format!("{}{}", ext(62940, "B2"), ext(62935, "B1"));
    assert!(!independent_extension_apps(&[
        (&a, &[]),
        (&b2, &[0]),
        (&d, &[0]),
        (TEST, &[0])
    ]));
    let holder = format!("{a}{}", ext(62925, "A1"));
    assert!(!independent_extension_apps(&[
        (&holder, &[]),
        (&b, &[0]),
        (&d, &[0]),
        (TEST, &[0])
    ]));
}

const LABEL_REPORT: &str = r#"
table 62980 "XL Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }
report 62981 "XL Report" { dataset { dataitem(Row; "XL Row") { column(Id; Id) { } } } }
"#;

fn labelled(id: u32, tag: &str) -> String {
    format!("reportextension {id} \"XL Ext {tag}\" extends \"XL Report\" {{ labels {{ {tag}Label = '{tag}'; }} }}\n")
}

/// Saves "XL Report" as XML and errors unless the labels of `tags` come in that order.
fn label_test(tags: &[&str]) -> String {
    let checks: String = tags
        .windows(2)
        .map(|w| {
            format!(
                "if (StrPos(Xml, '{0}Label') = 0) or (StrPos(Xml, '{1}Label') <= StrPos(Xml, '{0}Label')) then Error(Xml);\n",
                w[0], w[1]
            )
        })
        .collect();
    format!(
        "codeunit 62982 T {{ Subtype = Test; [Test] procedure Run()
    var Buffer: Record \"XL Row\" temporary; Output: OutStream; Input: InStream; Line: Text; Xml: Text;
    begin
        Buffer.Data.CreateOutStream(Output);
        Report.SaveAs(Report::\"XL Report\", '', ReportFormat::Xml, Output);
        Buffer.Data.CreateInStream(Input);
        while not Input.EOS do begin Input.ReadText(Line); Xml += Line; end;
        {checks}
    end; }}"
    )
}

/// Labels follow the order of the extensions, however many apps a path holds (corpus pull request 2134,
/// DependencyPath_A2B2D1_Labels: two labels of one app in object id order, then the apps that depend on it).
#[test]
fn labels_follow_the_order_of_the_extensions_for_any_number_of_apps_on_a_path() {
    let marked = vec![("Run".to_string(), vec![Assumption::ReportExtIndependentAppOrder])];
    let pass = vec![("Run".to_string(), Outcome::Pass)];
    let names: Vec<String> = ["app0", "app1", "app2"].iter().map(|n| n.to_string()).collect();
    // One app, two extensions.
    let one = format!(
        "{LABEL_REPORT}{}{}{}",
        labelled(62984, "Second"),
        labelled(62983, "First"),
        label_test(&["First", "Second"])
    );
    let (o, hits) = run_marked(&[(&one, &[])], &names[..1]);
    assert_eq!((o, hits), (pass.clone(), marked.clone()));
    // Three apps on one path, ids falling along it.
    let a = format!("{LABEL_REPORT}{}", labelled(62985, "A"));
    let b = labelled(62984, "B");
    let c = format!("{}{}", labelled(62983, "C"), label_test(&["A", "B", "C"]));
    let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&c, &[0, 1])], &names);
    assert_eq!((o, hits), (pass, marked));
}

/// An extension of "XO Report" with a trigger in each of the three phases.
fn phased_ext(id: u32, tag: &str) -> String {
    format!(
        r#"
reportextension {id} "XO Ext {tag}" extends "XO Report"
{{
    dataset
    {{
        modify(Row)
        {{
            trigger OnAfterAfterGetRecord() var Log: Codeunit "XO Log"; begin Log.Add('{tag}:row'); end;
        }}
    }}
    trigger OnPreReport() var Log: Codeunit "XO Log"; begin Log.Add('{tag}:pre'); end;
    trigger OnPostReport() var Log: Codeunit "XO Log"; begin Log.Add('{tag}:post'); end;
}}"#
    )
}

/// Runs "XO Report" with one app per entry of `apps` (its tag, the indexes of the apps it depends on besides the base app, and
/// whether it extends the report), the apps in app id order, and asserts that each trigger phase runs in `order`.
fn assert_app_order(apps: &[(&str, &[usize], bool)], order: &[&str]) {
    let base = apps.len();
    let each = |phase: &str| order.iter().map(|t| format!("{t}:{phase};")).collect::<String>();
    let expected = format!(
        "{}base:predataitem;base:aftergetrecord;{}{}",
        each("pre"),
        each("row"),
        each("post")
    );
    let start = TEST.find("if Got <> '").unwrap() + "if Got <> '".len();
    let end = start + TEST[start..].find('\'').unwrap();
    let test = format!("{}{expected}{}", &TEST[..start], &TEST[end..]);
    let mut sources: Vec<(String, Vec<usize>)> = apps
        .iter()
        .enumerate()
        .map(|(i, &(tag, deps, extends))| {
            let source = if extends {
                phased_ext(62910 + i as u32, tag)
            } else {
                String::new()
            };
            (source, deps.iter().copied().chain([base]).collect())
        })
        .collect();
    sources.push((BASE.to_string(), Vec::new()));
    sources.push((test, (0..=base).collect()));
    let sources: Vec<(&str, &[usize])> = sources.iter().map(|(s, d)| (s.as_str(), &d[..])).collect();
    let names: Vec<String> = (0..sources.len()).map(|i| format!("app{i}")).collect();
    let (o, hits) = run_marked(&sources, &names);
    assert_eq!(o, vec![("Run".to_string(), Outcome::Pass)], "{order:?}");
    assert_eq!(
        hits,
        vec![("Run".to_string(), vec![Assumption::ReportExtIndependentAppOrder])]
    );
}

/// Four and more extending apps, partly on paths: the extending apps and the apps they depend on are walked by app id,
/// dependencies first, each once (corpus pull request 3054, BC cells measured locally on the 28 series, minor 5). In the
/// chain k1 > k2 > k3 > k4, k3 extends nothing and reaches k4 before the unrelated u40. The second shape: the fourth
/// extending app d4 depends on c, which extends too, and on a and b through apps that do not.
#[test]
fn the_order_of_any_number_of_extending_apps_walks_the_apps_they_depend_on() {
    assert_app_order(
        &[
            ("k3", &[3], false),
            ("u40", &[], true),
            ("k2", &[0], true),
            ("k4", &[], true),
            ("k1", &[2], true),
        ],
        &["k4", "u40", "k2", "k1"],
    );
    assert_app_order(
        &[
            ("xx", &[4], false),
            ("c", &[], true),
            ("yy", &[3], false),
            ("b", &[], true),
            ("a", &[], true),
            ("d4", &[2, 1, 0], true),
        ],
        &["a", "c", "b", "d4"],
    );
}
