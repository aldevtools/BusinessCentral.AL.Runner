// The test fails before its StartSession, so no started session opened the company here. BC ran no more either, but what
// the codeunit can leave is asked of its whole reach, which holds the open of the session it can start.
codeunit 78750 "PF Partial Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeItsStartSession()
    var
        R: Record "PF Partial Row";
        Id: Integer;
    begin
        R.K := 'P';
        R.Insert();
        Commit();
        if R.Count() > 0 then
            Error('boom');
        StartSession(Id, Codeunit::"PF Quiet Session");
    end;
}

codeunit 78760 "PF Opened Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenTable()
    var
        R: Record "PF Opened Row";
    begin
        if R.IsEmpty() then;
    end;
}

codeunit 78761 "PF Sequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenSequence()
    begin
        if NumberSequence.Exists('PF_OPEN') then;
    end;
}

codeunit 78762 "PF Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenKey()
    begin
        if IsolatedStorage.Contains('PF_OPEN') then;
    end;
}

codeunit 78763 "PF Other Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfATableNothingWrites()
    var
        R: Record "PF Other Row";
    begin
        if not R.IsEmpty() then
            Error('a row');
    end;
}
