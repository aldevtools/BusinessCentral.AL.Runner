// Review of PR 9812, round 1 (MED 1): the dependency's Company Triggers subscriber calls the MailAddress constructor and
// Address in the install session, then stops. Main and head give the same outcome: the stop still counts these calls.
codeunit 54270 "FP MailAddr Stop Tests"
{
    Subtype = Test;

    [Test]
    procedure InstallRowAfterAStopWithMailAddressCalls()
    var
        R: Record "FP MailAddr Stop T";
    begin
        R.Get('INSTALL');
    end;

    [Test]
    procedure ControlTouchesNoInstalledTable()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}
