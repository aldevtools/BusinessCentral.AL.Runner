// Shapes next to the two rules. The runner keeps main's answer for them.
// The expected texts of the "HR B" cells are what BC gave. Those of R1 to R10 say nothing about Disabled isolation: their test
// procedures hold both `asserterror` and `NumberSequence.`, and the BC observe route runs such a test under codeunit
// isolation. So no BC answer under Disabled isolation exists for these cells. R3's text matched what that route gave; the
// texts of R1, R2 and R4 to R10 did not.
codeunit 50130 "HR B Make"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure A_Make()
    begin
        Probe.Fresh('HR-R1', true);
        Probe.Fresh('HR-R2', true);
        Probe.Fresh('HR-R3', true);
        Probe.Fresh('HR-R4', true);
        Probe.Fresh('HR-R5', true);
        Probe.Fresh('HR-R7', true);
        Probe.Fresh('HR-R8', true);
        Probe.Fresh('HR-R9', true);
        Probe.Fresh('HR-R10', true);
        Probe.Fresh('HR-R6', false);
        Commit();
    end;
}

codeunit 50131 "HR B Session"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NextWithoutWrite()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S03', true), 'rows 0, next 2');
    end;

    [Test]
    procedure WriteNextCommit()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S04', true), 'rows 1, next 2');
    end;

    [Test]
    procedure WriteRange()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S05', true), 'rows 0, next 4');
    end;

    [Test]
    procedure WriteExists()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S06', true), 'rows 0, next 1');
    end;

    [Test]
    procedure WriteNextNotCompanySpecific()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S07', false), 'rows 0, next 2');
    end;

    [Test]
    procedure NextInTwoTransactions()
    var
        Starter: Codeunit "HR Starter";
        Probe: Codeunit "HR Probe";
    begin
        Probe.Check(Starter.StartAndRead('S08', true), 'rows 1, next 3');
    end;
}

// A Restart in place of the Delete.
codeunit 50132 "HR R1"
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
        NumberSequence.Restart('HR-R1', 500, true);
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R1'), 'exists/500');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R1'), 'exists/500');
    end;
}

// A Delete and an Insert.
codeunit 50133 "HR R2"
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
        NumberSequence.Delete('HR-R2', true);
        NumberSequence.Insert('HR-R2', 700, 1, true);
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R2'), 'exists/700');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R2'), 'exists/700');
    end;
}

// No write before the asserterror.
codeunit 50134 "HR R3"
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
        NumberSequence.Delete('HR-R3', true);
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R3'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R3'), 'missing');
    end;
}

// A read before the Delete.
codeunit 50135 "HR R4"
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
    var
        Row: Record "HR Row";
    begin
        Row.FindFirst();
        NumberSequence.Delete('HR-R4', true);
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R4'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R4'), 'missing');
    end;
}

// No test before the one that deletes.
codeunit 50136 "HR R5"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "HR Probe";

    [Test]
    procedure B_Act()
    begin
        NumberSequence.Delete('HR-R5', true);
        Probe.WriteQuiet();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R5'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R5'), 'missing');
    end;
}

// A sequence made with CompanySpecific = false.
codeunit 50137 "HR R6"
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
        NumberSequence.Delete('HR-R6', false);
        Probe.Write();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R6', false), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R6', false), 'missing');
    end;
}

// The write comes before the Delete.
codeunit 50138 "HR R7"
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
        Probe.Write();
        NumberSequence.Delete('HR-R7', true);
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R7'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R7'), 'missing');
    end;
}

// The asserterror catches the platform's error of a Get.
codeunit 50139 "HR R8"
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
    var
        Row: Record "HR Row";
    begin
        NumberSequence.Delete('HR-R8', true);
        Probe.Write();
        asserterror Row.Get(99);
        Probe.Check(Probe.State('HR-R8'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R8'), 'missing');
    end;
}

// The body calls CompanyName() beside the write.
codeunit 50140 "HR R9"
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
    var
        Seen: Text;
    begin
        NumberSequence.Delete('HR-R9', true);
        Seen := CompanyName();
        Probe.WriteQuiet();
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R9'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R9'), 'missing');
    end;
}

// The app's own subscriber calls UserId() inside the write.
codeunit 50141 "HR R10"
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
    var
        Row: Record "HR User Row";
    begin
        NumberSequence.Delete('HR-R10', true);
        Row.Id := 2;
        Row.Insert(false);
        asserterror Error('probe');
        Probe.Check(Probe.State('HR-R10'), 'missing');
    end;

    [Test]
    procedure C_Later()
    begin
        Probe.Check(Probe.State('HR-R10'), 'missing');
    end;
}
