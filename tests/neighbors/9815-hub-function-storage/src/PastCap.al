// The last test hub-function-storage measures is the 30th (hub_rollback.rs LAST_MEASURED_TEST). Past it: a Get not
// preceded by a write of the key in the same test is refused while the key holds the put-back value; a Contains and a
// Set then Get keep main's result and run after the refusal (flagged ran-after-refused-step); a Get after an earlier
// test's write is main's result (T34).
codeunit 98180 "N15 K5 Past Cap"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB39', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T03_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T04_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T05_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T06_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T07_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T08_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T09_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T10_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T11_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T12_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T13_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T14_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T15_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T16_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T17_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T18_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T19_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T20_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T21_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T22_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T23_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T24_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T25_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T26_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T27_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T28_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T29_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T30_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T31_GetRefused()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T32_Contains()
    begin
        if not IsolatedStorage.Contains('NB39', DataScope::Company) then
            Error('missing');
    end;

    [Test]
    procedure T33_SetThenGet()
    var
        V: Text;
    begin
        IsolatedStorage.Set('NB39', 'v3', DataScope::Company);
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v3' then
            Error('got %1', V);
    end;

    [Test]
    procedure T34_GetAfterEarlierWrite()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v3' then
            Error('got %1', V);
    end;
}

// Past the 30th test, a Get whose value does not decide the result: main passes, head refuses.
codeunit 98187 "N15 K5 Past Cap Not Deciding"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB40', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_NoRead()
    begin
    end;

    [Test]
    procedure T03_NoRead()
    begin
    end;

    [Test]
    procedure T04_NoRead()
    begin
    end;

    [Test]
    procedure T05_NoRead()
    begin
    end;

    [Test]
    procedure T06_NoRead()
    begin
    end;

    [Test]
    procedure T07_NoRead()
    begin
    end;

    [Test]
    procedure T08_NoRead()
    begin
    end;

    [Test]
    procedure T09_NoRead()
    begin
    end;

    [Test]
    procedure T10_NoRead()
    begin
    end;

    [Test]
    procedure T11_NoRead()
    begin
    end;

    [Test]
    procedure T12_NoRead()
    begin
    end;

    [Test]
    procedure T13_NoRead()
    begin
    end;

    [Test]
    procedure T14_NoRead()
    begin
    end;

    [Test]
    procedure T15_NoRead()
    begin
    end;

    [Test]
    procedure T16_NoRead()
    begin
    end;

    [Test]
    procedure T17_NoRead()
    begin
    end;

    [Test]
    procedure T18_NoRead()
    begin
    end;

    [Test]
    procedure T19_NoRead()
    begin
    end;

    [Test]
    procedure T20_NoRead()
    begin
    end;

    [Test]
    procedure T21_NoRead()
    begin
    end;

    [Test]
    procedure T22_NoRead()
    begin
    end;

    [Test]
    procedure T23_NoRead()
    begin
    end;

    [Test]
    procedure T24_NoRead()
    begin
    end;

    [Test]
    procedure T25_NoRead()
    begin
    end;

    [Test]
    procedure T26_NoRead()
    begin
    end;

    [Test]
    procedure T27_NoRead()
    begin
    end;

    [Test]
    procedure T28_NoRead()
    begin
    end;

    [Test]
    procedure T29_NoRead()
    begin
    end;

    [Test]
    procedure T30_NoRead()
    begin
    end;

    [Test]
    procedure T31_GetValueNotDeciding()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB40', DataScope::Company, V);
        if V = '' then
            Error('empty');
    end;
}

// Past the 30th test, a Get of a key a later test rewrote (test 10): the store holds main's value, served as main.
codeunit 98188 "N15 K5 Past Cap Rewritten"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB41', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_NoRead()
    begin
    end;

    [Test]
    procedure T03_NoRead()
    begin
    end;

    [Test]
    procedure T04_NoRead()
    begin
    end;

    [Test]
    procedure T05_NoRead()
    begin
    end;

    [Test]
    procedure T06_NoRead()
    begin
    end;

    [Test]
    procedure T07_NoRead()
    begin
    end;

    [Test]
    procedure T08_NoRead()
    begin
    end;

    [Test]
    procedure T09_NoRead()
    begin
    end;

    [Test]
    procedure T10_Writes()
    begin
        IsolatedStorage.Set('NB41', 'v5', DataScope::Company);
    end;

    [Test]
    procedure T11_NoRead()
    begin
    end;

    [Test]
    procedure T12_NoRead()
    begin
    end;

    [Test]
    procedure T13_NoRead()
    begin
    end;

    [Test]
    procedure T14_NoRead()
    begin
    end;

    [Test]
    procedure T15_NoRead()
    begin
    end;

    [Test]
    procedure T16_NoRead()
    begin
    end;

    [Test]
    procedure T17_NoRead()
    begin
    end;

    [Test]
    procedure T18_NoRead()
    begin
    end;

    [Test]
    procedure T19_NoRead()
    begin
    end;

    [Test]
    procedure T20_NoRead()
    begin
    end;

    [Test]
    procedure T21_NoRead()
    begin
    end;

    [Test]
    procedure T22_NoRead()
    begin
    end;

    [Test]
    procedure T23_NoRead()
    begin
    end;

    [Test]
    procedure T24_NoRead()
    begin
    end;

    [Test]
    procedure T25_NoRead()
    begin
    end;

    [Test]
    procedure T26_NoRead()
    begin
    end;

    [Test]
    procedure T27_NoRead()
    begin
    end;

    [Test]
    procedure T28_NoRead()
    begin
    end;

    [Test]
    procedure T29_NoRead()
    begin
    end;

    [Test]
    procedure T30_NoRead()
    begin
    end;

    [Test]
    procedure T31_GetRewritten()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB41', DataScope::Company, V);
        if V <> 'v5' then
            Error('got %1', V);
    end;
}
