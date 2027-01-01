//! The caller a missing-codeunit error names. A `Codeunit.Run` the test method issues itself names the test runner
//! (corpus:"LT AZ Error Texts"/CodeunitRun_MissingId_RawText CodeunitRun_MissingId_RawText); one a helper codeunit issues
//! names the test codeunit (corpus:"W5 Missing Object Tests"/MissingCodeunit_FromHelperCodeunit MissingCodeunit_FromHelperCodeunit).

use al_testrun::Outcome;

const SRC: &str = r#"
codeunit 69995 "MC Helper"
{
    procedure RunMissing(Id: Integer) begin Codeunit.Run(Id); end;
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
"#;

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

const CODE_ONLY: &str = r#"
codeunit 69997 "MC Opener"
{
    procedure Open(Id: Integer) var Ref: RecordRef; begin Ref.Open(Id); end;
}
codeunit 69998 "MC Code"
{
    Subtype = Test;
    [Test] procedure Table()
    var Ref: RecordRef;
    begin
        asserterror Ref.Open(80748);
        if GetLastErrorCode() <> 'AL:MetadataNotFound' then Error(GetLastErrorCode());
    end;
    [Test] procedure TableFromAHelper()
    var Opener: Codeunit "MC Opener";
    begin
        asserterror Opener.Open(80748);
        if GetLastErrorCode() <> 'AL:MetadataNotFound' then Error(GetLastErrorCode());
    end;
}
"#;

/// The caller stands in the text only: a test that reads the code passes without a mark, as in a run that does not know the build
/// (`--no-deps`).
#[test]
fn a_read_of_the_code_alone_carries_no_assumption() {
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_in(CODE_ONLY, "MC Code") {
        assert_eq!(outcome, Outcome::Pass, "{name}");
        assert!(marks.is_empty(), "{name}: {marks:?}");
    }
}
