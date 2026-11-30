codeunit 69600 "CMFK R7 Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoAppTieInstallLogsTestTypeOfItsOwnCodeunit()
    var
        M: Record "CodeUnit Metadata";
        Log: Record "CMFK R7 D1 Log";
    begin
        M.Get(69611);
        Log.Get('TT');
        if Log.Value <> Format(M.TestType) then
            Error('TestType in install: %1, in the test session: %2', Log.Value, Format(M.TestType));
    end;

    [Test]
    procedure TwoAppTieOtherInstallStands()
    var
        Log: Record "CMFK R7 D2 Log";
    begin
        Log.Get('D2');
    end;
}
