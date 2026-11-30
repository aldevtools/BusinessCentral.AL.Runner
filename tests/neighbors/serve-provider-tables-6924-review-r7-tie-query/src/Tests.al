codeunit 69490 "CMFK Tests"
{
    Subtype = Test;

    local procedure Logged(Value: Text; Expected: Text; What: Text)
    begin
        if Value <> Expected then
            Error('%1: %2, expected %3', What, Value, Expected);
    end;

    [Test]
    procedure InstallQueryColumnTestTypeIsTheTestSessions()
    var
        L1: Record "CMFK D1 Log";
        M: Record "CodeUnit Metadata";
    begin
        L1.Get('QTT');
        M.Get(69410);
        Logged(L1.Value, Format(M.TestType), 'TestType by a query column');
    end;
}
