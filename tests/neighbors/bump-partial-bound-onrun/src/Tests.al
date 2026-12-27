// The OnRun trigger fails before its StartSession: the codeunit was not run as a whole.
codeunit 78780 "PO Failed OnRun"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Kept: Codeunit "PO Kept";
        Id: Integer;
    begin
        if Kept.Count() > 0 then
            Error('boom');
        StartSession(Id, Codeunit::"PO Quiet Session");
    end;

    [Test]
    procedure BehindTheFailedOnRun()
    begin
    end;
}

codeunit 78790 "PO Opened Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenTable()
    var
        R: Record "PO Opened Row";
    begin
        if R.IsEmpty() then;
    end;
}

codeunit 78791 "PO Sequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenSequence()
    begin
        if NumberSequence.Exists('PO_OPEN') then;
    end;
}

codeunit 78792 "PO Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheOpenKey()
    begin
        if IsolatedStorage.Contains('PO_OPEN') then;
    end;
}

codeunit 78793 "PO Other Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfATableNothingWrites()
    var
        R: Record "PO Other Row";
    begin
        if not R.IsEmpty() then
            Error('a row');
    end;
}
