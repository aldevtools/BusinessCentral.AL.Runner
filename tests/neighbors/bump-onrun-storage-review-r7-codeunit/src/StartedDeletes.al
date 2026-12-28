// The codeunit of a session that a test method starts deletes a key of an earlier codeunit's OnRun. Not measured on BC:
// the later codeunit answers as main does (not run).

codeunit 78720 "SS Del Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('SS-DEL', 'v', DataScope::Module);
    end;

    [Test]
    procedure Sets()
    begin
    end;
}

codeunit 78721 "SS Del Worker"
{
    trigger OnRun()
    begin
        IsolatedStorage.Delete('SS-DEL', DataScope::Module);
        IsolatedStorage.Set('SS-DEL-NEW', 'n', DataScope::Module);
    end;
}

codeunit 78722 "SS Del Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"SS Del Worker");
    end;
}

codeunit 78723 "SS Del Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads()
    var
        Found: Text;
    begin
        if not IsolatedStorage.Get('SS-DEL-NEW', DataScope::Module, Found) then
            Error('SS-DEL-NEW is absent');
    end;
}
