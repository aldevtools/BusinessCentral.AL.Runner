// Review round 1 of the L1 shape (al-runner issue 8002): three Next on a company sequence in test a, under al-runner's
// own runner with TestIsolation = Function. Corpus PR 1841 (SqNextThree.al T1, T4, T5, T6) measures test a with no
// commit of any kind, no failed run and no table write. Each codeunit here adds one of those facts to test a, or to the
// codeunit's OnRun. Test b asserts the probe's reading if it were served (Current 3, Next 4); no cell measures these
// shapes, so test b keeps main's refusal at the read.
table 91600 "LR Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 91600 "LR Calls"
{
    procedure Nexts(Name: Text; Count: Integer)
    var
        i: Integer;
    begin
        for i := 1 to Count do
            if NumberSequence.Next(Name) = 0 then;
    end;

    procedure Expect(Actual: BigInteger; Expected: BigInteger; What: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    procedure ReadsThree(Name: Text)
    begin
        Expect(NumberSequence.Current(Name), 3, 'current');
        Expect(NumberSequence.Next(Name), 4, 'next');
    end;

    procedure InsertRow(RowCode: Code[20])
    var
        Row: Record "LR Row";
    begin
        Row."Code" := RowCode;
        Row.Insert();
    end;
}

codeunit 91601 "LR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'LRGF|LRGA|LRGB|LRIE|LRIF|LRRW|LRWA|LRTW|LROC|LROW'.Split('|') do
            if not NumberSequence.Exists(Name) then
                NumberSequence.Insert(Name, 1, 1);
    end;
}

codeunit 91602 "LR Empty Run"
{
    trigger OnRun()
    begin
    end;
}

codeunit 91603 "LR Three Then Error Run"
{
    trigger OnRun()
    var
        Calls: Codeunit "LR Calls";
    begin
        Calls.Nexts('LRGF', 3);
        Error('raised after the Next calls');
    end;
}

codeunit 91604 "LR Isolated Pub"
{
    procedure RaiseQuiet()
    begin
        OnQuiet();
    end;

    procedure RaiseFailing()
    begin
        OnFailing();
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnQuiet()
    begin
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnFailing()
    begin
    end;
}

codeunit 91605 "LR Isolated Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LR Isolated Pub", 'OnQuiet', '', false, false)]
    local procedure HandleQuiet()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LR Isolated Pub", 'OnFailing', '', false, false)]
    local procedure HandleFailing()
    begin
        Error('raised by an isolated subscriber');
    end;
}

// A failed guarded Codeunit.Run whose codeunit takes the three Next and then raises (the run returns false).
codeunit 91606 "LR Guarded Run Fails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    begin
        if Codeunit.Run(Codeunit::"LR Three Then Error Run") then
            Error('the run was expected to fail');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRGF');
    end;
}

// Three Next, then a guarded Codeunit.Run that succeeds (it commits).
codeunit 91607 "LR Three Then Guarded Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LRGA', 3);
        if not Codeunit.Run(Codeunit::"LR Empty Run") then
            Error('the run was expected to succeed');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRGA');
    end;
}

// A guarded Codeunit.Run that succeeds (it commits), then three Next.
codeunit 91608 "LR Guarded Run Then Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    begin
        if not Codeunit.Run(Codeunit::"LR Empty Run") then
            Error('the run was expected to succeed');
        Calls.Nexts('LRGB', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRGB');
    end;
}

// An isolated event whose subscriber succeeds (its commit), then three Next.
codeunit 91609 "LR Isolated Event Then Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";
        Pub: Codeunit "LR Isolated Pub";

    [Test]
    procedure A_Takes()
    begin
        Pub.RaiseQuiet();
        Calls.Nexts('LRIE', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRIE');
    end;
}

// An isolated event whose subscriber raises (its transaction is undone, the error is caught), then three Next.
codeunit 91610 "LR Isolated Fails Then Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";
        Pub: Codeunit "LR Isolated Pub";

    [Test]
    procedure A_Takes()
    begin
        Pub.RaiseFailing();
        Calls.Nexts('LRIF', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRIF');
    end;
}

// A Record.Insert of a table row, then three Next.
codeunit 91611 "LR Insert Then Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.InsertRow('RW');
        Calls.Nexts('LRRW', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRRW');
    end;
}

// Three Next, then a Record.Insert of a table row.
codeunit 91612 "LR Three Then Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LRWA', 3);
        Calls.InsertRow('WA');
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRWA');
    end;
}

// An Insert into a temporary Record, then three Next.
codeunit 91613 "LR Temp Insert Then Three"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    var
        TempRow: Record "LR Row" temporary;
    begin
        TempRow."Code" := 'TW';
        TempRow.Insert();
        Calls.Nexts('LRTW', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LRTW');
    end;
}

// OnRun runs a guarded Codeunit.Run that succeeds (it commits); test a takes three Next.
codeunit 91614 "LR OnRun Guarded Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        if not Codeunit.Run(Codeunit::"LR Empty Run") then
            Error('the run was expected to succeed');
    end;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LROC', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LROC');
    end;
}

// OnRun inserts a table row; test a takes three Next.
codeunit 91615 "LR OnRun Row Write"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    var
        LocalCalls: Codeunit "LR Calls";
    begin
        LocalCalls.InsertRow('OW');
    end;

    var
        Calls: Codeunit "LR Calls";

    [Test]
    procedure A_Takes()
    begin
        Calls.Nexts('LROW', 3);
    end;

    [Test]
    procedure B_Reads()
    begin
        Calls.ReadsThree('LROW');
    end;
}
