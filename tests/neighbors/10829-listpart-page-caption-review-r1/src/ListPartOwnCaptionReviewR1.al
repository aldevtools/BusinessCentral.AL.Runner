// Neighbors of review round 1 of al-runner PR 10832 (issue 10829): TestPage.Caption() of a ListPart page opened by itself
// (pages/listpart_own_caption.rs). Each test changes one fact the round named and the cells of corpus PRs 2244 and 2246 keep
// fixed (a printed field's shape or value, code that runs on the page or its table), and asserts the caption main reads
// there; it fails if the gate stops sending that shape down main's List path.

table 70320 "NB LPR Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

table 70321 "NB LPR Flow Dcf"
{
    DataClassification = SystemMetadata;
    DataCaptionFields = Name;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; FieldClass = FlowField; CalcFormula = lookup("NB LPR Line".Description where("Doc No." = field("No."))); Editable = false; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70322 "NB LPR Two Dcf"
{
    DataClassification = SystemMetadata;
    DataCaptionFields = Name, "Name 2";
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; "Name 2"; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70323 "NB LPR Blank Dcf"
{
    DataClassification = SystemMetadata;
    DataCaptionFields = Name;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70324 "NB LPR Three Key"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(3; "Sub No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.", "Sub No.") { Clustered = true; }
    }
}

table 70326 "NB LPR Int Key"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 70327 "NB LPR Sql Code"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; SQLDataType = Integer; }
        field(2; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70328 "NB LPR Trig Table"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    begin
        Description := Description;
    end;
}

table 70329 "NB LPR Init Key"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; InitValue = 0; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

table 70330 "NB LPR Auto Key"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; AutoIncrement = true; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

table 70331 "NB LPR Ext Table"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

tableextension 70332 "NB LPR Ext Table Ext" extends "NB LPR Ext Table"
{
    fields
    {
        field(70320; "NB LPR Extra"; Text[30]) { DataClassification = SystemMetadata; }
    }
}

page 70333 "NB LPR Flow Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Flow Dcf";
    DataCaptionFields = "No.";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 70334 "NB LPR Two Dcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Two Dcf";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field("Name 2"; Rec."Name 2") { }
            }
        }
    }
}

page 70335 "NB LPR Blank Dcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Blank Dcf";
    DataCaptionFields = "No.";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 70336 "NB LPR Three Key Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Three Key";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field("Sub No."; Rec."Sub No.") { }
            }
        }
    }
}

page 70338 "NB LPR Int Key Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Int Key";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Entry No."; Rec."Entry No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70339 "NB LPR Sql Code Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Sql Code";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70340 "NB LPR Trig Table Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Trig Table";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70341 "NB LPR Init Key Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Init Key";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
            }
        }
    }
}

page 70342 "NB LPR Auto Key Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Auto Key";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
            }
        }
    }
}

page 70343 "NB LPR Ext Table Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Ext Table";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70344 "NB LPR Page Trig Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Line";
    DataCaptionFields = "Doc No.";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }

    var
        Seen: Boolean;

    trigger OnAfterGetRecord()
    begin
        Seen := true;
    end;
}

page 70345 "NB LPR Ctl Trig Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Line";
    DataCaptionFields = "Doc No.";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description)
                {
                    trigger OnValidate()
                    begin
                        Rec.Description := Rec.Description;
                    end;
                }
            }
        }
    }
}

page 70346 "NB LPR Ext Base Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Line";
    DataCaptionFields = "Doc No.";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

pageextension 70347 "NB LPR Ext Base Lines Ext" extends "NB LPR Ext Base Lines"
{
    var
        Seen: Boolean;

    trigger OnAfterGetRecord()
    begin
        Seen := true;
    end;
}

table 70351 "NB LPR Sub Table"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70348 "NB LPR Sub Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Sub Table";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70352 "NB LPR Plain Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPR Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Doc No."; Rec."Doc No.") { }
                field("Line No."; Rec."Line No.") { }
            }
        }
    }
}

codeunit 70349 "NB LPR Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"NB LPR Sub Table", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModifyEvent(var Rec: Record "NB LPR Sub Table"; var xRec: Record "NB LPR Sub Table"; RunTrigger: Boolean)
    begin
    end;
}

codeunit 70350 "NB LPR Tests"
{
    Subtype = Test;

    // A table data caption field that is a FlowField: the cells' is a stored Text field.
    [Test]
    procedure FlowFieldTableDcf_KeepsMain()
    var
        P: TestPage "NB LPR Flow Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("No.", 'K1');
        Check(P.Caption(), 'NB LPR Flow Lines - K1');
    end;

    // Two table data caption fields: the cells name one.
    [Test]
    procedure TwoTableDcf_KeepsMain()
    var
        P: TestPage "NB LPR Two Dcf Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Two Dcf Lines');
    end;

    // A blank table data caption field: the cells' has a value.
    [Test]
    procedure BlankTableDcf_KeepsMain()
    var
        P: TestPage "NB LPR Blank Dcf Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("No.", 'K1');
        Check(P.Caption(), 'NB LPR Blank Dcf Lines - K1');
    end;

    // A blank Code field in a Code and Integer key on a stored row: the cells' two-field keys have both values.
    [Test]
    procedure BlankCodeInTwoFieldKey_KeepsMain()
    var
        P: TestPage "NB LPR Plain Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Plain Lines');
    end;

    // A key of three fields: the cells' keys have one or two.
    [Test]
    procedure ThreeFieldKey_KeepsMain()
    var
        P: TestPage "NB LPR Three Key Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Three Key Lines');
    end;

    // An Integer key of 0: the cells' Integer key is not 0.
    [Test]
    procedure ZeroIntKey_KeepsMain()
    var
        P: TestPage "NB LPR Int Key Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Int Key Lines');
    end;

    // A Code key with SQLDataType = Integer: the cells' Code keys are stored as text.
    [Test]
    procedure SqlIntegerCodeKey_KeepsMain()
    var
        P: TestPage "NB LPR Sql Code Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Sql Code Lines');
    end;

    // A table with a trigger: the cells' tables have none.
    [Test]
    procedure TableTrigger_KeepsMain()
    var
        P: TestPage "NB LPR Trig Table Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Trig Table Lines');
    end;

    // OpenNew over a key field with an InitValue: the cells' key fields have none.
    [Test]
    procedure InitValueKey_KeepsMain()
    var
        P: TestPage "NB LPR Init Key Lines";
    begin
        Initialize();
        P.OpenNew();
        Check(P.Caption(), 'NB LPR Init Key Lines');
    end;

    // OpenNew over an AutoIncrement key field: the cells' key fields are not.
    [Test]
    procedure AutoIncrementKey_KeepsMain()
    var
        P: TestPage "NB LPR Auto Key Lines";
    begin
        Initialize();
        P.OpenNew();
        Check(P.Caption(), 'NB LPR Auto Key Lines');
    end;

    // A table with a table extension: the cells' tables have none.
    [Test]
    procedure TableExtension_KeepsMain()
    var
        P: TestPage "NB LPR Ext Table Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Ext Table Lines');
    end;

    // A page trigger (OnAfterGetRecord): the cells' served pages have none.
    [Test]
    procedure PageTrigger_KeepsMain()
    var
        P: TestPage "NB LPR Page Trig Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LPR Page Trig Lines - R1');
    end;

    // A control trigger (OnValidate): the cells' pages have none.
    [Test]
    procedure ControlTrigger_KeepsMain()
    var
        P: TestPage "NB LPR Ctl Trig Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LPR Ctl Trig Lines - R1');
    end;

    // A page extension with a trigger and no property: the cell's extension has no trigger.
    [Test]
    procedure ExtensionTrigger_KeepsMain()
    var
        P: TestPage "NB LPR Ext Base Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LPR Ext Base Lines - R1');
    end;

    // A subscriber to an event of the table (OnAfterModifyEvent): nothing subscribes to the cells' tables.
    [Test]
    procedure Subscriber_KeepsMain()
    var
        P: TestPage "NB LPR Sub Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPR Sub Lines');
    end;

    local procedure Initialize()
    var
        Line: Record "NB LPR Line";
        Flow: Record "NB LPR Flow Dcf";
        Two: Record "NB LPR Two Dcf";
        Blank: Record "NB LPR Blank Dcf";
        Three: Record "NB LPR Three Key";
        IntKey: Record "NB LPR Int Key";
        SqlCode: Record "NB LPR Sql Code";
        TrigTable: Record "NB LPR Trig Table";
        ExtTable: Record "NB LPR Ext Table";
        SubTable: Record "NB LPR Sub Table";
    begin
        Line.DeleteAll();
        Flow.DeleteAll();
        Two.DeleteAll();
        Blank.DeleteAll();
        Three.DeleteAll();
        IntKey.DeleteAll();
        SqlCode.DeleteAll();
        TrigTable.DeleteAll();
        ExtTable.DeleteAll();
        SubTable.DeleteAll();
        Line."Line No." := 10000;
        Line.Insert();
        Line."Doc No." := 'R1';
        Line.Insert();
        Line."Doc No." := 'K1';
        Line.Description := 'Flowed';
        Line.Insert();
        Flow."No." := 'K1';
        Flow.Insert();
        Two."No." := 'K1';
        Two.Name := 'N1';
        Two."Name 2" := 'N2';
        Two.Insert();
        Blank."No." := 'K1';
        Blank.Insert();
        Three."Doc No." := 'R1';
        Three."Line No." := 10000;
        Three."Sub No." := 1;
        Three.Insert();
        IntKey.Insert();
        SqlCode."No." := '7';
        SqlCode.Insert();
        TrigTable."No." := 'K1';
        TrigTable.Insert();
        ExtTable."No." := 'K1';
        ExtTable.Insert();
        SubTable."No." := 'K1';
        SubTable.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('caption [%1], expected [%2]', Actual, Expected);
    end;
}
