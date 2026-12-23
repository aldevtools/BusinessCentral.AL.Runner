// The shapes the two rules serve, and what follows them in the same codeunit.
// The expected texts of HR X1 to X5 are the runner's rule, NOT a BC reading of these cells: their test procedures hold both
// `asserterror` and `NumberSequence.`, and the BC observe route runs such a test under codeunit isolation, not under Disabled
// isolation. The rule under Disabled isolation is measured by corpus pull requests 2429 (cell X3) and 2608 (cells D1 to D3),
// which call NumberSequence through another codeunit. HR X3 is not measured under Disabled isolation.
// X4 and X3 have the last ids: a cell the runner does not run stops every cell after it.
codeunit 50110 "HR Make"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Make()
    begin
        Probe.Fresh('HR-X1', true);
        Probe.Fresh('HR-X2', true);
        Probe.Fresh('HR-X3', true);
        Probe.Fresh('HR-X4', true);
        Probe.Fresh('HR-X5', true);
        Commit();
    end;
}

codeunit 50111 "HR Make OnRun"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    trigger OnRun()
    begin
        Probe.Fresh('HR-O1', true);
        Probe.Fresh('HR-O2', true);
        Probe.Fresh('HR-O3', true);
        Commit();
    end;

    [Test]
    procedure A_Make()
    begin
    end;
}

codeunit 50112 "HR Session"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WriteThenNext()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S01', true), 'rows 0, next 2');
    end;

    [Test]
    procedure CommitWriteThenTwoNext()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S02', true), 'rows 0, next 3');
    end;
}

// Cell X3; the app's own subscriber calls CompanyName() inside the first write.
codeunit 50113 "HR X1"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.Seed();
    end;

    [Test]
    procedure B_Act()
    begin
        Probe.TakeNext('HR-X1');
        NumberSequence.Delete('HR-X1', true);
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-X1'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-X1'), 'missing');
    end;
}

// Cell X3 on a table no subscriber acts on, with no number taken first.
codeunit 50114 "HR X2"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.SeedQuiet();
    end;

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Delete('HR-X2', true);
        Probe.WriteQuiet();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-X2'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-X2'), 'missing');
    end;
}

// A second write and asserterror after the one that left the Delete.
codeunit 50122 "HR X3"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.Seed();
    end;

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Delete('HR-X3', true);
        Probe.Write();
        asserterror Error('probe');
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-X3'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-X3'), 'missing');
    end;
}

// A Commit() after the asserterror that left the Delete.
codeunit 50121 "HR X4"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.Seed();
    end;

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Delete('HR-X4', true);
        Probe.Write();
        asserterror Error('probe');
        Commit();
        Probe.Check(Probe.State('HR-X4'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-X4'), 'missing');
    end;
}

// The sequence is inserted again after the asserterror that left the Delete.
codeunit 50117 "HR X5"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.Seed();
    end;

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Delete('HR-X5', true);
        Probe.Write();
        asserterror Error('probe');
        NumberSequence.Insert('HR-X5', 700, 1, true);
        Probe.Check(Probe.State('HR-X5'), 'exists/700');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-X5'), 'exists/700');
    end;
}

// Codeunit isolation: a Restart, then a write in which the app's own subscriber calls CompanyName().
codeunit 50118 "HR O1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.Seed();
    end;

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Restart('HR-O1', 500, true);
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-O1'), 'exists/1');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-O1'), 'exists/1');
    end;
}

// Codeunit isolation: as O1 with a Delete.
codeunit 50119 "HR O2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.Seed();
    end;

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Delete('HR-O2', true);
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-O2'), 'exists/1');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-O2'), 'exists/1');
    end;
}

// Codeunit isolation: as O1 with nothing written after the Restart.
codeunit 50120 "HR O3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Seed()
    begin
        Probe.Seed();
    end;

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Restart('HR-O3', 500, true);
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-O3'), 'exists/500');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-O3'), 'exists/500');
    end;
}
