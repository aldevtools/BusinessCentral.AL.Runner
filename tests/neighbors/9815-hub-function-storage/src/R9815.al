// The reporter's repro of al-runner issue 9815, unchanged.
codeunit 50100 "Hub Key Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        IsolatedStorage.Set('HUBKEY1', 'v0', DataScope::Module);
        IsolatedStorage.Set('HUBKEY2', 'v0', DataScope::Company);
    end;
}

codeunit 50101 "Hub Key Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('HUBKEY1', DataScope::Module) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.SetEncrypted('HUBKEY1', 'v1', DataScope::Module);
        IsolatedStorage.Set('HUBKEY2', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_ReadsModuleKey()
    var
        Value: Text;
    begin
        IsolatedStorage.Get('HUBKEY1', DataScope::Module, Value);
        if Value <> 'v0' then
            Error('Module key: expected v0, got %1', Value);
    end;

    [Test]
    procedure C_ReadsCompanyKey()
    var
        Value: Text;
    begin
        IsolatedStorage.Get('HUBKEY2', DataScope::Company, Value);
        if Value <> 'v0' then
            Error('Company key: expected v0, got %1', Value);
    end;
}
