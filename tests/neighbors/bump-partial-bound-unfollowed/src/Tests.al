codeunit 78870 "PU Partial Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FailsBehindAStartSession()
    var
        R: Record "PU Partial Row";
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"PU Quiet Session");
        R.K := 'P';
        R.Insert();
        Commit();
        if R.Count() > 0 then
            Error('boom');
    end;
}

codeunit 78880 "PU Branch Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheTableTheOpenDoesNotName()
    var
        R: Record "PU Branch Row";
    begin
        if R.IsEmpty() then;
    end;
}

// A later codeunit that ran as a whole wrote this table: a write the open does not name can have changed it first.
codeunit 78871 "PU Whole Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WholeWrites()
    var
        R: Record "PU Whole Row";
    begin
        R.K := 'W';
        R.Insert();
        Commit();
    end;
}

codeunit 78881 "PU Whole Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfALaterWholeCodeunitsTable()
    var
        R: Record "PU Whole Row";
    begin
        if R.Count() <> 1 then
            Error('%1 rows', R.Count());
    end;
}
