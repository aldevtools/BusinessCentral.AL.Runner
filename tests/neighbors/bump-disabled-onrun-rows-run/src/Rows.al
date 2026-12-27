// A writer on runner 130450 with an OnRun, behind a codeunit that changes another key. The writer's tests read nothing
// of that key.
codeunit 78660 "OK Rows Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-R-K', 'v', DataScope::Module);
    end;

    [Test]
    procedure Sets()
    begin
    end;
}

codeunit 78661 "OK R No Read"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-R-Y', 'y', DataScope::Module);
    end;

    [Test]
    procedure NoIsolatedStorageCall()
    begin
    end;

    [Test]
    procedure ReadsUnrelatedKey()
    begin
        if IsolatedStorage.Contains('OK-R-UNRELATED', DataScope::Module) then
            Error('there');
    end;
}
