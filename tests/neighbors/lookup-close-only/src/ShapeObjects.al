// Review round 1 of runner PR 11348: typed new rows, properties of the looked-up field, relation targets, called procedures.
codeunit 53800 "NB9 Work"
{
    var
        Log: Codeunit "NB9 Seen";

    procedure Raise()
    begin
        OnWork();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnWork()
    begin
    end;
}

table 53801 "NB9 Rel s2"
{
    LookupPageId = "NB9 Look s2";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Alt; Code[20]) { }
        field(4; Sec; Code[20]) { }
        field(5; Short; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(SK; Sec) { }
    }
}

table 53802 "NB9 Rel tmp"
{
    TableType = Temporary;
    LookupPageId = "NB9 Look tmp";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53803 "NB9 Host S"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; NotEditable; Code[20]) { TableRelation = "NB9 Rel s2"."No."; Editable = false; }
        field(5; NotEnabled; Code[20]) { TableRelation = "NB9 Rel s2"."No."; Enabled = false; }
        field(6; IsEnabled; Code[20]) { TableRelation = "NB9 Rel s2"."No."; Enabled = true; }
        field(7; NotBlankRef; Code[20]) { TableRelation = "NB9 Rel s2"."No."; NotBlank = true; }
        field(8; NoValidate; Code[20]) { TableRelation = "NB9 Rel s2"."No."; ValidateTableRelation = false; TestTableRelation = false; }
        field(9; NumericRef; Code[20]) { TableRelation = "NB9 Rel s2"."No."; Numeric = true; }
        field(10; InitRef; Code[20]) { TableRelation = "NB9 Rel s2"."No."; InitValue = 'R1'; }
        field(11; Captioned; Code[20]) { TableRelation = "NB9 Rel s2"."No."; Caption = 'Ref'; DataClassification = CustomerContent; }
        field(12; Allowed; Code[20]) { TableRelation = "NB9 Rel s2"."No."; CharAllowed = 'AZ09'; }
        field(13; NonKey; Code[20]) { TableRelation = "NB9 Rel s2".Alt; }
        field(14; SecKey; Code[20]) { TableRelation = "NB9 Rel s2".Sec; }
        field(15; TempRef; Code[20]) { TableRelation = "NB9 Rel tmp"."No."; }
        field(16; ShortRef; Code[20]) { TableRelation = "NB9 Rel s2".Short; }
        field(18; TestOnly; Code[20]) { TableRelation = "NB9 Rel s2"."No."; TestTableRelation = false; }
        field(21; ValidateOnly; Code[20]) { TableRelation = "NB9 Rel s2"."No."; ValidateTableRelation = false; }
        field(19; NotBlankLocked; Code[20]) { TableRelation = "NB9 Rel s2"."No."; NotBlank = true; Editable = false; }
        field(20; Defaults; Code[20]) { TableRelation = "NB9 Rel s2"."No."; NotBlank = false; Numeric = false; ValidateTableRelation = true; TestTableRelation = true; Editable = true; }
        field(17; Day; Date) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53804 "NB9 Look s2"
{
    PageType = List;
    SourceTable = "NB9 Rel s2";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Name"; Rec."Name") { }
            }
        }
    }
}

page 53805 "NB9 Look tmp"
{
    PageType = List;
    SourceTable = "NB9 Rel tmp";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Name"; Rec."Name") { }
            }
        }
    }
}

page 53806 "NB9 Host S List"
{
    PageType = List;
    SourceTable = "NB9 Host S";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("NotEditable"; Rec."NotEditable") { }
                field("NotEnabled"; Rec."NotEnabled") { }
                field("IsEnabled"; Rec."IsEnabled") { }
                field("NotBlankRef"; Rec."NotBlankRef") { }
                field("NoValidate"; Rec."NoValidate") { }
                field("NumericRef"; Rec."NumericRef") { }
                field("InitRef"; Rec."InitRef") { }
                field("Captioned"; Rec."Captioned") { }
                field("Allowed"; Rec."Allowed") { }
                field("NonKey"; Rec."NonKey") { }
                field("SecKey"; Rec."SecKey") { }
                field("TempRef"; Rec."TempRef") { }
                field("ShortRef"; Rec."ShortRef") { }
                field("ValidateOnly"; Rec."ValidateOnly") { }
                field("Defaults"; Rec."Defaults") { }
                field("NotBlankLocked"; Rec."NotBlankLocked") { }
                field("TestOnly"; Rec."TestOnly") { }
            }
        }
    }
}

page 53807 "NB9 Host S Locked"
{
    PageType = List;
    SourceTable = "NB9 Host S";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                Enabled = false;
                field("No."; Rec."No.") { }
                field("Ref"; Rec."Ref") { }
            }
        }
    }
}

page 53809 "NB9 Other S List"
{
    PageType = List;
    SourceTable = "NB9 Host S";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
            }
        }
    }
}

table 53850 "NB9 Host Two"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(4; "Line"; Code[20]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(2; Note; Text[50]) { }
    }
    keys
    {
        key(PK; "No.", "Line") { Clustered = true; }
    }
}

table 53851 "NB9 Host Sec"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(4; Sorting; Code[20]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(2; Note; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(SK; Sorting) { }
    }
}

table 53852 "NB9 Host Val"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(4; Checked; Text[50]) { trigger OnValidate() begin end; }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(2; Note; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53853 "NB9 Host Two List"
{
    PageType = List;
    SourceTable = "NB9 Host Two";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Line"; Rec."Line") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
            }
        }
    }
}

page 53854 "NB9 Host Sec List"
{
    PageType = List;
    SourceTable = "NB9 Host Sec";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Sorting"; Rec."Sorting") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
            }
        }
    }
}

page 53855 "NB9 Host Val List"
{
    PageType = List;
    SourceTable = "NB9 Host Val";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Checked"; Rec."Checked") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
            }
        }
    }
}

page 53856 "NB9 Host S Twice"
{
    PageType = List;
    SourceTable = "NB9 Host S";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Ref"; Rec."Ref") { }
                field(RefAgain; Rec.Ref) { }
            }
        }
    }
}

table 53890 "NB9 Host VRef"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { trigger OnValidate() begin Rec.Ref := 'R1'; end; }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53890 "NB9 Host VRef List"
{
    PageType = List;
    SourceTable = "NB9 Host VRef";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53891 "NB9 Host VKey"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { trigger OnValidate() begin Rec."No." := 'Z1'; end; }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53891 "NB9 Host VKey List"
{
    PageType = List;
    SourceTable = "NB9 Host VKey";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53892 "NB9 Host VOth"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { trigger OnValidate() begin Rec.Other := 'x'; end; }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53892 "NB9 Host VOth List"
{
    PageType = List;
    SourceTable = "NB9 Host VOth";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53893 "NB9 Host Ins"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Rec.Ref := 'R1';
    end;
}

page 53893 "NB9 Host Ins List"
{
    PageType = List;
    SourceTable = "NB9 Host Ins";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53894 "NB9 Host Mod"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    begin
        Rec.Ref := 'R1';
    end;
}

page 53894 "NB9 Host Mod List"
{
    PageType = List;
    SourceTable = "NB9 Host Mod";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53895 "NB9 Host VSub"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53895 "NB9 Host VSub List"
{
    PageType = List;
    SourceTable = "NB9 Host VSub";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53896 "NB9 Host VExt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53896 "NB9 Host VExt List"
{
    PageType = List;
    SourceTable = "NB9 Host VExt";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53897 "NB9 Host Ctl"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53897 "NB9 Host Ctl List"
{
    PageType = List;
    SourceTable = "NB9 Host Ctl";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { trigger OnValidate() begin Rec.Ref := 'R1'; end;  }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
}

table 53898 "NB9 Host PIns"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53898 "NB9 Host PIns List"
{
    PageType = List;
    SourceTable = "NB9 Host PIns";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Rec.Ref := 'R1';
        exit(true);
    end;
}

table 53899 "NB9 Host PVar"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NB9 Rel s2"."No."; }
        field(4; Other; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53899 "NB9 Host PVar List"
{
    PageType = List;
    SourceTable = "NB9 Host PVar";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field(Vari; Vari) { trigger OnValidate() begin Rec.Ref := 'R1'; end; }
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
                field("Other"; Rec."Other") { }
            }
        }
    }
    var
        Vari: Text;
}

codeunit 53895 "NB9 Field Events"
{
    [EventSubscriber(ObjectType::Table, Database::"NB9 Host VSub", 'OnAfterValidateEvent', 'Note', false, false)]
    local procedure AfterNote(var Rec: Record "NB9 Host VSub")
    begin
        Rec.Ref := 'R1';
    end;
}

tableextension 53896 "NB9 Host VExt Ext" extends "NB9 Host VExt"
{
    fields
    {
        modify(Note)
        {
            trigger OnAfterValidate()
            begin
                Rec.Ref := 'R1';
            end;
        }
    }
}
