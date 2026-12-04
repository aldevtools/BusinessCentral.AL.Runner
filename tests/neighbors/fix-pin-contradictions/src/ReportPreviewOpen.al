// Neighbors of the ReportPreview open on BC 27 and 28 (corpus PR 1538, not yet pinned: testpage/GetFieldByControlId.al:2648-2652, page 97741):
// the measured shape (OpenEdit of a ReportPreview page with a source table and no code), one fact changed per test.
table 70100 "NB RP Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The measured page's shape.
page 70101 "NB RP Preview"
{
    PageType = ReportPreview;
    SourceTable = "NB RP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

// The same page with an OnOpenPage trigger.
page 70102 "NB RP Preview Trigger"
{
    PageType = ReportPreview;
    SourceTable = "NB RP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := true;
    end;

    var
        Opened: Boolean;
}

// The same page without a source table.
page 70103 "NB RP Preview No Source"
{
    PageType = ReportPreview;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; NameText) { ApplicationArea = All; }
            }
        }
    }

    var
        NameText: Text;
}

// The same page, extended.
page 70104 "NB RP Preview Extended"
{
    PageType = ReportPreview;
    SourceTable = "NB RP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 70105 "NB RP Preview Ext" extends "NB RP Preview Extended"
{
    layout
    {
        addlast(General)
        {
            field(No; Rec."No.") { ApplicationArea = All; }
        }
    }
}

// The same page, with a subscriber of its OnOpenPageEvent.
page 70106 "NB RP Preview Subscribed"
{
    PageType = ReportPreview;
    SourceTable = "NB RP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 70107 "NB RP Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB RP Preview Subscribed", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen()
    begin
    end;
}

// A Card of the same shape: another page type keeps main's open.
page 70108 "NB RP Card"
{
    PageType = Card;
    SourceTable = "NB RP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 70110 "NB RP Tests"
{
    Subtype = Test;

    // The pinned shape: on BC 27 and 28 the open raises the pinned text; on BC 29 it opens.
    [Test]
    procedure Pinned_OpenEdit()
    var
        Pg: TestPage "NB RP Preview";
    begin
        if not TryOpenEdit(Pg) then
            if GetLastErrorText() <> 'The identifier ''ReportLayoutFormat'' could not be found.' then
                Error('other error: %1', GetLastErrorText());
    end;

    [Test]
    procedure OpenView()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Pg.OpenView();
        Pg.Close();
    end;

    [Test]
    procedure OpenNew()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Pg.OpenNew();
        Pg.Close();
    end;

    [Test]
    procedure OpenEdit_WithTrigger()
    var
        Pg: TestPage "NB RP Preview Trigger";
    begin
        Pg.OpenEdit();
        Pg.Close();
    end;

    [Test]
    procedure OpenEdit_NoSource()
    var
        Pg: TestPage "NB RP Preview No Source";
    begin
        Pg.OpenEdit();
        Pg.Close();
    end;

    [Test]
    procedure OpenEdit_Extended()
    var
        Pg: TestPage "NB RP Preview Extended";
    begin
        Pg.OpenEdit();
        Pg.Close();
    end;

    [Test]
    procedure OpenEdit_Subscribed()
    var
        Pg: TestPage "NB RP Preview Subscribed";
    begin
        Pg.OpenEdit();
        Pg.Close();
    end;

    [Test]
    procedure Trap_PageRun()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Pg.Trap();
        Page.Run(Page::"NB RP Preview");
        Pg.Close();
    end;

    [Test]
    procedure Card_OpenEdit()
    var
        Pg: TestPage "NB RP Card";
    begin
        Pg.OpenEdit();
        Pg.Close();
    end;

    // The measured shape, then the code of the error: not measured. Last, so its refusal marks no later test.
    [Test]
    procedure Pinned_OpenEdit_ErrorCode()
    var
        Pg: TestPage "NB RP Preview";
    begin
        if not TryOpenEdit(Pg) then
            if GetLastErrorCode() = '' then
                Error('no code');
    end;

    [TryFunction]
    local procedure TryOpenEdit(var Pg: TestPage "NB RP Preview")
    begin
        Pg.OpenEdit();
        Pg.Close();
    end;
}
