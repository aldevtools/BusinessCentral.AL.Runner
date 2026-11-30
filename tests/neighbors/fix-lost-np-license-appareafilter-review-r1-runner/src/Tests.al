// Review round 1 of PR 9727, H4: the cache read in OnBeforeTestRun of a test runner of this app (ReadsInBefore, main's refusal), next to a read from test code (ReadsCache, served).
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
    procedure ReadsCache()
    var
        C: Codeunit "NL Untouched";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    [Test]
    procedure ReadsInBefore()
    begin
    end;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}

// A test runner of this app (flags.txt `--test-runner 61536`), Microsoft's Test Runner shape (corpus
// tests/al-language-isolation-probe/src/IsolProbeRunnerCodeunit.Codeunit.al:11), that reads the cache in OnBeforeTestRun of ReadsInBefore.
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
    var
        C: Codeunit "NL Untouched";
    begin
        if FunctionName = 'ReadsInBefore' then
            if C.State() = '' then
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
