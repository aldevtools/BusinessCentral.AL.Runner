// Neighbors of the ReportPreview open (assumption report-preview-open-layout-format-error, open corpus PR 1913,
// testpage/ReportPreviewOpen.al): the measured opens and one changed fact per test.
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


// A Card with the measured page as a part (corpus F:477).
page 70109 "NB RP Host Card"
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
            part(Preview; "NB RP Preview") { ApplicationArea = All; }
        }
    }
}

// The same host as a List.
page 70111 "NB RP Host List"
{
    PageType = List;
    SourceTable = "NB RP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Preview; "NB RP Preview") { ApplicationArea = All; }
        }
    }
}

// The Card host with an OnOpenPage trigger.
page 70112 "NB RP Host Card Trigger"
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
            part(Preview; "NB RP Preview") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := true;
    end;

    var
        Opened: Boolean;
}

// The report with the measured page's id (corpus F:518).
report 70101 "NB RP Same Id Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB RP Row") { }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Options) { }
            }
        }
    }
}

// A report with another id.
report 70113 "NB RP Other Id Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB RP Row") { }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Options) { }
            }
        }
    }
}

codeunit 70110 "NB RP Tests"
{
    Subtype = Test;

    [Test]
    procedure Pinned_OpenEdit()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenEdit();
        Pg.Close();
#endif
    end;

    [Test]
    procedure OpenView()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenView();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenView();
        Pg.Close();
#endif
    end;

    [Test]
    procedure OpenNew()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenNew();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenNew();
        Pg.Close();
#endif
    end;

    [Test]
    procedure OpenEdit_WithTrigger()
    var
        Pg: TestPage "NB RP Preview Trigger";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenEdit();
        Pg.Close();
#endif
    end;

    [Test]
    procedure OpenEdit_NoSource()
    var
        Pg: TestPage "NB RP Preview No Source";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenEdit();
        Pg.Close();
#endif
    end;

    [Test]
    procedure OpenEdit_Extended()
    var
        Pg: TestPage "NB RP Preview Extended";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenEdit();
        Pg.Close();
#endif
    end;

    [Test]
    procedure OpenEdit_Subscribed()
    var
        Pg: TestPage "NB RP Preview Subscribed";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenEdit();
        Pg.Close();
#endif
    end;

    [Test]
    procedure Trap_PageRun()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Rows(1);
        Pg.Trap();
#if BC27PLUS and not BC29PLUS
        asserterror Page.Run(Page::"NB RP Preview");
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Page.Run(Page::"NB RP Preview");
        Pg.Close();
#endif
    end;

    [Test]
    procedure HostCard_OpenEdit()
    var
        Pg: TestPage "NB RP Host Card";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
#else
        Pg.OpenEdit();
        Pg.Close();
#endif
    end;

    // After the raised open the TestPage is not open (corpus F:2281, F:2308).
    [Test]
    procedure AfterRaise_Close()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        asserterror Pg.Close();
        Assert('The TestPage is not open.', GetLastErrorText());
#else
        Pg.OpenEdit();
        Pg.Close();
#endif
    end;

    [Test]
    procedure AfterRaise_FieldRead()
    var
        Pg: TestPage "NB RP Preview";
    begin
        Rows(1);
#if BC27PLUS and not BC29PLUS
        asserterror Pg.OpenEdit();
        asserterror Assert('', Pg.Name.Value());
        Assert('The TestPage is not open.', GetLastErrorText());
#else
        Pg.OpenEdit();
        Assert('Name1', Pg.Name.Value());
        Pg.Close();
#endif
    end;

    // Another page type of the same shape opens (corpus F:1768).
    [Test]
    procedure Card_OpenEdit()
    var
        Pg: TestPage "NB RP Card";
    begin
        Rows(1);
        Pg.OpenEdit();
        Pg.Close();
    end;

    // Not measured: main's result.
    [Test]
    procedure Trap_PageRun_WithTrigger()
    var
        Pg: TestPage "NB RP Preview Trigger";
    begin
        Rows(1);
        Pg.Trap();
        Page.Run(Page::"NB RP Preview Trigger");
        Pg.Close();
    end;

    // Not measured: main's result.
    [Test]
    procedure Trap_PageRun_WithRecord()
    var
        Pg: TestPage "NB RP Preview";
        Row: Record "NB RP Row";
    begin
        Rows(1);
        Row.FindFirst();
        Pg.Trap();
        Page.Run(Page::"NB RP Preview", Row);
        Pg.Close();
    end;

    // Not measured: main's result.
    [Test]
    procedure HostList_OpenEdit()
    var
        Pg: TestPage "NB RP Host List";
    begin
        Rows(1);
        Pg.OpenEdit();
        Pg.Close();
    end;

    // Not measured: main's result.
    [Test]
    procedure HostCardTrigger_OpenEdit()
    var
        Pg: TestPage "NB RP Host Card Trigger";
    begin
        Rows(1);
        Pg.OpenEdit();
        Pg.Close();
    end;

    local procedure Assert(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Rows(N: Integer)
    var
        Row: Record "NB RP Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to N do begin
            Row.Init();
            Row."No." := I;
            Row.Name := 'Name' + Format(I);
            Row.Insert();
        end;
        Commit();
    end;
}

codeunit 70114 "NB RP RunModal Tests"
{
    Subtype = Test;

    var
        Calls: Integer;

    // A ReportPreview page's RunModal is a request page (corpus F:2486).
    [Test]
    procedure RunModal_NoHandler()
    begin
        Rows(1);
        asserterror Page.RunModal(Page::"NB RP Preview");
        Assert('Unhandled UI: RequestPage 70101', GetLastErrorText());
        Assert('MissingUIHandler', GetLastErrorCode());
    end;

    // corpus F:2500.
    [Test]
    [HandlerFunctions('SameIdHandler')]
    procedure RunModal_SameIdHandler()
    var
        Result: Action;
    begin
        Rows(1);
        Calls := 0;
#if BC27PLUS and not BC29PLUS
        asserterror Page.RunModal(Page::"NB RP Preview");
        Assert('The identifier ''ReportLayoutFormat'' could not be found.', GetLastErrorText());
        Assert('Expression', GetLastErrorCode());
        Assert('0', Format(Calls));
#else
        Result := Page.RunModal(Page::"NB RP Preview");
        Assert('Cancel', Format(Result));
        Assert('1', Format(Calls));
#endif
    end;

    // corpus F:2530.
    [Test]
    [HandlerFunctions('OtherIdHandler')]
    procedure RunModal_OtherIdHandler()
    begin
        Rows(1);
        Calls := 0;
        asserterror Page.RunModal(Page::"NB RP Preview");
        Assert('Unhandled UI: RequestPage 70101', GetLastErrorText());
        Assert('0', Format(Calls));
        Report.RunModal(Report::"NB RP Other Id Report");
    end;

    // The handler reads its TestRequestPage: served on 27 and 28 (it does not run), main's result on 29.
    [Test]
    [HandlerFunctions('ReadingHandler')]
    procedure RunModal_ReadingHandler()
    begin
        Rows(1);
        asserterror Page.RunModal(Page::"NB RP Preview");
    end;

    // Not measured: main's result.
    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure RunModal_ModalPageHandler()
    begin
        Rows(1);
        Page.RunModal(Page::"NB RP Preview");
    end;

    // Not measured: main's result.
    [Test]
    procedure RunModal_WithRecord()
    var
        Row: Record "NB RP Row";
    begin
        Rows(1);
        Row.FindFirst();
        asserterror Page.RunModal(Page::"NB RP Preview", Row);
    end;

    // Not measured: main's result.
    [Test]
    procedure RunModal_PageVariable()
    var
        P: Page "NB RP Preview";
    begin
        Rows(1);
        asserterror P.RunModal();
    end;

    // Not measured: main's result.
    [Test]
    procedure RunModal_TriggerPage()
    begin
        Rows(1);
        asserterror Page.RunModal(Page::"NB RP Preview Trigger");
    end;

    [RequestPageHandler]
    procedure SameIdHandler(var RequestPage: TestRequestPage "NB RP Same Id Report")
    begin
        Calls += 1;
    end;

    [RequestPageHandler]
    procedure OtherIdHandler(var RequestPage: TestRequestPage "NB RP Other Id Report")
    begin
        Calls += 1;
    end;

    [RequestPageHandler]
    procedure ReadingHandler(var RequestPage: TestRequestPage "NB RP Same Id Report")
    begin
        RequestPage.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ModalHandler(var Pg: TestPage "NB RP Preview")
    begin
        Calls += 1;
    end;

    local procedure Assert(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Rows(N: Integer)
    var
        Row: Record "NB RP Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to N do begin
            Row.Init();
            Row."No." := I;
            Row.Name := 'Name' + Format(I);
            Row.Insert();
        end;
        Commit();
    end;
}
