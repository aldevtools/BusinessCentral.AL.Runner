/// The per-company install code of the later app: a row and a number sequence.
codeunit 81430 "LCR8 Stays Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Setup: Record "LCR8 Stays Setup";
    begin
        Setup.Code := 'SETUP';
        Setup.Insert();
        NumberSequence.Insert('LCR8Seq');
    end;
}

codeunit 81431 "LCR8 Stays Tests"
{
    Subtype = Test;

    [Test]
    procedure Test_AStoredAnswerStays()
    var
        Login: Codeunit "LCR8 Stays Login";
    begin
        if Login.Stored() <> 'new' then
            Error('state=%1', Login.Stored());
    end;
}
