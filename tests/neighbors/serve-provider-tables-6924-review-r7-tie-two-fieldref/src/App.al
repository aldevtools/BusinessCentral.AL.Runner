codeunit 69700 "CMFK R7F Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoAppTieInstallLogsTestTypeOfItsOwnCodeunit()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK R7F D1 Log";
    begin
        M.Get(69711);
        Log.Get('TT');
        if Log.Value <> Format(M.TestType) then
            Error('TestType in install: %1, in the test session: %2', Log.Value, Format(M.TestType));
    end;

    [Test]
    procedure TwoAppTieOtherInstallStands()
    var
        Log: Record "CMFK R7F D2 Log";
    begin
        Log.Get('D2');
    end;
}
