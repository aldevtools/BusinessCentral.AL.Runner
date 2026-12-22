// Issue 9806: as fix-9806-mailaddress, but each install calls a MailAddress member corpus AfMailAddress.al does not
// pin (A: Equals, B: GetHashCode, C: GetType). Each still touches everything; three tied installs have all their
// orders tried, on main and on head alike.
codeunit 54280 "FP MailAddrNk Tests"
{
    Subtype = Test;

    [Test]
    procedure RowOfAExists()
    var
        R: Record "FP MailAddrNk TA";
    begin
        R.Get('A');
        if R.Value <> 'equal' then
            Error('row A: %1', R.Value);
    end;

    [Test]
    procedure RowOfBExists()
    var
        R: Record "FP MailAddrNk TB";
    begin
        R.Get('B');
        if R.Value <> 'same hash' then
            Error('row B: %1', R.Value);
    end;

    [Test]
    procedure RowOfCExists()
    var
        R: Record "FP MailAddrNk TC";
    begin
        R.Get('C');
        if R.Value <> 'System.Net.Mail.MailAddress' then
            Error('row C: %1', R.Value);
    end;

    [Test]
    procedure ControlTouchesNoInstalledTable()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}
