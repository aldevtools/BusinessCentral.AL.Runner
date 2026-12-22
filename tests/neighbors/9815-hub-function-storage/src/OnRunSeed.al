// Keys seeded by the codeunit's OnRun (corpus PR 1832 IsolatedStorageHubChain.al, PR 1836 IsolatedStorageHubChain30.al:1313): the one served shape is one plain
// Set of a Text, then one Commit(); every other OnRun keeps main's result.
codeunit 98181 "N15 OnRun Seed"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        IsolatedStorage.Set('NO81', 'v0', DataScope::Company);
        Commit();
    end;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NO81', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO81', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T03_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO81', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T04_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO81', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T05_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO81', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T06_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO81', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T07_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO81', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T08_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO81', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

codeunit 98182 "N15 OnRun Seed No Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        IsolatedStorage.Set('NO82', 'v0', DataScope::Company);
    end;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NO82', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO82', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T03_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO82', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T04_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO82', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T05_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO82', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T06_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO82', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T07_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO82', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T08_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO82', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

codeunit 98183 "N15 OnRun Seed Two Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        IsolatedStorage.Set('NO83', 'v0', DataScope::Company);
        Commit();
        Commit();
    end;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NO83', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO83', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T03_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO83', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T04_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO83', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T05_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO83', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T06_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO83', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T07_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO83', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T08_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO83', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

codeunit 98184 "N15 OnRun Seed Set Late"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        Commit();
        IsolatedStorage.Set('NO84', 'v0', DataScope::Company);
    end;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NO84', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO84', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T03_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO84', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T04_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO84', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T05_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO84', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T06_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO84', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T07_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO84', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T08_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO84', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

codeunit 98185 "N15 OnRun Seed Two Sets"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        IsolatedStorage.Set('NO85', 'v9', DataScope::Company);
        IsolatedStorage.Set('NO85', 'v0', DataScope::Company);
        Commit();
    end;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NO85', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO85', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T03_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO85', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T04_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO85', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T05_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO85', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T06_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO85', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T07_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO85', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T08_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO85', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

codeunit 98186 "N15 OnRun Seed SetEncrypted"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    trigger OnRun()
    begin
        IsolatedStorage.SetEncrypted('NO86', 'v0', DataScope::Company);
        Commit();
    end;

    [Test]
    procedure T01_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NO86', 'v1', DataScope::Company);
    end;

    [Test]
    procedure T02_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO86', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T03_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO86', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T04_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO86', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T05_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO86', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T06_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO86', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T07_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO86', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;

    [Test]
    procedure T08_Reads()
    var
        V: Text;
    begin
        IsolatedStorage.Get('NO86', DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}
