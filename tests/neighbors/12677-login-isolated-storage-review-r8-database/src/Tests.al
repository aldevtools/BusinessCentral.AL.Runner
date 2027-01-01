/// Per-database install code runs before any login of its install session.
codeunit 81410 "LCR8 Database Install"
{
    Subtype = Install;

    trigger OnInstallAppPerDatabase()
    var
        Setup: Record "LCR8 Database Setup";
    begin
        Setup.Code := 'SETUP';
        Setup.Insert();
    end;
}

codeunit 81411 "LCR8 Database Tests"
{
    Subtype = Test;

    // The login at the publish of the partner app and the test session's find other data. Must not end with a value.
    [Test]
    procedure Test_ReadsState()
    var
        Login: Codeunit "LCR8 Database Login";
    begin
        Error('state=%1', Login.Stored());
    end;
}
