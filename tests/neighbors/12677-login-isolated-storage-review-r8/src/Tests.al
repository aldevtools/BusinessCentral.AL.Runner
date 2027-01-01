/// The per-company install code of the later app: a row and a number sequence.
codeunit 81400 "LCR8 Writes Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Setup: Record "LCR8 Writes Setup";
    begin
        Setup.Code := 'SETUP';
        Setup.Insert();
        NumberSequence.Insert('LCR8Seq');
    end;
}

codeunit 81401 "LCR8 Writes Tests"
{
    Subtype = Test;

    [Test]
    procedure Test_AnAnswerStoredAnewMeetsTheLaterRow()
    var
        Login: Codeunit "LCR8 Writes Anew";
    begin
        if Login.Stored() <> 'ready' then
            Error('state=%1', Login.Stored());
    end;
}
