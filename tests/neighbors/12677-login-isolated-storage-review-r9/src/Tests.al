/// Reads no isolated storage: runs on both sides.
codeunit 81442 "LCR9 Final Data Other Tests"
{
    Subtype = Test;

    [Test]
    procedure Test_ReadsNoIsolatedStorage()
    begin
    end;
}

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
