// Neighbors of the split of the carry's storage flag by kind (al-vm `StorageKinds`, al-testrun `carry_after.rs`). The shape of
// corpus SeqCompanyBoundaryFunction.al:4508 "SQFI Setup F P": an OnRun that only creates a number sequence and commits.
// A later codeunit that calls only IsolatedStorage reads nothing of it; one that calls NumberSequence reads what it left.

codeunit 55301 "SK A Setup Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if not NumberSequence.Exists('SKSEQ') then
            NumberSequence.Insert('SKSEQ');
        Commit();
    end;

    [Test]
    procedure A_Nothing()
    begin
    end;
}

// Only IsolatedStorage: the carry changed a number sequence only.
codeunit 55302 "SK B Isolated Storage Only"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure B_IsolatedStorageOnly()
    var
        Value: Text;
    begin
        IsolatedStorage.Set('SKKEY', 'v', DataScope::Module);
        if not IsolatedStorage.Get('SKKEY', DataScope::Module, Value) then
            Error('not stored');
    end;
}

// A NumberSequence call: the carry changed a number sequence.
codeunit 55303 "SK C Sequence Call"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure C_SequenceCall()
    begin
        if not NumberSequence.Exists('SKSEQ') then
            Error('missing');
    end;
}

// Both kinds in one run: the NumberSequence call reads what the carry left.
codeunit 55304 "SK D Both Kinds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure D_BothKinds()
    begin
        IsolatedStorage.Set('SKKEY2', 'v', DataScope::Module);
        if not NumberSequence.Exists('SKSEQ') then
            Error('missing');
    end;
}

// No call of either kind.
codeunit 55305 "SK E No Storage Call"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure E_NoCall()
    begin
    end;
}
