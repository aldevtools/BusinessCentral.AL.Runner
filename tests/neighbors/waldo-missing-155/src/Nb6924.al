// Al-runner issue 6924: a test of a codeunit the run reached has a result. The runner of this app (flags.txt `--test-runner 50810`),
// Microsoft's Test Runner shape, answers false in OnBeforeTestRun for B_Skipped: neither its body nor OnAfterTestRun runs; the runner lists it as skipped.
using System.TestTools.TestRunner;

codeunit 50811 "Nb6924 Skipped Tests"
{
    Subtype = Test;

    [Test]
    procedure A_Passes()
    begin
    end;

    [Test]
    procedure B_Skipped()
    begin
        Error('B ran');
    end;

    [Test]
    procedure C_Passes()
    begin
    end;
}

// The neighbor: no method of this codeunit is skipped.
codeunit 50812 "Nb6924 Other Tests"
{
    Subtype = Test;

    [Test]
    procedure D_Passes()
    begin
    end;

    [Test]
    procedure E_Fails()
    begin
        Error('E fails');
    end;
}

codeunit 50810 "Nb6924 Skipping Runner"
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
        if FunctionName = 'B_Skipped' then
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
