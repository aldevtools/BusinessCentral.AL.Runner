// Hub, Disabled codeunits: the first holds the run's one login (it ran on an empty "SR2 Setup"); each leaves the setup
// row the Codeunit-isolation codeunit after it reads, so that codeunit takes the held login in the hub session, where a
// login of its own on the same rows would leave other session state.
codeunit 52770 "SR2 A Area"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_LeavesArea()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Leave('AREA');
    end;
}

// A login of its own would set ApplicationArea('#Basic'); the held login did not.
codeunit 52771 "SR2 H Area"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Reads the setup row the codeunit before left, so the codeunit starts from what that codeunit committed.
    [Test]
    procedure H_Area_SetupRow()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Left('AREA');
    end;

    [Test]
    procedure H_Area_ReadsArea()
    begin
        if ApplicationArea() = '#Basic' then
            Error('areas of a later login');
    end;
}

codeunit 52772 "SR2 A Trig"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_LeavesTrig()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Leave('TRIG');
    end;
}

// A login of its own would ask the setup of "SR2 Asked" with the 'TRIG' row there; the image carries the held login's.
codeunit 52773 "SR2 H Trig"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Reads the setup row the codeunit before left, so the codeunit starts from what that codeunit committed.
    [Test]
    procedure H_Trig_SetupRow()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Left('TRIG');
    end;

    [Test]
    procedure H_LoginSetupTakenFromImage()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.WriteAsked('H');
    end;

    [Test]
    procedure H_Trig_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}

codeunit 52774 "SR2 A None"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_LeavesNone()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Leave('NONE');
    end;
}

// Control: a login of its own leaves the same areas and the same setup of "SR2 Asked" as the held login; only the
// AutoIncrement counter of "SR2 Counted" (and the login rows) differ.
codeunit 52775 "SR2 H None"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Reads the setup row the codeunit before left, so the codeunit starts from what that codeunit committed.
    [Test]
    procedure H_None_SetupRow()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Left('NONE');
    end;

    [Test]
    procedure H_None_ReadsArea()
    begin
        if ApplicationArea() = '#Basic' then
            Error('areas of a later login');
    end;

    [Test]
    procedure H_None_InsertsCounted()
    var
        Counted: Record "SR2 Counted";
    begin
        Counted.Insert();
        if Counted."Entry No." = 0 then
            Error('no entry number');
    end;

    [Test]
    procedure H_None_WritesAsked()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.WriteAsked('N');
    end;
}

// Runner 130450, after every hub codeunit: its session runs one login, on the 'NONE' row. Its OnRun then leaves the
// 'TRIG' row, which reaches the later runner codeunits.
codeunit 52780 "SR2 R1 Runner"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Leave('TRIG');
    end;

    [Test]
    procedure R1_LeftTrig()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Left('TRIG');
    end;
}

// Runner 130450, after "SR2 R1 Runner": takes that session's login from its image, whose setup of "SR2 Asked" was asked
// without the 'TRIG' row.
codeunit 52781 "SR2 R2 Runner"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    // Reads the setup row the codeunit before left, so the codeunit starts from what that codeunit committed.
    [Test]
    procedure R2_SetupRow()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Left('TRIG');
    end;

    [Test]
    procedure R_LoginSetupTakenFromImage()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.WriteAsked('R');
    end;

    [Test]
    procedure R2_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}

// Runner 130450, after "SR2 R2 Runner": its OnRun leaves the 'AREA' row, which reaches the later runner codeunits.
codeunit 52782 "SR2 R3 Runner"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Leave('AREA');
    end;

    [Test]
    procedure R3_LeftArea()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Left('AREA');
    end;
}

// Runner 130450, after "SR2 R3 Runner": takes that session's login from its image (no areas), where a login of its own
// on the 'AREA' row would set them.
codeunit 52783 "SR2 R4 Runner"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    // Reads the setup row the codeunit before left, so the codeunit starts from what that codeunit committed.
    [Test]
    procedure R4_SetupRow()
    var
        Lib: Codeunit "SR2 Lib";
    begin
        Lib.Left('AREA');
    end;

    [Test]
    procedure R_Area_ReadsArea()
    begin
        if ApplicationArea() = '#Basic' then
            Error('areas of a later login');
    end;

    [Test]
    procedure R4_ReadsNothing()
    begin
        if 1 + 2 <> 3 then
            Error('sum');
    end;
}
