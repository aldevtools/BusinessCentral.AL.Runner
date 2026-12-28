// The codeunit of a session that a test method starts sets a key. Not measured on BC: the later codeunit answers as main
// does (not run).

codeunit 78721 "SS Run Worker"
{
    trigger OnRun()
    begin
        IsolatedStorage.Set('SS-RUN', 'n', DataScope::Module);
    end;
}

codeunit 78722 "SS Run Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"SS Run Worker");
    end;
}

codeunit 78723 "SS Run Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads()
    var
        Found: Text;
    begin
        if not IsolatedStorage.Get('SS-RUN', DataScope::Module, Found) then
            Error('SS-RUN is absent');
    end;
}
