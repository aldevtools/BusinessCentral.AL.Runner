/// Reads no isolated storage: it runs beside the login, on both binaries.
codeunit 81412 "LCR8 Database No Storage"
{
    Subtype = Test;

    [Test]
    procedure Test_NoStorage()
    begin
    end;
}
