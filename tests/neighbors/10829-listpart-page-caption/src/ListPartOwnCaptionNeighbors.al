// Neighbors of al-runner issue 10829: TestPage.Caption() of a ListPart page opened by itself (pages/listpart_own_caption.rs).
// Each test changes one fact the cells of corpus PRs 2244 and 2246 keep fixed (or that the gate reads), and asserts the
// caption main reads there; it fails if the gate stops sending that shape down main's List path. The two _Measured tests
// are cells of the probes' shapes and differ by design.

table 70290 "NB LPO Line"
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

table 70291 "NB LPO Date Key"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Posting Date"; Date) { DataClassification = SystemMetadata; }
        field(2; Description; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Posting Date") { Clustered = true; }
    }
}

table 70292 "NB LPO Code Dcf"
{
    DataClassification = SystemMetadata;
    DataCaptionFields = Name;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Code[20]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70302 "NB LPO Text Dcf"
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

page 70303 "NB LPO Text Dcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Text Dcf";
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

page 70293 "NB LPO Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Line";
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

page 70294 "NB LPO Date Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Date Key";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Posting Date"; Rec."Posting Date") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

page 70295 "NB LPO Code Dcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Code Dcf";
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

page 70296 "NB LPO Set Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Line";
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
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'NB LPO Set';
    end;
}

page 70297 "NB LPO Ext Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Line";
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
            }
        }
    }
}

pageextension 70298 "NB LPO Ext Lines Ext" extends "NB LPO Ext Lines"
{
    InsertAllowed = false;
}

page 70299 "NB LPO Host"
{
    PageType = Card;
    SourceTable = "NB LPO Line";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("Doc No."; Rec."Doc No.") { }
            part(Lines; "NB LPO Lines") { ApplicationArea = All; }
        }
    }
}

page 70300 "NB LPO Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NB LPO Line";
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
            }
        }
    }
}

page 70304 "NB LPO Temp Source Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Line";
    SourceTableTemporary = true;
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

table 70305 "NB LPO Temp Table"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

page 70306 "NB LPO Temp Table Lines"
{
    PageType = ListPart;
    SourceTable = "NB LPO Temp Table";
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

codeunit 70301 "NB LPO Tests"
{
    Subtype = Test;

    // Measured (corpus PR 2244 OpenView_DcfListPart_FilterR1_Caption): OpenView, filtered to R1.
    [Test]
    procedure OpenView_FilterR1_Measured()
    var
        P: TestPage "NB LPO Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LPO Lines - R1 ∙ 10000');
    end;

    // Measured (corpus PR 2246 OpenNew_Lines_Caption): the test's OpenNew.
    [Test]
    procedure OpenNew_Measured()
    var
        P: TestPage "NB LPO Lines";
    begin
        Initialize();
        P.OpenNew();
        Check(P.Caption(), 'New - NB LPO Lines - 0');
    end;

    // The ListPart shown as a part of a Card: not opened by itself (the gate's host check).
    [Test]
    procedure ShownAsPart_KeepsMain()
    var
        P: TestPage "NB LPO Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Lines.Caption(), 'NB LPO Lines');
    end;

    // A Page variable's SetTableView and Run, caught by Trap: no cell has that route.
    [Test]
    procedure PageVariableRun_KeepsMain()
    var
        Line: Record "NB LPO Line";
        Lines: Page "NB LPO Lines";
        P: TestPage "NB LPO Lines";
    begin
        Initialize();
        Line.SetRange("Doc No.", 'R1');
        Lines.SetTableView(Line);
        P.Trap();
        Lines.Run();
        Check(P.Caption(), 'NB LPO Lines - R1');
    end;

    // New() after OpenEdit: BC drops "New - " there (corpus PR 2246 OpenEdit_Lines_New_Caption), which the Card rule adds.
    [Test]
    procedure NewAfterOpenEdit_KeepsMain()
    var
        P: TestPage "NB LPO Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Filter.SetFilter("Doc No.", 'R1');
        P.New();
        Check(P.Caption(), 'NB LPO Lines - R1');
    end;

    // A row the test changed with SetValue: the state does not say whether a key field changed.
    [Test]
    procedure ChangedRow_KeepsMain()
    var
        P: TestPage "NB LPO Lines";
    begin
        Initialize();
        P.OpenEdit();
        P.Filter.SetFilter("Doc No.", 'R1');
        P.Description.SetValue('X1');
        Check(P.Caption(), 'NB LPO Lines - R1');
        P.Close();
    end;

    // A caption set with CurrPage.Caption: main does not know where it was set.
    [Test]
    procedure CaptionSet_KeepsMain()
    var
        P: TestPage "NB LPO Set Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LPO Set - R1');
    end;

    // A page extension that sets a property (InsertAllowed): the cell's extension sets none.
    [Test]
    procedure ExtensionSetsProperty_KeepsMain()
    var
        P: TestPage "NB LPO Ext Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LPO Ext Lines - R1');
    end;

    // A key field of type Date: the cells' keys are Code, Integer and Text.
    [Test]
    procedure DateKey_KeepsMain()
    var
        P: TestPage "NB LPO Date Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPO Date Lines');
    end;

    // A table data caption field of type Code: the cells' is Text.
    [Test]
    procedure CodeTableDcf_KeepsMain()
    var
        P: TestPage "NB LPO Code Dcf Lines";
    begin
        Initialize();
        P.OpenView();
        Check(P.Caption(), 'NB LPO Code Dcf Lines');
    end;

    // OpenNew over a table with DataCaptionFields: the OpenNew cell prints the key.
    [Test]
    procedure OpenNewTableDcf_KeepsMain()
    var
        P: TestPage "NB LPO Text Dcf Lines";
    begin
        Initialize();
        P.OpenNew();
        Check(P.Caption(), 'NB LPO Text Dcf Lines');
    end;

    // No row, with the page's DataCaptionFields and a filter on it: the List rule adds the filter value, no cell measures it.
    [Test]
    procedure NoRowWithDcfFilter_KeepsMain()
    var
        P: TestPage "NB LPO Lines";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R9');
        Check(P.Caption(), 'NB LPO Lines - R9');
    end;

    // A Worksheet opened by itself: another page type, the List rule (corpus:"LT Y37 Cap Tests"/LT_C313_Worksheet_PageDCF_SetRange).
    [Test]
    procedure Worksheet_KeepsMain()
    var
        P: TestPage "NB LPO Worksheet";
    begin
        Initialize();
        P.OpenView();
        P.Filter.SetFilter("Doc No.", 'R1');
        Check(P.Caption(), 'NB LPO Worksheet - R1');
    end;

    // Review round 2 HIGH 1: OpenNew on a ListPart with SourceTableTemporary = true and no trigger keeps main's path.
    [Test]
    procedure OpenNew_SourceTableTemp_KeepsMain()
    var
        P: TestPage "NB LPO Temp Source Lines";
    begin
        Initialize();
        P.OpenNew();
        Check(P.Caption(), 'NB LPO Temp Source Lines');
    end;

    // Review round 2 HIGH 1: Page.Run(Id, TempRec) on a ListPart with SourceTableTemporary = true and no trigger keeps main's path.
    [Test]
    procedure Trap_PageRun_SourceTableTemp_KeepsMain()
    var
        TempLine: Record "NB LPO Line" temporary;
        P: TestPage "NB LPO Temp Source Lines";
    begin
        Initialize();
        TempLine."Doc No." := 'T1';
        TempLine."Line No." := 10000;
        TempLine.Insert();
        P.Trap();
        Page.Run(Page::"NB LPO Temp Source Lines", TempLine);
        Check(P.Caption(), 'NB LPO Temp Source Lines');
    end;

    // Review round 2 HIGH 1: Page.Run(Id, TempRow) on a ListPart over a TableType = Temporary table with no trigger keeps main's path.
    [Test]
    procedure Trap_PageRun_TableTypeTemp_KeepsMain()
    var
        TempRow: Record "NB LPO Temp Table";
        P: TestPage "NB LPO Temp Table Lines";
    begin
        Initialize();
        TempRow."Doc No." := 'T1';
        TempRow."Line No." := 10000;
        TempRow.Insert();
        P.Trap();
        Page.Run(Page::"NB LPO Temp Table Lines", TempRow);
        Check(P.Caption(), 'NB LPO Temp Table Lines');
    end;

    // Review round 2 HIGH 1: Page.Run(Id, TempRec) with a temporary Rec variable on a normal ListPart keeps main's path.
    [Test]
    procedure Trap_PageRun_TempRecArg_KeepsMain()
    var
        TempLine: Record "NB LPO Line" temporary;
        P: TestPage "NB LPO Lines";
    begin
        Initialize();
        TempLine."Doc No." := 'T1';
        TempLine."Line No." := 10000;
        TempLine.Insert();
        P.Trap();
        Page.Run(Page::"NB LPO Lines", TempLine);
        Check(P.Caption(), 'NB LPO Lines');
    end;

    local procedure Initialize()
    var
        Line: Record "NB LPO Line";
        DateKey: Record "NB LPO Date Key";
        CodeDcf: Record "NB LPO Code Dcf";
    begin
        Line.DeleteAll();
        DateKey.DeleteAll();
        CodeDcf.DeleteAll();
        Line."Doc No." := 'R1';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Line No." := 20000;
        Line.Insert();
        Line."Doc No." := 'R2';
        Line."Line No." := 10000;
        Line.Insert();
        DateKey."Posting Date" := DMY2Date(15, 1, 2026);
        DateKey.Insert();
        CodeDcf."No." := 'C1';
        CodeDcf.Name := 'NM1';
        CodeDcf.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('caption [%1], expected [%2]', Actual, Expected);
    end;
}
