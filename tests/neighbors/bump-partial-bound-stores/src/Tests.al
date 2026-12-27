codeunit 78840 "PS Partial Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBeforeItsSecondStartSession()
    var
        R: Record "PS Partial Row";
        Id: Integer;
    begin
        R.K := 'P';
        R.Insert();
        Commit();
        if R.Count() > 0 then
            Error('boom');
        StartSession(Id, Codeunit::"PS Quiet Session");
    end;
}

codeunit 78850 "PS Sequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenSequence()
    begin
        if NumberSequence.Exists('PS_OPEN') then;
    end;
}

codeunit 78851 "PS Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenKey()
    begin
        if IsolatedStorage.Contains('PS_OPEN') then;
    end;
}

codeunit 78852 "PS Named Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfATableTheOpenOnlyNames()
    var
        R: Record "PS Named Row";
    begin
        if R.IsEmpty() then;
    end;
}

codeunit 78853 "PS Other Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfATableNothingWrites()
    var
        R: Record "PS Other Row";
    begin
        if not R.IsEmpty() then
            Error('a row');
    end;
}
