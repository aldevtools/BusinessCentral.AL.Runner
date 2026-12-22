codeunit 52610 "HL A Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_Write()
    var
        Data: Record "DLW Data";
    begin
        Data.Code := 'A';
        Data.Insert();
        Commit();
    end;
}

table 52604 "HL Own"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// Runner codeunits (TestPermissions NonRestrictive) whose OnRun writes into the table the login wrote. The next codeunit
// reads what is left. One writer per shape; each writer's own test only reads.
codeunit 52630 "HL W1 Insert One"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "DLW Login Row";
    begin
        Row.Init();
        Row.Insert();
    end;

    [Test]
    procedure W1_Sees()
    var
        Row: Record "DLW Login Row";
    begin
        if Row.IsEmpty() then
            Error('no login row');
    end;
}

codeunit 52631 "HL R1 After Insert One"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure R1_Count()
    var
        Row: Record "DLW Login Row";
    begin
        if Row.Count() > 2 then
            Error('rows left by OnRun: %1', Row.Count());
    end;
}

codeunit 52632 "HL W2 Insert Two"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "DLW Login Row";
    begin
        Row.Init();
        Row."Entry No." := 7001;
        Row.Insert();
        Row.Init();
        Row."Entry No." := 7002;
        Row.Insert();
    end;

    [Test]
    procedure W2_Sees()
    var
        Row: Record "DLW Login Row";
    begin
        if Row.IsEmpty() then
            Error('no login row');
    end;
}

codeunit 52633 "HL R2 After Insert Two"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure R2_Count()
    var
        Row: Record "DLW Login Row";
    begin
        if Row.Count() > 2 then
            Error('rows left by OnRun: %1', Row.Count());
    end;
}

codeunit 52634 "HL W3 Modify"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "DLW Login Row";
    begin
        Row.FindFirst();
        Row."User Logins" := 99;
        Row.Modify();
    end;

    [Test]
    procedure W3_Sees()
    var
        Row: Record "DLW Login Row";
    begin
        if Row.IsEmpty() then
            Error('no login row');
    end;
}

codeunit 52635 "HL R3 After Modify"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure R3_Value()
    var
        Row: Record "DLW Login Row";
    begin
        Row.SetRange("User Logins", 99);
        if not Row.IsEmpty() then
            Error('modified row kept');
    end;
}

codeunit 52636 "HL W4 Delete"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Row: Record "DLW Login Row";
    begin
        Row.FindFirst();
        Row.Delete();
    end;

    [Test]
    procedure W4_Sees()
    var
        Row: Record "DLW Login Row";
    begin
        if Row.Count() < 1 then
            Error('no login row');
    end;
}

codeunit 52637 "HL R4 After Delete"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure R4_Count()
    var
        Row: Record "DLW Login Row";
    begin
        if Row.IsEmpty() then
            Error('no login row left');
    end;
}

codeunit 52638 "HL W5 Other Table"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    trigger OnRun()
    var
        Own: Record "HL Own";
    begin
        Own.Code := 'W';
        Own.Insert();
    end;

    [Test]
    procedure W5_Sees()
    var
        Own: Record "HL Own";
    begin
        if Own.IsEmpty() then
            Error('no own row');
    end;
}
