//! The caller a missing-codeunit error names. A `Codeunit.Run` the test method issues itself names the test runner
//! (corpus:"LT AZ Error Texts"/CodeunitRun_MissingId_RawText CodeunitRun_MissingId_RawText); one a helper codeunit issues
//! names the test codeunit (corpus:"W5 Missing Object Tests"/MissingCodeunit_FromHelperCodeunit MissingCodeunit_FromHelperCodeunit).

use al_testrun::Outcome;

const SRC: &str = r#"
codeunit 69995 "MC Helper"
{
    procedure RunMissing(Id: Integer) begin Codeunit.Run(Id); end;
    procedure RunReport(Id: Integer) begin LocalReport(Id); end;
    local procedure LocalReport(Id: Integer) begin InnerReport(Id); end;
    local procedure InnerReport(Id: Integer) begin Report.Run(Id); end;
}
codeunit 69996 "MC Tests"
{
    Subtype = Test;
    local procedure Check(Want: Text; Got: Text) begin if Want <> Got then Error('want [%1] got [%2]', Want, Got); end;
    [Test] procedure Direct()
    var Ok: Boolean;
    begin
        asserterror Ok := Codeunit.Run(80748);
        Check('You tried to invoke the CodeUnit object with the ID 80748 from the object Test Runner - Mgt. An object with that ID does not exist in the current application compiled with emit version 29022.', GetLastErrorText());
        Check('AL:MetadataNotFound', GetLastErrorCode());
    end;
    [Test] procedure ViaHelper()
    var H: Codeunit "MC Helper";
    begin
        asserterror H.RunMissing(80748);
        Check('You tried to invoke the CodeUnit object with the ID 80748 from the object MC Tests. An object with that ID does not exist in the current application compiled with emit version 29022.', GetLastErrorText());
    end;
}
codeunit 69997 "MC Refused"
{
    Subtype = Test;
    [Test] procedure CodeOfAReportBelowAHelper()
    var H: Codeunit "MC Helper";
    begin
        asserterror H.RunReport(80748);
        if GetLastErrorCode() <> 'AL:MetadataNotFound' then Error(GetLastErrorCode());
    end;
    [Test] procedure TextOfAReportBelowAHelper()
    var H: Codeunit "MC Helper";
    begin
        asserterror H.RunReport(80748);
        if GetLastErrorText() = '' then Error('no text');
    end;
}
"#;

/// BC names the object of the frame below the calling one (corpus:"MOC Missing Caller Tests"/HelperLocal_Codeunit), not the
/// test codeunit. No cell runs a report two local procedures deep, so a read of the text refuses; the code is known.
#[test]
fn a_missing_report_below_a_helper_has_its_code_and_no_text() {
    let o = al_testkit::outcomes_in_with(SRC, "MC Refused", |e| {
        e.emit_version = al_vm::emit_version::EmitVersion::known(29022)
    });
    assert_eq!(o[0].1, Outcome::Pass);
    assert!(
        matches!(&o[1].1, Outcome::NotRun(why) if why.contains("the caller the missing-object error names")),
        "{:?}",
        o[1].1
    );
}

#[test]
fn a_missing_codeunit_names_the_test_runner_or_the_test_codeunit() {
    // The number is the emit version of the run's build (al-vm `emit_version`), here one the test names.
    let o = al_testkit::outcomes_in_with(SRC, "MC Tests", |e| {
        e.emit_version = al_vm::emit_version::EmitVersion::known(29022)
    });
    for (n, o) in o {
        assert_eq!(o, Outcome::Pass, "{n}");
    }
}
