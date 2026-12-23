//! A TableRelation lookup from a List whose ModalPageHandler only calls `Close()` (assumption relation-lookup-close-only,
//! open corpus PR 2349): what the gate admits, and what a call of the handler does to an admitted lookup.
//! The assumption id is read by its text, so each case also runs on a runtime without the entry.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const SRC: &str = r#"
table 69980 "LCO Rel"
{
    LookupPageId = "LCO Look";
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}
table 69981 "LCO Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Ref; Code[20]) { TableRelation = "LCO Rel"; }
    }
    keys { key(PK; "No.") { } }
}
page 69982 "LCO Look"
{
    PageType = List; SourceTable = "LCO Rel"; Editable = false;
    layout { area(Content) { repeater(Group) { field("No."; Rec."No.") { } } } }
}
page 69983 "LCO Hosts"
{
    PageType = List; SourceTable = "LCO Host";
    layout { area(Content) { repeater(Group) { field("No."; Rec."No.") { } field(Ref; Rec.Ref) { } } } }
}
codeunit 69984 "LCO Calls"
{
    procedure Quiet()
    begin
    end;

    procedure Write()
    var Rel: Record "LCO Rel";
    begin
        Rel."No." := 'W';
        Rel.Insert();
    end;

    procedure Fail()
    begin
        Error('callee failed');
    end;
}
"#;

/// The test codeunit: one test that looks the field up from the host opened with `open`, and its handler with the body
/// `handler`. Each case is an app of its own, so no case runs after another's refusal.
fn source(open: &str, handler: &str) -> String {
    format!(
        r#"{SRC}
codeunit 69985 "LCO Tests"
{{
    Subtype = Test;

    var
        Calls: Codeunit "LCO Calls";

    [Test]
    [HandlerFunctions('Handle')]
    procedure LookUp()
    var
        Host: TestPage "LCO Hosts";
    begin
        Host.{open}();
        Host.Ref.Lookup();
        Host.Close();
    end;

    [ModalPageHandler]
    procedure Handle(var Look: TestPage "LCO Look")
    begin
        {handler}
    end;
}}
"#
    )
}

/// The outcome of the case, and the ids of the assumptions it ran through.
fn run(open: &str, handler: &str) -> (Outcome, Vec<&'static str>) {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), source(open, handler))],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    let [r] = rt.results() else {
        panic!("{:?}", rt.results())
    };
    (r.outcome.clone(), r.assumptions.iter().map(|a| a.info().id).collect())
}

fn refused(open: &str, handler: &str, part: &str) {
    match run(open, handler).0 {
        Outcome::NotRun(why) => assert!(why.contains(part), "{why}"),
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_handler_that_only_closes_is_served_and_flagged() {
    let (outcome, marks) = run("OpenEdit", "Calls.Quiet(); Look.Close();");
    assert_eq!(outcome, Outcome::Pass);
    assert!(marks.contains(&"relation-lookup-close-only"), "{marks:?}");
}

#[test]
fn a_host_opened_with_open_view_keeps_the_refusal_of_close() {
    refused(
        "OpenView",
        "Look.Close();",
        "a TestPage.Close() in a ModalPageHandler of a page type or run",
    );
}

#[test]
fn a_call_of_the_handler_that_writes_a_table_is_refused_after_the_close() {
    refused(
        "OpenEdit",
        "Calls.Write(); Look.Close();",
        "after a call of the handler did more than write to a codeunit's memory",
    );
}

#[test]
fn a_call_of_the_handler_that_fails_after_the_close_keeps_its_error() {
    let (outcome, marks) = run("OpenEdit", "Look.Close(); Calls.Write(); Calls.Fail();");
    assert!(
        matches!(&outcome, Outcome::Fail(why) if why == "callee failed"),
        "{outcome:?}"
    );
    assert!(!marks.contains(&"relation-lookup-close-only"), "{marks:?}");
}

#[test]
fn a_call_of_the_handler_that_fails_before_the_close_keeps_its_error() {
    match run("OpenEdit", "Calls.Write(); Calls.Fail(); Look.Close();").0 {
        Outcome::Fail(why) => assert!(why.contains("callee failed"), "{why}"),
        other => panic!("{other:?}"),
    }
}
