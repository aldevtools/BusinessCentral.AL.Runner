// A codeunit after a chain member whose numbers or isolated storage are not followed is refused per test, not whole
// (carry_after.rs After::refused). Shape of corpus:"PA Misc Contracts" (TestProbeSessionMiscContracts.al:547) after
// corpus:"LT SRB D9" and corpus:"LT Y57 Blank Key Isolation" in the hub chain (al-runner issue 10496 is not served here).
codeunit 55300 "HR Installer"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('HRSEQ');
    end;
}

// Takes a number from HRSEQ and deletes it: the later codeunits' view of HRSEQ is not pinned.
codeunit 55301 "HR A Deletes Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_TakesAndDeletes()
    begin
        if NumberSequence.Next('HRSEQ') <> 0 then
            Error('first number');
        NumberSequence.Delete('HRSEQ');
    end;
}

// Changes isolated storage under Disabled isolation: every later codeunit sees it, not followed.
codeunit 55302 "HR B Sets Key"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure B_SetsKey()
    begin
        IsolatedStorage.Set('HRK', 'v', DataScope::Module);
        Commit();
    end;
}

// Sequence tests after the sequence carry: tests that call no sequence, one that reads another name, then the refused ones.
codeunit 55303 "HR C Sequence Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure C1_NoSequenceCall()
    begin
    end;

    [Test]
    procedure C2_OtherName()
    begin
        NumberSequence.Insert('HROTHER');
        if NumberSequence.Next('HROTHER') <> 0 then
            Error('other name');
    end;

    [Test]
    procedure C3_ComputedOtherName()
    var
        Name: Text;
    begin
        Name := 'HR' + 'COMPUTED';
        NumberSequence.Insert(Name);
        if NumberSequence.Next(Name) <> 0 then
            Error('computed other name');
    end;

    [Test]
    procedure C4_SameName()
    begin
        if NumberSequence.Exists('HRSEQ') then;
    end;

    [Test]
    procedure C5_AfterRefusedNoCall()
    begin
    end;
}

// Isolated storage tests after the isolated storage carry.
codeunit 55304 "HR D Storage Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure D1_NoStorageCall()
    begin
    end;

    [Test]
    procedure D2_OtherKey()
    var
        V: Text;
    begin
        if IsolatedStorage.Get('HROTHERK', DataScope::Module, V) then;
    end;

    [Test]
    procedure D3_SameKey()
    var
        V: Text;
    begin
        if IsolatedStorage.Get('HRK', DataScope::Module, V) then;
    end;

    [Test]
    procedure D4_AfterRefusedNoCall()
    begin
    end;
}

// A codeunit that calls nothing of either store.
codeunit 55305 "HR E No Calls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure E1_NoCall()
    begin
    end;
}
