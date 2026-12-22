// Neighbors of al-runner issue 9699: the subscriber fills 9034 by a direct call: Initialized only, outside any raise (the measured shape). The tests read the stand-in 9034.
codeunit 60951 "AZ Login Tests A"
{
    Subtype = Test;

    [Test]
    procedure ReadsCacheFirstTest()
    var
        Z: Codeunit "Azure AD User Subscribers";
    begin
        if not Z.Seen() then
            Error('9034 is not as the login left it');
    end;

    [Test]
    procedure FillsAgainSecondTest()
    var
        Z: Codeunit "Azure AD User Subscribers";
    begin
        Z.Fill();
        if not Z.Seen() then
            Error('9034 is not as the login left it');
    end;
}

codeunit 60952 "AZ Login Tests B"
{
    Subtype = Test;

    [Test]
    procedure ReadsCacheSecondCodeunit()
    var
        Z: Codeunit "Azure AD User Subscribers";
    begin
        if not Z.Seen() then
            Error('9034 is not as the login left it');
    end;
}
