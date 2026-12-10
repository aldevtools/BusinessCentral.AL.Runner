// Review round 3 of the L1 shape (al-runner issue 8002): three Next on a company sequence in test a, under al-runner's
// own runner with TestIsolation = Function. Corpus PR 1841 (SqNextThree.al T1, T4, T5, T6) measures test a and OnRun with
// only NumberSequence calls, List calls, Error, ClearLastError and plain statements. Each codeunit adds to test a one
// operation no cell runs: an XMLport export or import that ends before it begins a transaction world, a builtin that
// is not one of those, an event subscriber, a table read. Test b asserts the probe's reading if it were served
// (Current 3, Next 4); no cell measures these shapes, so test b keeps main's refusal at the read.
table 91730 "LR3 Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

xmlport 91731 "LR3 Export"
{
    Direction = Export;
    Format = Xml;
    schema
    {
        textelement(Root)
        {
            textelement(Item) { }
        }
    }
}

xmlport 91732 "LR3 Break Import"
{
    Direction = Import;
    Format = Xml;
    schema
    {
        textelement(Root)
        {
            textelement(Item) { }
        }
    }

    trigger OnPreXmlPort()
    begin
        currXMLport.Break();
    end;
}

xmlport 91733 "LR3 Import"
{
    Direction = Import;
    Format = Xml;
    schema
    {
        textelement(Root)
        {
            textelement(Item) { }
        }
    }
}

codeunit 91730 "LR3 Calls"
{
    procedure Nexts(Name: Text; Count: Integer)
    var
        i: Integer;
    begin
        for i := 1 to Count do
            if NumberSequence.Next(Name) = 0 then;
    end;

    procedure ReadsThree(Name: Text)
    begin
        Expect(NumberSequence.Current(Name), 3, 'current');
        Expect(NumberSequence.Next(Name), 4, 'next');
    end;

    local procedure Expect(Actual: BigInteger; Expected: BigInteger; What: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    procedure Export()
    var
        Row: Record "LR3 Row";
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out);
        Xmlport.Export(Xmlport::"LR3 Export", Out);
    end;

    procedure BreakImport()
    var
        Row: Record "LR3 Row";
        Out: OutStream;
        Inp: InStream;
    begin
        Row.Data.CreateOutStream(Out);
        Out.WriteText('<Root><Item>x</Item></Root>');
        Row.Data.CreateInStream(Inp);
        Xmlport.Import(Xmlport::"LR3 Break Import", Inp);
    end;

    procedure GuardedEmptyImport()
    var
        Row: Record "LR3 Row";
        Inp: InStream;
    begin
        Row.Data.CreateInStream(Inp);
        if Xmlport.Import(Xmlport::"LR3 Import", Inp) then;
    end;

    procedure TextBuiltin()
    begin
        if StrLen('x') = 0 then;
    end;

    procedure RaiseEvent()
    begin
        OnSomething();
    end;

    procedure RaiseIsolated(Name: Text)
    begin
        OnIsolated(Name);
    end;

    procedure RecordRead()
    var
        Row: Record "LR3 Row";
    begin
        if Row.IsEmpty() then;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSomething()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnIsolated(Name: Text)
    begin
    end;
}

codeunit 91734 "LR3 Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LR3 Calls", 'OnSomething', '', false, false)]
    local procedure DoNothing()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LR3 Calls", 'OnIsolated', '', false, false)]
    local procedure TakeThree(Name: Text)
    var
        i: Integer;
    begin
        for i := 1 to 3 do
            if NumberSequence.Next(Name) = 0 then;
    end;
}

codeunit 91735 "LR3 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'LR300|LR301|LR302|LR303|LR304|LR305|LR306|LR307|LR308'.Split('|') do
            if not NumberSequence.Exists(Name) then
                NumberSequence.Insert(Name, 1, 1);
    end;
}

// XpExportBefore: an XMLport export to a Blob OutStream before the three Next calls.
codeunit 91740 "LR3 XpExportBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Export();
        Calls.Nexts('LR300', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR300');
    end;
}

// XpExportAfter: the same export after the three Next calls.
codeunit 91741 "LR3 XpExportAfter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LR301', 3);
        Calls.Export();
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR301');
    end;
}

// NoneXpExportBefore: the same export before the three Next calls, under TransactionModel::None.
codeunit 91742 "LR3 NoneXpExportBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_Takes()
    begin
        Calls.Export();
        Calls.Nexts('LR302', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR302');
    end;
}

// XpBreakImportBefore: an unguarded XMLport import whose OnPreXmlPort calls currXMLport.Break(), before the three Next calls.
codeunit 91743 "LR3 XpBreakImportBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.BreakImport();
        Calls.Nexts('LR303', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR303');
    end;
}

// XpGuardedEmptyBefore: a guarded XMLport import of an empty stream (returns false), before the three Next calls.
codeunit 91744 "LR3 XpGuardedEmptyBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.GuardedEmptyImport();
        Calls.Nexts('LR304', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR304');
    end;
}

// TextBuiltinBefore: a text builtin (StrLen) before the three Next calls: a builtin the probe's test a does not run.
codeunit 91745 "LR3 TextBuiltinBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.TextBuiltin();
        Calls.Nexts('LR305', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR305');
    end;
}

// SubscriberBefore: an integration event with one subscriber that does nothing, raised before the three Next calls.
codeunit 91746 "LR3 SubscriberBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.RaiseEvent();
        Calls.Nexts('LR306', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR306');
    end;
}

// IsolatedSubscriberNexts: an isolated event whose subscriber takes the three Next calls.
codeunit 91747 "LR3 IsolatedSubscriberNexts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.RaiseIsolated('LR307');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR307');
    end;
}

// RecordReadBefore: a read of a table (IsEmpty) before the three Next calls.
codeunit 91748 "LR3 RecordReadBefore"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR3 Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.RecordRead();
        Calls.Nexts('LR308', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LR308');
    end;
}
