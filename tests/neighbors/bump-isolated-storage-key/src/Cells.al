// Neighbors of the key rule of al-testrun `discovery.rs` `unpinned_reach` (al-vm `storage_kind.rs` `IsoScope`, pinned by
// corpus:"LT AC IsoStorage IsoLevel": a Get of another key, or of the same key in another scope, finds nothing).
// The OnRun of NI Writer (the discovery pass) sets the Module-scope key NIKEY. A later codeunit reads it only through a Get or Set
// that names NIKEY in the Module scope; any other method counts as any key.
codeunit 62100 "NI Writer"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if not IsolatedStorage.Contains('NIKEY', DataScope::Module) then
            IsolatedStorage.Set('NIKEY', 'x', DataScope::Module);
    end;

    [Test]
    procedure W_Runs()
    begin
    end;
}

codeunit 62101 "NI Other Key Set Get"
{
    // Served: Set and Get of another key.
    Subtype = Test;

    [Test]
    procedure OtherKey_SetGet()
    var
        V: Text;
    begin
        IsolatedStorage.Set('NIOTHER', 'v', DataScope::Module);
        if not IsolatedStorage.Get('NIOTHER', DataScope::Module, V) then
            Error('own key not read back');
    end;
}

codeunit 62102 "NI Same Key Get"
{
    // Refused (as main): Get of the changed key.
    Subtype = Test;

    [Test]
    procedure SameKey_Get()
    var
        V: Text;
    begin
        if not IsolatedStorage.Get('NIKEY', DataScope::Module, V) then
            Error('the key is missing');
    end;
}

codeunit 62103 "NI Same Key Set"
{
    // Refused (as main): Set of the changed key.
    Subtype = Test;

    [Test]
    procedure SameKey_Set()
    begin
        IsolatedStorage.Set('NIKEY', 'y', DataScope::Module);
    end;
}

codeunit 62104 "NI Other Key Contains"
{
    // Refused (as main): Contains names no slot (not pinned).
    Subtype = Test;

    [Test]
    procedure OtherKey_Contains()
    begin
        if IsolatedStorage.Contains('NIOTHER') then
            Error('present');
    end;
}

codeunit 62105 "NI Other Key Delete"
{
    // Refused (as main): Delete names no slot (not pinned).
    Subtype = Test;

    [Test]
    procedure OtherKey_Delete()
    begin
        if IsolatedStorage.Delete('NIOTHER') then
            Error('present');
    end;
}

codeunit 62106 "NI Same Key Case Spaces"
{
    // Refused (as main): the same key in other case and with trailing spaces (the case rule is not measured).
    Subtype = Test;

    [Test]
    procedure SameKey_CaseAndSpaces()
    var
        V: Text;
    begin
        if not IsolatedStorage.Get('nikey  ', DataScope::Module, V) then
            Error('the key is missing');
    end;
}

codeunit 62107 "NI Same Key Other Scope"
{
    // Served: the changed key read in the Company scope (a Get of the same key in another scope finds nothing).
    Subtype = Test;

    [Test]
    procedure SameKey_CompanyScope()
    var
        V: Text;
    begin
        if IsolatedStorage.Get('NIKEY', DataScope::Company, V) then
            Error('found in the company scope');
    end;
}

codeunit 62108 "NI Encrypted Other Key"
{
    // Refused (as main): SetEncrypted names no slot (not pinned).
    Subtype = Test;

    [Test]
    procedure OtherKey_SetEncrypted()
    begin
        IsolatedStorage.SetEncrypted('NIOTHER', 'v', DataScope::Module);
    end;
}
