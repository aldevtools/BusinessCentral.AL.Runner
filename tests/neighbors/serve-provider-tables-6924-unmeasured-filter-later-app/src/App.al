codeunit 69600 "CMFK R7 Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallFilterOnTestTypeKeepsNoRowOfAnAppInstalledLater()
    var
        Log: Record "CMFK R7 D1 Log";
    begin
        Log.Get('TT');
        if Log.Value <> '0/0' then
            Error('counts in install: %1, expected 0/0', Log.Value);
    end;

    [Test]
    procedure TwoAppTieOtherInstallStands()
    var
        Log: Record "CMFK R7 D2 Log";
    begin
        Log.Get('D2');
    end;
}
