// Review round 1 of PR 9898 (al-runner issue 6924), MED-1: a test runner of this app (Microsoft's Test Runner shape) reads
// its Test Method Line rows, which a partner login cache kept between codeunits served (`partner-login-enum-list-cache`),
// and answers false in OnBeforeTestRun for SkippedByRunner. Its Skipped row keeps the mark of the skip decision.
using System.TestTools.TestRunner;

codeunit 61530 "NL Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61531 "NL Rows Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
    end;

    [Test]
    procedure SkippedByRunner()
    begin
        Error('SkippedByRunner ran');
    end;
}

// A test runner of this app (flags.txt `--test-runner 61536`), Microsoft's Test Runner shape (corpus
// tests/al-language-isolation-probe/src/IsolProbeRunnerCodeunit.Codeunit.al:11), that skips SkippedByRunner in OnBeforeTestRun.
codeunit 61536 "NL Reading Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    TestIsolation = Codeunit;
    Permissions = tabledata "AL Test Suite" = rimd,
                  tabledata "Test Method Line" = rimd;

    trigger OnRun()
    begin
        ALTestSuite.Get(Rec."Test Suite");
        CurrentTestMethodLine.Copy(Rec);
        TestRunnerMgt.RunTests(Rec);
    end;

    trigger OnBeforeTestRun(CodeunitID: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
    begin
        if FunctionName = 'SkippedByRunner' then
            exit(false);
        exit(
          TestRunnerMgt.PlatformBeforeTestRun(
            CodeunitID, CopyStr(CodeunitName, 1, 30), CopyStr(FunctionName, 1, 128), FunctionTestPermissions, ALTestSuite.Name, CurrentTestMethodLine.GetFilter("Line No.")));
    end;

    trigger OnAfterTestRun(CodeunitID: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions; IsSuccess: Boolean)
    begin
        TestRunnerMgt.PlatformAfterTestRun(
          CodeunitID, CopyStr(CodeunitName, 1, 30), CopyStr(FunctionName, 1, 128), FunctionTestPermissions, IsSuccess, ALTestSuite.Name,
          CurrentTestMethodLine.GetFilter("Line No."));
    end;

    var
        ALTestSuite: Record "AL Test Suite";
        CurrentTestMethodLine: Record "Test Method Line";
        TestRunnerMgt: Codeunit "Test Runner - Mgt";
}
