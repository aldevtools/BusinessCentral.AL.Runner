codeunit 69600 "CMFK R7 Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoAppTieInstallLogsGetOfTheOtherAppsCodeunit()
    var
        Log: Record "CMFK R7 D1 Log";
    begin
        Log.Get('TT');
    end;

    [Test]
    procedure TwoAppTieOtherInstallStands()
    var
        Log: Record "CMFK R7 D2 Log";
    begin
        Log.Get('D2');
    end;
}
