// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::al_runner_tests::outcomes_through;
use super::*;

/// The caller of the missing-object error (al-vm `missing_object.rs`) where no corpus test can ask for it: under a test runner
/// codeunit of the workspace (ADR-066), and on the TestRunnerHub. corpus:"MOC Missing Caller Tests" measures the direct cells under runner
/// 130450, whose caller of the test method is "Test Runner - Mgt".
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

codeunit 60406 \"MOC Hub\"
{
    Subtype = Test;

    [Test]
    procedure A_Codeunit()
    begin
        asserterror Codeunit.Run(99999999);
        Error(GetLastErrorText());
    end;

    [Test]
    procedure B_Table()
    var
        Ref: RecordRef;
    begin
        asserterror Ref.Open(99999999);
        Error(GetLastErrorText());
    end;

    [Test]
    procedure C_XmlPortExport()
    var
        Row: Record \"MOC Row\" temporary;
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        asserterror Xmlport.Export(99999999, OutS);
        Error(GetLastErrorText());
    end;
}
";

const MAIN_XMLPORT: &str = "You tried to invoke the XmlPort object with the ID 99999999 from the object MOC Runner Tests. An object with that ID does not exist in the current application compiled with emit version 28015.";

// corpus:"MOC Missing Caller Tests" measures the direct `Xmlport.Run(Id)` and `Query.SaveAsXml(Id, OutS)` under runner 130450 only. Under a
// workspace test runner codeunit no cell measures the caller (a test cannot run one): the xmlport keeps the earlier answer, the test
// codeunit, and the query refuses.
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

// Runner 130450 calls the test method itself. The TestRunnerHub adds no AL frame from BC 28, and BC names the test codeunit there
// (datatypes/codeunit/run/MOCInner.Codeunit.al, its header). A codeunit keeps "Test Runner - Mgt" on the hub leg
// (`unmeasured_caller`).
#[test]
fn on_the_hub_a_table_and_an_xmlport_export_of_the_test_method_name_the_test_codeunit() {
    use super::record_ref_get_caller_tests::{caller, fail_texts};
    for bc in ["28.5", "29.0"] {
        for (hub_leg, named) in [(false, "Test Runner - Mgt"), (true, "MOC Hub")] {
            let texts = fail_texts(SRC, 60406, bc, hub_leg);
            let callers: Vec<&str> = texts.iter().map(|t| caller(t)).collect();
            assert_eq!(callers, ["Test Runner - Mgt", named, named], "BC {bc}, hub {hub_leg}");
        }
    }
}

// A codeunit the test method itself asks for. On the hub BC names the test codeunit, so "Test Runner - Mgt" there carries the mark of
// assumption `missing-object-caller`. The number at the end of the text is compared exactly on BC 29 only
// (corpus:"LT P160 Emit Version"/MissingCodeunit_InTestMethod), so it carries its own mark before.
#[test]
fn the_kept_name_on_the_hub_and_the_number_before_bc_29_are_marked() {
    use super::record_ref_get_caller_tests::fails_and_hits;
    const CALLER: &str = "missing-object-caller";
    const NUMBER: &str = "missing-object-emit-version-from-artifact";
    for (bc, hub_leg, marks) in [
        ("27.5", false, &[NUMBER][..]),
        ("28.5", false, &[NUMBER]),
        ("28.5", true, &[CALLER, NUMBER]),
        ("29.0", false, &[]),
        ("29.0", true, &[CALLER]),
    ] {
        let mut hits = fails_and_hits(SRC, 60406, bc, hub_leg).swap_remove(0).1;
        hits.sort_unstable();
        assert_eq!(hits, marks, "BC {bc}, hub {hub_leg}");
    }
}
