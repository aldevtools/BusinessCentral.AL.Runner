// A test runner codeunit with TestIsolation = Disabled writes a log row after a test that passed. GlobalLanguage(-5) stops
// "Stops" in al-runner, so the trigger does not write the row that it writes on BC.

table 50250 "SR Log" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }
table 50251 "SR Quiet" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { } } }

codeunit 50250 "SR Runner"
{
    Subtype = TestRunner;
    TableNo = "Test Method Line";
    TestIsolation = Disabled;
    trigger OnRun()
    begin
        Codeunit.Run(Rec."Test Codeunit");
    end;
    trigger OnAfterTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; Permissions: TestPermissions; Success: Boolean)
    var
        Log: Record "SR Log";
    begin
        if (FunctionName <> 'Stops') or not Success then
            exit;
        Log.K := 'AFTER';
        Log.Insert();
    end;
}
codeunit 50251 "SR Stops Early"
{
    Subtype = Test;
    [Test] procedure Stops() begin GlobalLanguage(-5); end;
}
codeunit 50252 "SR Log Reader"
{
    Subtype = Test;
    [Test] procedure TheLogOfTheRunnerTrigger() var L: Record "SR Log"; begin if not L.IsEmpty() then Error('rows'); end;
}
codeunit 50253 "SR Quiet Reader"
{
    Subtype = Test;
    [Test] procedure ATableNothingWrites() var Q: Record "SR Quiet"; begin if not Q.IsEmpty() then Error('rows'); end;
}
