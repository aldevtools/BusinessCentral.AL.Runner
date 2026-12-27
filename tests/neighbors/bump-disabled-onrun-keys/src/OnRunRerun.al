// OnRun that would do something else in its second run than in its first. The values asserted are BC's, measured in
// corpus PR 2941 (content commit b2e47712b7d6), OnRunIsoRerunCarry.al, codeunits 90962 to 90976: a later codeunit
// finds the value of one run. The writer's own test on runner 130450 sees the second run (codeunits "OK Own Writes").
table 78643 "OK Row"
{
    fields
    {
        field(1; "Key"; Code[20]) { }
    }

    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

codeunit 78643 "OK Run Count"
{
    SingleInstance = true;

    var
        Runs: Integer;

    procedure Raise(): Integer
    begin
        Runs += 1;
        exit(Runs);
    end;
}

codeunit 78644 "OK Probe"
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

    procedure FromRow(K: Code[20]; CommitRow: Boolean)
    var
        Row: Record "OK Row";
    begin
        if Row.Get(K) then
            IsolatedStorage.Set(K, 'row there', DataScope::Module)
        else begin
            Row."Key" := K;
            Row.Insert();
            if CommitRow then
                Commit();
            IsolatedStorage.Set(K, 'no row', DataScope::Module);
        end;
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

// Sets the key that "OK Rerun Writes" toggles.
codeunit 78645 "OK Rerun Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-TOGGLE-EARLIER', 'v', DataScope::Module);
    end;

    [Test]
    procedure Sets()
    begin
    end;
}

codeunit 78646 "OK Rerun Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
        Counter: Codeunit "OK Run Count";
    begin
        Probe.Toggle('OK-TOGGLE');
        Probe.Toggle('OK-HELD-TOGGLE');
        Probe.Toggle('OK-TOGGLE-EARLIER');
        Probe.SecondValue('OK-SECOND');
        IsolatedStorage.Set('OK-COUNT', Format(Counter.Raise()), DataScope::Module);
        Probe.FromRow('OK-ROW', false);
        Probe.FromRow('OK-ROW-COMMIT', true);
    end;

    [Test]
    procedure Writes()
    begin
    end;
}

codeunit 78647 "OK Rerun Commit Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-TOGGLE-END');
        Probe.SecondValue('OK-SECOND-END');
        Commit();
    end;

    [Test]
    procedure Writes()
    begin
    end;
}

codeunit 78648 "OK Rerun Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "OK Probe";

    [Test]
    procedure Toggle_Absent()
    begin
        Probe.Expect('OK-TOGGLE', 'v');
    end;

    [Test]
    procedure Toggle_SetByInstall()
    begin
        Probe.Expect('OK-HELD-TOGGLE', 'absent');
    end;

    [Test]
    procedure Toggle_SetByEarlierOnRun()
    begin
        Probe.Expect('OK-TOGGLE-EARLIER', 'absent');
    end;

    [Test]
    procedure SecondValue()
    begin
        Probe.Expect('OK-SECOND', 'first');
    end;

    [Test]
    procedure SingleInstanceCount()
    begin
        Probe.Expect('OK-COUNT', '1');
    end;

    [Test]
    procedure FromRow()
    begin
        Probe.Expect('OK-ROW', 'no row');
    end;

    [Test]
    procedure FromRow_CommitAfterInsert()
    begin
        Probe.Expect('OK-ROW-COMMIT', 'no row');
    end;

    [Test]
    procedure Toggle_CommitAtEnd()
    begin
        Probe.Expect('OK-TOGGLE-END', 'v');
    end;

    [Test]
    procedure SecondValue_CommitAtEnd()
    begin
        Probe.Expect('OK-SECOND-END', 'first');
    end;
}

// No TestPermissions: the route of runner 130450, where BC's test sees what the second run of OnRun did.
codeunit 78649 "OK Own Writes"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Probe: Codeunit "OK Probe";
    begin
        Probe.Toggle('OK-OWN-TOGGLE');
        Probe.SecondValue('OK-OWN-SECOND');
    end;

    var
        Probe: Codeunit "OK Probe";

    [Test]
    procedure OwnTest_Toggle()
    begin
        Probe.Expect('OK-OWN-TOGGLE', 'absent');
    end;

    [Test]
    procedure OwnTest_SecondValue()
    begin
        Probe.Expect('OK-OWN-SECOND', 'second');
    end;
}
