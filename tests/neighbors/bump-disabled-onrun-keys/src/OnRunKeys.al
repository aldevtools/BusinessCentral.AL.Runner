codeunit 78640 "OK Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        IsolatedStorage.Set('OK-GONE', 'before', DataScope::Module);
        IsolatedStorage.Set('OK-HELD', 'before', DataScope::Module);
        IsolatedStorage.Set('OK-HELD-TOGGLE', 'v', DataScope::Module);
    end;
}

codeunit 78641 "OK Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-NEW', 'onrun', DataScope::Module);
        IsolatedStorage.Delete('OK-GONE', DataScope::Module);
        IsolatedStorage.Set('OK-HELD', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure Writes()
    begin
    end;
}

codeunit 78642 "OK Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetKey_IsFound()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('OK-NEW', DataScope::Module, T) then
            Error('missing');
    end;

    [Test]
    procedure DeletedKey_IsGone()
    begin
        if IsolatedStorage.Contains('OK-GONE', DataScope::Module) then
            Error('still there');
    end;

    [Test]
    procedure PresentKeySet_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('OK-HELD', DataScope::Module, T) then
            Error('missing');
    end;
}
