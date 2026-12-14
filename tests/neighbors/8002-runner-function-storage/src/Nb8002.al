// Install: sequences and keys that exist before every test codeunit (committed), as in the E and K cells of corpus PR
// 1624 (tests/al-language-isolation-probe/src/SqNextFunction.al), where OnRun found them.
codeunit 50800 "Nb8002 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Names: List of [Text];
        Name: Text;
    begin
        // Every company (CompanySpecific = false), as E1, E3, E4, E5, F1, F4 and O1.
        Names.AddRange('NBE1', 'NBE3', 'NBF1', 'NBE4', 'NBF4', 'NBE5', 'NBO1', 'NBT1', 'NBT4', 'NBY1', 'NBY2', 'NBY3', 'NBZ1');
        foreach Name in Names do begin
            NumberSequence.Insert(Name, 100, 1, false);
            if NumberSequence.Next(Name, false) = 0 then;
        end;
        // The company (CompanySpecific = true), as E2 and O2.
        Clear(Names);
        Names.AddRange('NBE2', 'NBX1', 'NBX2', 'NBX3', 'NBX4', 'NBX5', 'NBX6', 'NBX7', 'NBX8', 'NBX9', 'NBY4', 'NBY5', 'NBY6');
        foreach Name in Names do begin
            NumberSequence.Insert(Name, 100, 1, true);
            if NumberSequence.Next(Name, true) = 0 then;
        end;
        IsolatedStorage.Set('NBK1', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBK2', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBK3', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBX10', 'v0', DataScope::Company);
        IsolatedStorage.Set('NBX11', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBT5', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBY7', 'v0', DataScope::Module);
        IsolatedStorage.SetEncrypted('NBY8', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBY9', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBYA', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBZ2', 'v0', DataScope::Module);
        IsolatedStorage.Set('NBZ3', 'v0', DataScope::Module);
    end;
}


// E1 (SqNextFunction.al:127): a Commit(), then one Next on a sequence of every company (CompanySpecific = false, :175-177);
// the next test sees it kept.
codeunit 50801 "Nb8002 E1 Next Kept"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBE1', false) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBE1', false);
        Commit();
        if NumberSequence.Next('NBE1', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBE1', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBE1', false), Base);
    end;
}


// E2 (:193): the same for a sequence of the company (CompanySpecific = true, :241-243).
codeunit 50802 "Nb8002 E2 CompanyWide Kept"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBE2', true);
        Commit();
        if NumberSequence.Next('NBE2', true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBE2', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBE2', true), Base);
    end;
}


// E3 (:259): a Commit() after the Next too.
codeunit 50803 "Nb8002 E3 Next Commit Kept"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBE3', false);
        Commit();
        if NumberSequence.Next('NBE3', false) = 0 then;
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBE3', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBE3', false), Base);
    end;
}


// F1 (:655): test a fails after its Next; kept.
codeunit 50804 "Nb8002 F1 Next Fails Kept"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBF1', false);
        Commit();
        if NumberSequence.Next('NBF1', false) = 0 then;
        Error('A fails on purpose');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBF1', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBF1', false), Base);
    end;
}


// E4 (:326): a Restart is put back.
codeunit 50805 "Nb8002 E4 Restart Back"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBE4', false);
        Commit();
        NumberSequence.Restart('NBE4', Base + 1000, false);
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBE4', false) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBE4', false), Base);
    end;
}


// F4 (:722): test a fails after its Restart; put back.
codeunit 50806 "Nb8002 F4 Restart Fails Back"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBF4', false);
        Commit();
        NumberSequence.Restart('NBF4', Base + 1000, false);
        Error('A fails on purpose');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBF4', false) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBF4', false), Base);
    end;
}


// E5 (:392): a Delete is put back.
codeunit 50807 "Nb8002 E5 Delete Back"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBE5', false);
        Commit();
        NumberSequence.Delete('NBE5', false);
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBE5', false) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBE5', false), Base);
    end;
}


// O1 (:525): OnRun deletes and inserts the sequence again without a Commit(); a test without a Commit() takes Next; put back.
codeunit 50808 "Nb8002 O1 OnRun Fresh Back"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBO1', false) then
            NumberSequence.Delete('NBO1', false);
        NumberSequence.Insert('NBO1', 1, 1, false);
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBO1', false);
        if NumberSequence.Next('NBO1', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBO1', false) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBO1', false), Base);
    end;
}


// Neighbor: test b reads the kept value (served) and takes one more Next after a Commit(); test c reads it (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 50809 "Nb8002 Chain Second Next"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX1', true);
        Commit();
        if NumberSequence.Next('NBX1', true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBX1', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBX1', true), Base);
        Commit();
        if NumberSequence.Next('NBX1', true) = 0 then;
    end;

    [Test]
    procedure C_ReadsAfterSecondNext()
    begin
        if NumberSequence.Current('NBX1', true) <> Base + 2 then
            Error('current %1, base %2', NumberSequence.Current('NBX1', true), Base);
    end;
}


// Neighbor: no Commit() in the test before its Next (the E cells commit first). On BC 28 and 29 it is the calls of corpus
// PR 1749's D2 (one Next on a sequence of the company, no Commit()): served by runner-function-no-commit.
codeunit 50810 "Nb8002 Next Without Commit"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX2', true);
        if NumberSequence.Next('NBX2', true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBX2', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBX2', true), Base);
    end;
}


// Neighbor: two Nexts (the cells take one): refused.
codeunit 50811 "Nb8002 Two Nexts"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX3', true);
        Commit();
        if NumberSequence.Next('NBX3', true) = 0 then;
        if NumberSequence.Next('NBX3', true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBX3', true) <> Base + 2 then
            Error('current %1, base %2', NumberSequence.Current('NBX3', true), Base);
    end;
}


// Neighbor: a failed Delete (E5 passes): refused.
codeunit 50812 "Nb8002 Delete Fails"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX4', true);
        Commit();
        NumberSequence.Delete('NBX4', true);
        Error('A fails on purpose');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBX4', true) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBX4', true), Base);
    end;
}


// Neighbor: E4 with a sequence of the company (E4 and F4 measure every company only): main's refusal.
codeunit 50813 "Nb8002 Restart Company"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBX9', true) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX9', true);
        Commit();
        NumberSequence.Restart('NBX9', Base + 1000, true);
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBX9', true) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBX9', true), Base);
    end;
}


// Neighbor: OnRun took a Next too (in the cells OnRun only read it): refused.
codeunit 50814 "Nb8002 OnRun Next"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Next('NBX5', true) = 0 then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX5', true);
        Commit();
        if NumberSequence.Next('NBX5', true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBX5', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBX5', true), Base);
    end;
}


// Neighbor: Range instead of Next (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 50815 "Nb8002 Range"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX6', true);
        Commit();
        if NumberSequence.Range('NBX6', 1, true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBX6', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBX6', true), Base);
    end;
}


// Neighbor: test a changes two sequences in two ways; test b reads a third: runs on main and head (issue 8002's first fix).
codeunit 50816 "Nb8002 Unrelated Reader"
{
    Subtype = Test;

    trigger OnRun()
    begin

    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBX7', true);
        Commit();
        if NumberSequence.Next('NBX7', true) = 0 then;
        Commit();
        NumberSequence.Restart('NBX8', 5, true);
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBE1', false) = 0 then
            Error('install sequence missing');
    end;
}


// Neighbor: O1 with a Commit() in the test (O1 has none): refused.
codeunit 50817 "Nb8002 O1 With Commit"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBO1', false) then
            NumberSequence.Delete('NBO1', false);
        NumberSequence.Insert('NBO1', 1, 1, false);
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBO1', false);
        Commit();
        if NumberSequence.Next('NBO1', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBO1', false) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBO1', false), Base);
    end;
}


// K1 (:789): a Set is put back.
codeunit 50820 "Nb8002 K1 Set Back"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBK1', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBK1', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// K2 (:847): a Delete is put back.
codeunit 50821 "Nb8002 K2 Delete Back"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        if IsolatedStorage.Delete('NBK2', DataScope::Module) then;
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBK2', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// K3 (:905): test a fails after its Set; put back.
codeunit 50822 "Nb8002 K3 Set Fails Back"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBK3', 'v1', DataScope::Module);
        Error('A fails on purpose');
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBK3', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor: DataScope Company (the K cells use Module). On BC 28 and 29 it is corpus PR 1749's K5: put back, served by
// runner-function-no-commit.
codeunit 50823 "Nb8002 Key Company Scope"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBX10', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBX10', DataScope::Company, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor: no Commit() before the Set: refused.
codeunit 50824 "Nb8002 Key Set Without Commit"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        IsolatedStorage.Set('NBX11', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBX11', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor: E5 with a sequence of the company (E5 measures every company only): main's refusal.
codeunit 50825 "Nb8002 Delete Company"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBY4', true) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBY4', true);
        Commit();
        NumberSequence.Delete('NBY4', true);
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBY4', true) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBY4', true), Base);
    end;
}


// Neighbor: F1 with a sequence of the company (F1 measures every company only): main's refusal.
codeunit 50826 "Nb8002 Next Fails Company"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBY5', true) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBY5', true);
        Commit();
        if NumberSequence.Next('NBY5', true) = 0 then;
        Error('A fails on purpose');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBY5', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBY5', true), Base);
    end;
}


// Neighbor: E3 with a sequence of the company (E3 measures every company only) (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 50827 "Nb8002 Next Commit Company"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBY6', true) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBY6', true);
        Commit();
        if NumberSequence.Next('NBY6', true) = 0 then;
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBY6', true) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBY6', true), Base);
    end;
}


// Neighbor: F1 with a Commit() after the Next (F1 has none, E3 passes): main's refusal.
codeunit 50828 "Nb8002 Next Fails Commit"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBY3', false) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBY3', false);
        Commit();
        if NumberSequence.Next('NBY3', false) = 0 then;
        Commit();
        Error('A fails on purpose');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBY3', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBY3', false), Base);
    end;
}


// Neighbor: E1 with two Commit() statements before the Next (the cells run one, in Initialize) (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 50829 "Nb8002 Two Commits Before"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBY2', false) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBY2', false);
        Commit();
        Commit();
        if NumberSequence.Next('NBY2', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NBY2', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBY2', false), Base);
    end;
}


// Neighbor W1 (asked on corpus PR 1624): E4 puts the Restart back, then test b takes a Next after a Commit() (it reads
// the state E4 measured, through the entry), then test c reads
// (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 50830 "Nb8002 Restart Then Next"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBY1', false) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBY1', false);
        Commit();
        NumberSequence.Restart('NBY1', Base + 1000, false);
    end;

    [Test]
    procedure B_Next()
    begin
        Commit();
        if NumberSequence.Next('NBY1', false) = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('NBY1', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBY1', false), Base);
    end;
}


// Neighbor: E1, test b does not touch the sequence, test c reads (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 50831 "Nb8002 E1 Third Test Reads"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBT1', false) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBT1', false);
        Commit();
        if NumberSequence.Next('NBT1', false) = 0 then;
    end;

    [Test]
    procedure B_Other()
    begin
        if 1 = 0 then
            Error('never');
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('NBT1', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBT1', false), Base);
    end;
}


// Neighbor: E4, test b does not touch the sequence, test c reads: main's refusal.
codeunit 50832 "Nb8002 E4 Third Test Reads"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBT4', false) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NBT4', false);
        Commit();
        NumberSequence.Restart('NBT4', Base + 1000, false);
    end;

    [Test]
    procedure B_Other()
    begin
        if 1 = 0 then
            Error('never');
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('NBT4', false) <> Base + 0 then
            Error('current %1, base %2', NumberSequence.Current('NBT4', false), Base);
    end;
}


// Neighbor: K1, test b does not touch the key, test c reads: main's refusal.
codeunit 50833 "Nb8002 K1 Third Test Reads"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBT5', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Other()
    var
        Value: Text;
    begin
        if 1 = 0 then
            Error('never');
    end;

    [Test]
    procedure C_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBT5', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor: K1, then test b deletes the key after a Commit() (served: test b's calls), then test c reads: main's refusal.
codeunit 50834 "Nb8002 Set Then Delete"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBY7', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Deletes()
    var
        Value: Text;
    begin
        Commit();
        if not IsolatedStorage.Delete('NBY7', DataScope::Module) then
            Error('missing');
    end;

    [Test]
    procedure C_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBY7', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor: K1 over a key set with SetEncrypted (the K cells' v0 is a plain Set): main's refusal.
codeunit 50835 "Nb8002 Encrypted Key Set"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBY8', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBY8', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor: test a sets the key to the value it has (nothing changes), test b sets another value after a Commit(), test c reads: main's refusal (an earlier test wrote it).
codeunit 50836 "Nb8002 Set Same Then Set"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBY9', 'v0', DataScope::Module);
    end;

    [Test]
    procedure B_Sets()
    var
        Value: Text;
    begin
        Commit();
        IsolatedStorage.Set('NBY9', 'v1', DataScope::Module);
    end;

    [Test]
    procedure C_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBY9', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor: K1 with a SecretText value (K1 sets a Text): main's refusal.
codeunit 50837 "Nb8002 Key Set Secret"
{
    Subtype = Test;

    [Test]
    procedure A_Changes()
    var
        Secret: SecretText;
    begin
        Secret := 'v1';
        Commit();
        IsolatedStorage.Set('NBYA', Secret, DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBYA', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}


// Neighbor (asked on corpus PR 1624): E1, but a test that only reads the sequence runs before test a. In every cell test a
// is the codeunit's first test (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 50838 "Nb8002 Read Before E1"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NBZ1', false) then;
    end;

    var
        Base: BigInteger;

    [Test]
    procedure A_ReadsOnly()
    begin
        Base := NumberSequence.Current('NBZ1', false);
    end;

    [Test]
    procedure B_Changes()
    begin
        Commit();
        if NumberSequence.Next('NBZ1', false) = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        if NumberSequence.Current('NBZ1', false) <> Base + 1 then
            Error('current %1, base %2', NumberSequence.Current('NBZ1', false), Base);
    end;
}


// Neighbor (asked on corpus PR 1624): K1, but a test that sets another key runs before test a: main's result.
codeunit 50839 "Nb8002 Other Key Before K1"
{
    Subtype = Test;

    [Test]
    procedure A_SetsOtherKey()
    begin
        IsolatedStorage.Set('NBZ3', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NBZ2', 'v1', DataScope::Module);
    end;

    [Test]
    procedure C_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NBZ2', DataScope::Module, Value) then
            Value := 'missing';
        if Value <> 'v0' then
            Error('value %1', Value);
    end;
}
