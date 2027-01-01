codeunit 81441 "LCR9 Final Data Tests"
{
    Subtype = Test;

    [Test]
    procedure Test_ALoginThatCountsOnTheFinalData()
    var
        Login: Codeunit "LCR9 Final Data Login";
    begin
        if not Login.LoggedInTwice() then
            Error('one login');
    end;
}
