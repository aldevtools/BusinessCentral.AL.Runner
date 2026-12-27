// The writer's own tests with no earlier codeunit that sets its keys. BC's values (corpus PR 2941, content commit
// b2e47712b7d6, OnRunIsoRerunCarry.al). The 130450 writer fails on main and head alike (runner issue 12196).
codeunit 78660 "OK Probe"
{
    procedure Toggle(K: Text)
    begin
        if IsolatedStorage.Contains(K, DataScope::Module) then
            IsolatedStorage.Delete(K, DataScope::Module)
        else
            IsolatedStorage.Set(K, 'v', DataScope::Module);
    end;

    procedure SecondValue(K: Text)
    begin
        if IsolatedStorage.Contains(K, DataScope::Module) then
            IsolatedStorage.Set(K, 'second', DataScope::Module)
        else
            IsolatedStorage.Set(K, 'first', DataScope::Module);
    end;

    procedure Expect(K: Text; Want: Text)
    var
        Found: Text;
    begin
        if not IsolatedStorage.Get(K, DataScope::Module, Found) then
            Found := 'absent';
        if Found <> Want then
            Error('%1 is %2, not %3', K, Found, Want);
    end;
}

codeunit 78661 "OK W Hub Alone"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-WA-HUB');
        Probe.SecondValue('OK-WA-HUB-SECOND');
    end;

    [Test]
    procedure Toggle()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-WA-HUB', 'v');
    end;

    [Test]
    procedure SecondValue()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-WA-HUB-SECOND', 'first');
    end;
}

codeunit 78662 "OK W Run Alone"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-WA-RUN');
        Probe.SecondValue('OK-WA-RUN-SECOND');
    end;

    [Test]
    procedure Toggle()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-WA-RUN', 'absent');
    end;

    [Test]
    procedure SecondValue()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Expect('OK-WA-RUN-SECOND', 'second');
    end;
}
