// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::al_runner_tests::outcomes_through;
use super::*;

/// The caller of the missing-object error under a test runner codeunit of the workspace (ADR-066), and the two refusals
/// of the measured layouts (al-vm `missing_object.rs`). Corpus PR 1716 measures the direct cells under runner 130450, whose
/// caller of the test method is "Test Runner - Mgt"; under a workspace runner that caller is another object.
const SRC: &str = "
table 60400 \"MOC Row\"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 60401 \"MOC Runner\"
{
    Subtype = TestRunner;

    trigger OnRun()
    begin
        Codeunit.Run(60402);
    end;
}

codeunit 60402 \"MOC Runner Tests\"
{
    Subtype = Test;

    [Test]
    procedure A_DirectXmlPort()
    var
        Id: Integer;
    begin
        Id := 99999999;
        Xmlport.Run(Id);
    end;

    [Test]
    procedure B_DirectQuery()
    var
        Row: Record \"MOC Row\" temporary;
        OutS: OutStream;
        Id: Integer;
    begin
        Id := 99999999;
        Row.Data.CreateOutStream(OutS);
        Query.SaveAsXml(Id, OutS);
    end;
}

codeunit 60403 \"MOC Inner\"
{
    procedure RunCodeunitWithRecord(Id: Integer)
    var
        Row: Record \"MOC Row\";
    begin
        Codeunit.Run(Id, Row);
    end;

    procedure RunPage(Id: Integer)
    begin
        Page.Run(Id);
    end;
}

codeunit 60404 \"MOC Outer\"
{
    procedure RunCodeunitWithRecord(Id: Integer)
    var
        Inner: Codeunit \"MOC Inner\";
    begin
        Inner.RunCodeunitWithRecord(Id);
    end;

    procedure RunPage(Id: Integer)
    var
        Inner: Codeunit \"MOC Inner\";
    begin
        Inner.RunPage(Id);
    end;
}

codeunit 60405 \"MOC Top\"
{
    procedure RunPage(Id: Integer)
    var
        Outer: Codeunit \"MOC Outer\";
    begin
        Outer.RunPage(Id);
    end;
}

codeunit 60406 \"MOC Refusals\"
{
    Subtype = Test;

    [Test]
    procedure A_NestedCodeunitWithRecord()
    var
        Outer: Codeunit \"MOC Outer\";
    begin
        asserterror Outer.RunCodeunitWithRecord(99999999);
        if GetLastErrorCode() <> 'AL:MetadataNotFound' then
            Error('code %1', GetLastErrorCode());
        if GetLastErrorText() = '' then
            Error('no text');
    end;

    [Test]
    procedure B_DeepPage()
    var
        Top: Codeunit \"MOC Top\";
    begin
        asserterror Top.RunPage(99999999);
        if GetLastErrorCode() <> 'AL:MetadataNotFound' then
            Error('code %1', GetLastErrorCode());
        if GetLastErrorText() = '' then
            Error('no text');
    end;
}
";

const MAIN_XMLPORT: &str = "You tried to invoke the XmlPort object with the ID 99999999 from the object MOC Runner Tests. An object with that ID does not exist in the current application compiled with emit version 28015.";

// Corpus PR 1716 measures the direct `Xmlport.Run(Id)` and `Query.SaveAsXml(Id, OutS)` under runner 130450 only. Under a
// workspace test runner codeunit the xmlport keeps the answer it had before (the test codeunit) and the query refuses.
#[test]
fn a_direct_run_under_a_workspace_test_runner_is_not_the_measured_runner_cell() {
    let got = outcomes_through(SRC, 60402, Some(60401));
    assert_eq!(
        got[0],
        ("A_DirectXmlPort".to_string(), Outcome::Fail(MAIN_XMLPORT.into()))
    );
    assert_eq!(got[1].0, "B_DirectQuery");
    assert!(
        matches!(&got[1].1, Outcome::NotRun(why) if why.contains("Query.SaveAsXml")),
        "{:?}",
        got[1].1
    );
}

// A measured layout with an argument count it does not measure, and a page three procedures deep: the code answers, a
// read of the text refuses.
#[test]
fn an_unmeasured_form_of_a_measured_layout_refuses_a_read_of_the_text() {
    let got = outcomes_through(SRC, 60406, None);
    assert_eq!(got.len(), 2, "{got:?}");
    let why = [
        "for this CodeUnit run with 2 arguments",
        "for a page opened at no try depth by a frame other than the test method",
    ];
    for ((name, outcome), why) in got.iter().zip(why) {
        assert!(
            matches!(outcome, Outcome::NotRun(text) if text.contains("GetLastErrorText") && text.contains(why)),
            "{name}: {outcome:?}"
        );
    }
}
