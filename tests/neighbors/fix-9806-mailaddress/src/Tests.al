// Issue 9806: four installs call System.Net.Mail.MailAddress the way Email Account Impl. ConvertEmailAddress does
// (A, D: the constructor in a TryFunction, then Address; D's text is invalid) and read the other members corpus
// AfMailAddress.al pins (B: DisplayName, User, Host, ToString; C: the constructor with two arguments). Each writes
// its own row. The values are AfMailAddress.al's cells for the same texts.
codeunit 54290 "FP MailAddr Tests"
{
    Subtype = Test;

    [Test]
    procedure RowOfAExists()
    var
        R: Record "FP MailAddr TA";
    begin
        R.Get('A');
        if R.Value <> 'john.doe@example.com' then
            Error('row A: %1', R.Value);
    end;

    [Test]
    procedure RowOfBExists()
    var
        R: Record "FP MailAddr TB";
    begin
        R.Get('B');
        if R.Value <> 'john.doe@example.com|John Doe|john.doe|example.com|"John Doe" <john.doe@example.com>' then
            Error('row B: %1', R.Value);
    end;

    [Test]
    procedure RowOfCExists()
    var
        R: Record "FP MailAddr TC";
    begin
        R.Get('C');
        if R.Value <> 'jane@example.org|Jane|jane|example.org' then
            Error('row C: %1', R.Value);
    end;

    [Test]
    procedure RowOfDExists()
    var
        R: Record "FP MailAddr TD";
    begin
        R.Get('D');
        if R.Value <> 'invalid' then
            Error('row D: %1', R.Value);
    end;

    [Test]
    procedure ControlTouchesNoInstalledTable()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}
