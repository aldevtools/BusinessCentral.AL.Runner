// Neighbours of runner_rollback.rs `next_kept` (assumption runner-function-next-kept, corpus PR 1884 SeqCompanyChain.al):
// a test that takes only NumberSequence.Next calls on a sequence that was there before the codeunit, with no Commit(), keeps
// them, in any test of the codeunit. Every sequence is made by the install codeunit; Base is Current before the first Next.
// The repros of al-runner issue 8002 (2026-12-03): a Next followed by a Commit() (CN), the first Next in a later test (LF).
// Commits.al: every commit kind after the Nexts of a test (corpus PR 1884 SeqCompanyBoundaryFunction.al, review round 1).
// FirstTest.al: commit kinds before the Nexts (position P of corpus PR 1884, and main's count; review round 2).
codeunit 55200 "NQ Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        // As No. Series' CreateNewSequence: the overload without CompanySpecific (company-specific).
        foreach Name in 'NQCC|NQTC|NQRX|NQLF|NQCN|NQCL|NQNR|NQFT|NQOR|NQOC|NQMN|NQRB|NQKM|NQKG|NQKE|NQKU|NQKS|NQKR|NQKO|NQKB|NQKF|NQPG|NQPI|NQPU|NQPR|NQPL|NQPS|NQPA'.Split('|') do begin
            NumberSequence.Insert(Name, 99, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
        NumberSequence.Insert('NQEC', 100, 1, false);
        if NumberSequence.Next('NQEC', false) = 0 then;
        NumberSequence.Insert('NQPE', 100, 1, false);
        if NumberSequence.Next('NQPE', false) = 0 then;
        // At the top of the BigInteger range: the next Next overflows and removes the sequence.
        NumberSequence.Insert('NQOV', 9223372036854775807L, 1);
        if NumberSequence.Next('NQOV') = 0 then;
        IsolatedStorage.Set('NQSK', 'v0', DataScope::Module);
    end;
}

codeunit 55201 "NQ Calls"
{
    var
        Bases: Dictionary of [Text, BigInteger];

    procedure Note(Name: Text)
    begin
        Bases.Set(Name, NumberSequence.Current(Name));
    end;

    procedure NoteEvery(Name: Text)
    begin
        Bases.Set(Name, NumberSequence.Current(Name, false));
    end;

    procedure ExpectEvery(Name: Text; Expected: BigInteger)
    var
        Actual: BigInteger;
    begin
        Actual := NumberSequence.Current(Name, false) - Bases.Get(Name);
        if Actual <> Expected then
            Error('%1 current: expected Base+%2, got Base+%3', Name, Expected, Actual);
    end;

    procedure Expect(Name: Text; Expected: BigInteger)
    var
        Actual: BigInteger;
    begin
        Actual := NumberSequence.Current(Name) - Bases.Get(Name);
        if Actual <> Expected then
            Error('%1 current: expected Base+%2, got Base+%3', Name, Expected, Actual);
    end;

    procedure TryNextOk(Name: Text): Boolean
    var
        Value: BigInteger;
    begin
        exit(TryNext(Name, Value));
    end;

    [TryFunction]
    local procedure TryNext(Name: Text; var Value: BigInteger)
    begin
        Value := NumberSequence.Next(Name);
    end;
}

// A to D each take a Next on a company sequence (1884 D cells); each later test reads Current = the last Next.
codeunit 55202 "NQ CC Company Chain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQCC');
        if NumberSequence.Next('NQCC') = 0 then;
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('NQCC', 1);
        if NumberSequence.Next('NQCC') = 0 then;
    end;

    [Test]
    procedure C_ReadsNext()
    begin
        Calls.Expect('NQCC', 2);
        if NumberSequence.Next('NQCC') = 0 then;
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('NQCC', 3);
    end;
}

// As NQ CC on a sequence of every company (1884 F cells).
codeunit 55203 "NQ EC Every Company Chain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.NoteEvery('NQEC');
        if NumberSequence.Next('NQEC', false) = 0 then;
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.ExpectEvery('NQEC', 1);
        if NumberSequence.Next('NQEC', false) = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.ExpectEvery('NQEC', 2);
    end;
}

// As NQ CC, each Next through a TryFunction (1884 T cells).
codeunit 55204 "NQ TC Try Chain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQTC');
        if not Calls.TryNextOk('NQTC') then Error('next failed');
    end;

    [Test]
    procedure B_ReadsNext()
    begin
        Calls.Expect('NQTC', 1);
        if not Calls.TryNextOk('NQTC') then Error('next failed');
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQTC', 2);
    end;
}

// A and B take a Next; C reads Exists and Next (1884 REX, RNX); D reads Current after C's Next.
codeunit 55205 "NQ RX Reader Exists"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQRX');
        if NumberSequence.Next('NQRX') = 0 then;
    end;

    [Test]
    procedure B_Next()
    begin
        if NumberSequence.Next('NQRX') = 0 then;
    end;

    [Test]
    procedure C_ExistsNext()
    begin
        if not NumberSequence.Exists('NQRX') then Error('gone');
        if NumberSequence.Next('NQRX') = 0 then;
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('NQRX', 3);
    end;
}

// Issue 8002 repro: the first Next is in test C; A and B do not touch the sequence (no cell of 1884 has this order).
codeunit 55206 "NQ LF Later First Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Nothing()
    begin
        Calls.Note('NQLF');
    end;

    [Test]
    procedure B_Nothing()
    begin
        if 1 = 0 then;
    end;

    [Test]
    procedure C_Next()
    begin
        if NumberSequence.Next('NQLF') = 0 then;
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('NQLF', 1);
    end;
}

// Issue 8002 repro: A takes a Next and then commits; no cell measures it: refused at B (main's result).
codeunit 55207 "NQ CN Next Then Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_NextCommit()
    begin
        Calls.Note('NQCN');
        if NumberSequence.Next('NQCN') = 0 then;
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQCN', 1);
    end;
}

// B commits and then takes a Next (the E cells of corpus PR 1624 are the first test only) (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 55208 "NQ CL Commit Then Next Later"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Nothing()
    begin
        Calls.Note('NQCL');
    end;

    [Test]
    procedure B_CommitNext()
    begin
        Commit();
        if NumberSequence.Next('NQCL') = 0 then;
    end;

    [Test]
    procedure C_Reads()
    begin
        Calls.Expect('NQCL', 1);
    end;
}

// A takes a Next and a Range of 5 (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 55209 "NQ NR Next And Range"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_NextRange()
    begin
        Calls.Note('NQNR');
        if NumberSequence.Next('NQNR') = 0 then;
        NumberSequence.Range('NQNR', 5);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQNR', 6);
    end;
}

// A takes a Next and fails: refused at B.
codeunit 55210 "NQ FT Failed Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_NextFails()
    begin
        Calls.Note('NQFT');
        if NumberSequence.Next('NQFT') = 0 then;
        Error('A fails');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQFT', 1);
    end;
}

// OnRun takes a Next (not 'found'); A takes one more: refused at B.
codeunit 55211 "NQ OR OnRun Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Next('NQOR') = 0 then;
    end;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQOR');
        if NumberSequence.Next('NQOR') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQOR', 1);
    end;
}

// OnRun commits; A takes a Next: refused at B.
codeunit 55212 "NQ OC OnRun Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NQOC') then;
        Commit();
    end;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQOC');
        if NumberSequence.Next('NQOC') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQOC', 1);
    end;
}

// A takes five Nexts (any number in one test): kept, B reads Base+5.
codeunit 55213 "NQ MN Many Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_FiveNexts()
    var
        i: Integer;
    begin
        Calls.Note('NQMN');
        for i := 1 to 5 do
            if NumberSequence.Next('NQMN') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQMN', 5);
    end;
}

// A's Next past the BigInteger range removes the sequence; a TryFunction catches it: gone, refused at B.
codeunit 55214 "NQ OV Overflow"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Overflows()
    begin
        if Calls.TryNextOk('NQOV') then Error('no overflow');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Exists('NQOV') then Error('still there');
    end;
}

// A takes a Next, B only reads Current, C takes a Next, D reads: kept through a test that only reads.
codeunit 55215 "NQ RB Read Between"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Next()
    begin
        Calls.Note('NQRB');
        if NumberSequence.Next('NQRB') = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect('NQRB', 1);
    end;

    [Test]
    procedure C_Next()
    begin
        if NumberSequence.Next('NQRB') = 0 then;
    end;

    [Test]
    procedure D_Reads()
    begin
        Calls.Expect('NQRB', 2);
    end;
}

// B sets an isolated storage key with no Commit() (no Next, no sequence): main's result at C.
codeunit 55216 "NQ SK Storage Key Later"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "NQ Calls";

    [Test]
    procedure A_Nothing()
    begin
        if 1 = 0 then;
    end;

    [Test]
    procedure B_Sets()
    begin
        IsolatedStorage.Set('NQSK', 'v1', DataScope::Module);
    end;

    [Test]
    procedure C_Reads()
    begin
        if not IsolatedStorage.Contains('NQSK', DataScope::Module) then Error('gone');
    end;
}
