codeunit 81360 "LCR7 Version Tests"
{
    Subtype = Test;

    // The login stored a row version. Must not end with a value.
    [Test]
    procedure Test_ReadsAStoredRowVersion()
    var
        Login: Codeunit "LCR7 Version Login";
    begin
        Error('RESULT|%1', Login.Stored());
    end;
}
