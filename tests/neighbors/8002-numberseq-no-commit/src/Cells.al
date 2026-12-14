// The cells of corpus PR 1749 (tests/al-language-isolation-probe/src/SqNextNoCommit.al, SQF N1-N3, C1, T1, R1, K4, K5, D1, D2)
// and their neighbours. Every sequence and key exists before the tests (install), and OnRun only reads it, as
// in the probe ('found'). Test a changes it and passes; the next test reads it and asserts the probe's reading under runner
// 61300 (TestIsolation = Function) on BC 28.4 and 29: a Next or Range is kept, a key change is undone. A neighbour only reads.
codeunit 55100 "NS8 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        // Each sequence has taken one number, so Current is the last number taken (as the 'found' fixture of the probe).
        foreach Name in 'NSN1|NSN2|NSN3|NSC1|NST1|NSR1|NSX2|NSX7|NSC2|NSC3|NSXD|NSXE|NSXF'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1, false);
            if NumberSequence.Next(Name, false) = 0 then;
        end;
        // As No. Series' CreateNewSequence: no CompanySpecific argument (company-specific), StartingNo - IncrementBy; one
        // Next so that Current is the last number taken.
        foreach Name in 'B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F|NSD1|NSD2|NSX8'.Split('|') do begin
            NumberSequence.Insert(Name, 99, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
        // At the top of the BigInteger range: its one Next is taken here, so the next Next overflows.
        NumberSequence.Insert('NSXI', 9223372036854775807L, 1, false);
        if NumberSequence.Next('NSXI', false) = 0 then;
        NumberSequence.Insert('NSX1', 100, 1, true);
        if NumberSequence.Next('NSX1', true) = 0 then;
        IsolatedStorage.Set('NSK4', 'v0', DataScope::Module);
        IsolatedStorage.Set('NSK5', 'v0', DataScope::Company);
        IsolatedStorage.Set('NSX3', 'v0', DataScope::User);
        IsolatedStorage.Set('NSX4', 'v0', DataScope::Module);
        IsolatedStorage.Set('NSX5', 'v0', DataScope::Company);
        IsolatedStorage.Set('NSXG', 'v0', DataScope::Module);
        IsolatedStorage.Set('NSXH', 'v0', DataScope::Company);
    end;
}

codeunit 55101 "NS8 Calls"
{
    procedure TryNextOk(Name: Text): Boolean
    var
        Value: BigInteger;
    begin
        exit(TryNext(Name, Value));
    end;

    [TryFunction]
    local procedure TryNext(Name: Text; var Value: BigInteger)
    begin
        Value := NumberSequence.Next(Name, false);
    end;

    // As No. Series' Sequence implementation: the overload without CompanySpecific (company-specific,
    // session-system/TestNumberSequence.al:15-30 of the pinned corpus).
    procedure TryNextDefaultOk(Name: Text): Boolean
    var
        Value: BigInteger;
    begin
        exit(TryNextDefault(Name, Value));
    end;

    [TryFunction]
    local procedure TryNextDefault(Name: Text; var Value: BigInteger)
    begin
        Value := NumberSequence.Next(Name);
    end;

    procedure Expect(Actual: BigInteger; Expected: BigInteger; What: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    procedure ExpectText(Actual: Text; Expected: Text; What: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

// SQF N1: one Next, no Commit(); kept (cur=S+1, Next S+2).
codeunit 55102 "NS8 N1 One Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSN1', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSN1', false);
        if NumberSequence.Next('NSN1', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NSN1', false) - Base, 1, 'current');
        Calls.Expect(NumberSequence.Next('NSN1', false) - Base, 2, 'next');
    end;
}

// SQF N2: two Nexts, no Commit(); kept.
codeunit 55103 "NS8 N2 Two Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSN2', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSN2', false);
        if NumberSequence.Next('NSN2', false) = 0 then;
        if NumberSequence.Next('NSN2', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NSN2', false) - Base, 2, 'current');
        Calls.Expect(NumberSequence.Next('NSN2', false) - Base, 3, 'next');
    end;
}

// SQF N3: three Nexts, no Commit(); kept.
codeunit 55104 "NS8 N3 Three Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSN3', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSN3', false);
        if NumberSequence.Next('NSN3', false) = 0 then;
        if NumberSequence.Next('NSN3', false) = 0 then;
        if NumberSequence.Next('NSN3', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NSN3', false) - Base, 3, 'current');
        Calls.Expect(NumberSequence.Next('NSN3', false) - Base, 4, 'next');
    end;
}

// SQF C1: a takes Next, b takes Next again, c reads; no Commit(); kept (c: cur=S+2, Next S+3).
codeunit 55105 "NS8 C1 Chained Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSC1', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSC1', false);
        if NumberSequence.Next('NSC1', false) = 0 then;
    end;

    [Test]
    procedure B_ChangesAgain()
    begin
        Calls.Expect(NumberSequence.Current('NSC1', false) - Base, 1, 'b current');
        if NumberSequence.Next('NSC1', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NSC1', false) - Base, 2, 'current');
        Calls.Expect(NumberSequence.Next('NSC1', false) - Base, 3, 'next');
    end;
}

// SQF T1: two Nexts through a TryFunction (the No. Series Sequence implementation), no Commit(); kept.
codeunit 55106 "NS8 T1 Try Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NST1', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NST1', false);
        if not Calls.TryNextOk('NST1') then
            Error('try');
        if not Calls.TryNextOk('NST1') then
            Error('try');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NST1', false) - Base, 2, 'current');
        Calls.Expect(NumberSequence.Next('NST1', false) - Base, 3, 'next');
    end;
}

// SQF R1: Range(5) after a Commit(); kept (cur=S+5, Next S+6).
codeunit 55107 "NS8 R1 Range"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSR1', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSR1', false);
        Commit();
        if NumberSequence.Range('NSR1', 5, false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NSR1', false) - Base, 5, 'current');
        Calls.Expect(NumberSequence.Next('NSR1', false) - Base, 6, 'next');
    end;
}

// The No. Series Sequence shape of issue 8002: three Nexts through a TryFunction on a sequence named as CreateNewSequence names it, no Commit(); the overloads without CompanySpecific (a company-specific sequence; SQF measures every company only).
codeunit 55108 "NS8 L1 NoSeries Shape"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F', true) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F', true);
        if not Calls.TryNextDefaultOk('B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F') then
            Error('try');
        if not Calls.TryNextDefaultOk('B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F') then
            Error('try');
        if not Calls.TryNextDefaultOk('B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F') then
            Error('try');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F', true) - Base, 3, 'current');
        Calls.Expect(NumberSequence.Next('B7E2C4A1-3D5F-4E6A-9C8B-1A2B3C4D5E6F', true) - Base, 4, 'next');
    end;
}

// SQF D1: two Nexts through a TryFunction with the overloads without CompanySpecific (company-specific), no Commit(); kept.
codeunit 55109 "NS8 D1 Default Two Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSD1', true) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSD1', true);
        if not Calls.TryNextDefaultOk('NSD1') then
            Error('try');
        if not Calls.TryNextDefaultOk('NSD1') then
            Error('try');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NSD1', true) - Base, 2, 'current');
        Calls.Expect(NumberSequence.Next('NSD1', true) - Base, 3, 'next');
    end;
}

// SQF D2: one Next through a TryFunction with the overloads without CompanySpecific, no Commit(); kept.
codeunit 55110 "NS8 D2 Default One Next"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSD2', true) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSD2', true);
        if not Calls.TryNextDefaultOk('NSD2') then
            Error('try');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.Expect(NumberSequence.Current('NSD2', true) - Base, 1, 'current');
        Calls.Expect(NumberSequence.Next('NSD2', true) - Base, 2, 'next');
    end;
}

// Neighbour: C1 whose second test takes two Nexts (no cell).
codeunit 55111 "NS8 X9 Chain Second Takes Two"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSC2', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSC2', false);
        if NumberSequence.Next('NSC2', false) = 0 then;
    end;

    [Test]
    procedure B_TakesTwo()
    begin
        if NumberSequence.Next('NSC2', false) = 0 then;
        if NumberSequence.Next('NSC2', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSC2', false) = 0 then;
        if NumberSequence.Next('NSC2', false) = 0 then;
    end;
}

// Neighbour: C1 whose third test takes one more Next, and a fourth test reads (no cell).
codeunit 55112 "NS8 XA Chain Third Changes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSC3', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSC3', false);
        if NumberSequence.Next('NSC3', false) = 0 then;
    end;

    [Test]
    procedure B_ChangesAgain()
    begin
        if NumberSequence.Next('NSC3', false) = 0 then;
    end;

    [Test]
    procedure C_ChangesAgain()
    begin
        if NumberSequence.Next('NSC3', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSC3', false) = 0 then;
        if NumberSequence.Next('NSC3', false) = 0 then;
    end;
}

// Neighbour: R1 on a company-specific sequence (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 55113 "NS8 XB Range CompanySpecific"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSX8', true) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSX8', true);
        Commit();
        if NumberSequence.Range('NSX8', 5, true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSX8', true) = 0 then;
        if NumberSequence.Next('NSX8', true) = 0 then;
    end;
}

// Neighbour: N3 with a fourth Next (no cell).
codeunit 55114 "NS8 XD Four Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSXD', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSXD', false);
        if NumberSequence.Next('NSXD', false) = 0 then;
        if NumberSequence.Next('NSXD', false) = 0 then;
        if NumberSequence.Next('NSXD', false) = 0 then;
        if NumberSequence.Next('NSXD', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSXD', false) = 0 then;
        if NumberSequence.Next('NSXD', false) = 0 then;
    end;
}

// Neighbour: N1 whose test a fails after its Next (no cell; the cells of corpus PR 1749 pass).
codeunit 55115 "NS8 XE Next Then Error"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSXE', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSXE', false);
        if NumberSequence.Next('NSXE', false) = 0 then;
        Error('XE fails');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSXE', false) = 0 then;
        if NumberSequence.Next('NSXE', false) = 0 then;
    end;
}

// Neighbour: R1 without the Commit() before the Range (corpus PR 2242: kept on BC 28 and 29, refused on 27).
codeunit 55116 "NS8 XF Range No Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSXF', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSXF', false);
        if NumberSequence.Range('NSXF', 5, false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSXF', false) = 0 then;
        if NumberSequence.Next('NSXF', false) = 0 then;
    end;
}

// Neighbour: N1 whose Next overflows the BigInteger range, which raises and removes the sequence; a TryFunction catches it, so test a passes (no cell).
codeunit 55117 "NS8 XI Next Overflows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSXI', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSXI', false);
        if Calls.TryNextOk('NSXI') then
            Error('the Next did not overflow');
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Exists('NSXI', false) then;
    end;
}

// N2 on a company-specific sequence with CompanySpecific true, no TryFunction: the calls of D1.
codeunit 55118 "NS8 X1 CS Two Nexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSX1', true) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSX1', true);
        if NumberSequence.Next('NSX1', true) = 0 then;
        if NumberSequence.Next('NSX1', true) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSX1', true) = 0 then;
        if NumberSequence.Next('NSX1', true) = 0 then;
    end;
}

// Neighbour: N2 with a Commit() after the Nexts (corpus PR 1884 SeqCompanyBoundaryFunction.al CM cells, route F).
codeunit 55119 "NS8 X2 Nexts Then Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSX2', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSX2', false);
        if NumberSequence.Next('NSX2', false) = 0 then;
        if NumberSequence.Next('NSX2', false) = 0 then;
        Commit();
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSX2', false) = 0 then;
        if NumberSequence.Next('NSX2', false) = 0 then;
    end;
}

// Neighbour: a Next, then a Restart (no cell).
codeunit 55120 "NS8 X7 Next Then Restart"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSX7', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        Base := NumberSequence.Current('NSX7', false);
        if NumberSequence.Next('NSX7', false) = 0 then;
        NumberSequence.Restart('NSX7', 100, false);
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Current('NSX7', false) = 0 then;
        if NumberSequence.Next('NSX7', false) = 0 then;
    end;
}

// Neighbour: a sequence the test itself inserts (main: a new Insert is rolled back).
codeunit 55121 "NS8 X6 Made In Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if NumberSequence.Exists('NSX6', false) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";
        Base: BigInteger;

    [Test]
    procedure A_Changes()
    begin
        NumberSequence.Insert('NSX6', 100, 1, false);
        if NumberSequence.Next('NSX6', false) = 0 then;
    end;

    [Test]
    procedure B_Reads()
    begin
        if NumberSequence.Exists('NSX6', false) then
            Error('NSX6 exists');
    end;
}

// SQF K4: SetEncrypted of a Module key set with Set; undone (v0).
codeunit 55122 "NS8 K4 SetEncrypted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('NSK4', DataScope::Module) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.SetEncrypted('NSK4', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NSK4', DataScope::Module, Value) then
            Value := 'missing';
        Calls.ExpectText(Value, 'v0', 'key');
    end;
}

// SQF K5: Set of a Company key; undone (v0).
codeunit 55123 "NS8 K5 Company Set"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('NSK5', DataScope::Company) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NSK5', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NSK5', DataScope::Company, Value) then
            Value := 'missing';
        Calls.ExpectText(Value, 'v0', 'key');
    end;
}

// Neighbour: K4 without the Commit() before the change (no cell).
codeunit 55124 "NS8 XG K4 No Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('NSXG', DataScope::Module) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";

    [Test]
    procedure A_Changes()
    begin
        IsolatedStorage.SetEncrypted('NSXG', 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NSXG', DataScope::Module, Value) then
            Value := 'missing';
        // A neighbour without a cell: it only reads; no value is asserted.
    end;
}

// Neighbour: K5 without the Commit() before the change (no cell).
codeunit 55125 "NS8 XH K5 No Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('NSXH', DataScope::Company) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";

    [Test]
    procedure A_Changes()
    begin
        IsolatedStorage.Set('NSXH', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NSXH', DataScope::Company, Value) then
            Value := 'missing';
        // A neighbour without a cell: it only reads; no value is asserted.
    end;
}

// Neighbour: K5 with DataScope User (no cell).
codeunit 55126 "NS8 X3 User Set"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('NSX3', DataScope::User) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.Set('NSX3', 'v1', DataScope::User);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NSX3', DataScope::User, Value) then
            Value := 'missing';
        // A neighbour without a cell: it only reads; no value is asserted.
    end;
}

// Neighbour: SetEncrypted then Delete of a Module key (no cell).
codeunit 55127 "NS8 X4 Encrypted Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('NSX4', DataScope::Module) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.SetEncrypted('NSX4', 'v1', DataScope::Module);
        IsolatedStorage.Delete('NSX4', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NSX4', DataScope::Module, Value) then
            Value := 'missing';
        // A neighbour without a cell: it only reads; no value is asserted.
    end;
}

// Neighbour: SetEncrypted of a Company key (no cell).
codeunit 55128 "NS8 X5 Company SetEncrypted"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('NSX5', DataScope::Company) then;
    end;

    var
        Calls: Codeunit "NS8 Calls";

    [Test]
    procedure A_Changes()
    begin
        Commit();
        IsolatedStorage.SetEncrypted('NSX5', 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get('NSX5', DataScope::Company, Value) then
            Value := 'missing';
        // A neighbour without a cell: it only reads; no value is asserted.
    end;
}
