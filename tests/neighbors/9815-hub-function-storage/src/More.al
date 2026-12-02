// More neighbors of cells K4 and K5 of corpus PR 1749: the test order, a new key, another isolation, a later codeunit.

// K5's shape, then a third test reads the key: the cells read it in the next test only; it reads the put-back key
// through the assumption (the reporter's expected result in al-runner issue 9815).
codeunit 98170 "N15 Third Test Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB30', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_ReadsNothing()
    begin
    end;

    [Test]
    procedure C_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB30', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// K5's shape in the second test: a read-only test runs first, so the writer is not the codeunit's first test.
codeunit 98171 "N15 Not First Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_ReadsOnly()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB31', DataScope::Company, V);
    end;

    [Test]
    procedure B_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB31', 'v1', DataScope::Company);
    end;

    [Test]
    procedure C_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB31', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// K5's shape on a key the install code did not set.
codeunit 98172 "N15 New Key"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB32', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    begin
        if IsolatedStorage.Contains('NB32', DataScope::Company) then
            Error('found');
    end;
}

// K5's shape under RequiredTestIsolation = Codeunit.
codeunit 98173 "N15 Codeunit Isolation"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB33', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB33', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// K5's shape, then the next test writes the key again and a later codeunit reads it.
codeunit 98174 "N15 Next Test Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB34', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_ReadsAndWrites()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB34', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
        IsolatedStorage.Set('NB34', 'v2', DataScope::Company);
    end;
}

codeunit 98175 "N15 Later Codeunit Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB34', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// K5's shape, the next test writes the key (not put back: not the codeunit's first test), and a third test reads it:
// main's value (the next test's write), read through the assumption's mark.
codeunit 98176 "N15 Next Writes Third Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB35', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Writes()
    begin
        IsolatedStorage.Set('NB35', 'v2', DataScope::Company);
    end;

    [Test]
    procedure C_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB35', DataScope::Company, V);
        if V <> 'v2' then
            Error('got %1', V);
    end;
}

// Chains longer than the cells read: K4's shape with the key read in the third test, K5's with the fourth, and the fifth (an
// extrapolation of the readings of the probe in assumption hub-function-storage).
codeunit 98177 "N15 K4 Third Test Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.SetEncrypted('NB36', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB36', DataScope::Module, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure C_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB36', DataScope::Module, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

codeunit 98178 "N15 K5 Fourth Test Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB37', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB37', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure C_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB37', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure D_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB37', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

codeunit 98179 "N15 K5 Fifth Test Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB38', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB38', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure C_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB38', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure D_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB38', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure E_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB38', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}


// The chain run measured tests b to h. The ninth test: a Get is refused unless the test wrote the key first, a Contains and
// a Set keep main's result, and the refusal stays for a later test that did not write the key.
codeunit 98180 "N15 K5 Ninth Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NB39', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure C_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure D_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure E_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure F_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure G_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure H_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure I_GetRefused()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure J_Contains()
    begin
        if not IsolatedStorage.Contains('NB39', DataScope::Company) then
            Error('missing');
    end;

    [Test]
    procedure K_SetThenGet()
    var
        V: Text;
    begin
        IsolatedStorage.Set('NB39', 'v3', DataScope::Company);
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v3' then
            Error('got %1', V);
    end;

    [Test]
    procedure L_GetAfterEarlierWriteRefused()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NB39', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}
