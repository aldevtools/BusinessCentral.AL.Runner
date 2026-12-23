// The Codeunit-isolation cells of the two rules. They have a folder of their own: main refuses them, so beside the cells
// of numseq-hub-reach they would flag every later cell on main.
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
