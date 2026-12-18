// Neighbors of al-runner issue 10821: the page a denied TestPage.New() names (pages/new_denied_caption.rs). One test per fact
// the gate reads. A test named _NamesCaption states the value the probes measured for its shape (corpus PRs 2236 and 2237) and
// is served through the assumption new-denied-names-caption. A test named _KeepsName states main's answer, the page object
// name, for a shape no cell measures (or, for the CardPart, the value the probe measured): the head keeps it.

table 50100 "NB Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 50101 "NB Card"
{
    PageType = Card;
    SourceTable = "NB Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 50102 "NB Host"
{
    PageType = Card;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
            }
            part(Info; "NB Info Part")
            {
                SubPageLink = "No." = field("No.");
            }
            part(CardAsPart; "NB Card")
            {
                SubPageLink = "No." = field("No.");
            }
        }
    }
}

page 50103 "NB Info Part"
{
    PageType = CardPart;
    SourceTable = "NB Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Name; Rec.Name) { }
        }
    }
}

page 50104 "NB Ext Card"
{
    PageType = Card;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

pageextension 50105 "NB Ext Card Ext" extends "NB Ext Card"
{
    InsertAllowed = false;
    DeleteAllowed = false;
}

page 50106 "NB Dce List"
{
    PageType = List;
    SourceTable = "NB Row";
    InsertAllowed = false;
    DataCaptionExpression = 'X ' + Rec.Name;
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

page 50111 "NB Dcf List"
{
    PageType = List;
    SourceTable = "NB Row";
    InsertAllowed = false;
    DataCaptionFields = Name;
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

page 50107 "NB Dialog"
{
    PageType = StandardDialog;
    SourceTable = "NB Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Name; Rec.Name) { }
        }
    }
}

page 50108 "NB NoSrc Card"
{
    PageType = Card;
    InsertAllowed = false;
    Caption = 'NB NoSrc Other';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Shown; ShownText) { }
            }
        }
    }

    var
        ShownText: Text;
}

codeunit 50109 "NB Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "NB Assert";
        HandlerText: Text;

    // Served: a Card on R1 the test opened with OpenEdit (corpus PR 2236, OpenEdit_Card_TwoRows_New).
    [Test]
    procedure Card_OpenEdit_R1_NamesCaption()
    var
        P: TestPage "NB Card";
    begin
        Initialize();
        P.OpenEdit();
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Card - R1, Id = 50101.', GetLastErrorText());
    end;

    // The caption is the page name (no row): main's answer, a clean pass on both binaries.
    [Test]
    procedure Card_Empty_KeepsName()
    var
        P: TestPage "NB Card";
        Row: Record "NB Row";
    begin
        Initialize();
        Row.DeleteAll();
        P.OpenEdit();
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Card, Id = 50101.', GetLastErrorText());
    end;

    // A row the test changed before New(): no cell measures it.
    [Test]
    procedure Card_ChangedRow_KeepsName()
    var
        P: TestPage "NB Card";
    begin
        Initialize();
        P.OpenEdit();
        P.Name.SetValue('Typed');
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Card, Id = 50101.', GetLastErrorText());
    end;

    // A CardPart of a Card: BC names the page name (corpus PR 2237, OpenEdit_Host_CardPart_New); the runner's caption of a
    // CardPart on a row adds the key, so the part keeps main's answer.
    [Test]
    procedure CardPart_OfCard_KeepsName()
    var
        P: TestPage "NB Host";
    begin
        Initialize();
        P.OpenEdit();
        asserterror P.Info.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Info Part, Id = 50103.', GetLastErrorText());
    end;

    // A Card page shown as a part of a Card: no cell measures a part of that page type.
    [Test]
    procedure CardPageAsPart_KeepsName()
    var
        P: TestPage "NB Host";
    begin
        Initialize();
        P.OpenEdit();
        asserterror P.CardAsPart.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Card, Id = 50101.', GetLastErrorText());
    end;

    // A Page variable's SetRecord and Run caught by Trap: not a measured route.
    [Test]
    procedure PageVariableRun_Trap_KeepsName()
    var
        P: TestPage "NB Card";
        Card: Page "NB Card";
        Row: Record "NB Row";
    begin
        Initialize();
        Row.Get('R2');
        P.Trap();
        Card.SetRecord(Row);
        Card.Run();
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Card, Id = 50101.', GetLastErrorText());
    end;

    // The static Page.Run(Id, Rec) answered by a PageHandler: not a measured route.
    [Test]
    [HandlerFunctions('NbCardPageHandler')]
    procedure PageHandlerRun_KeepsName()
    var
        Row: Record "NB Row";
    begin
        Initialize();
        Row.Get('R2');
        Page.Run(Page::"NB Card", Row);
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Card, Id = 50101.', HandlerText);
    end;

    // A page extension that sets InsertAllowed = false and another property: the measured one sets nothing else.
    [Test]
    procedure ExtWithOtherProperty_KeepsName()
    var
        P: TestPage "NB Ext Card";
    begin
        Initialize();
        P.OpenEdit();
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Ext Card, Id = 50104.', GetLastErrorText());
    end;

    // A List with a DataCaptionExpression filtered to R2: the expression is measured on a Card only.
    [Test]
    procedure DceList_Filtered_KeepsName()
    var
        P: TestPage "NB Dce List";
    begin
        Initialize();
        P.OpenEdit();
        P.Filter.SetFilter("No.", 'R2');
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Dce List, Id = 50106.', GetLastErrorText());
    end;

    // A List with the page's DataCaptionFields on a Text field, filtered to one value: a measured shape whose caption the
    // runner cannot read (a filter on a data caption field of a type no cell pins), so it keeps main's answer.
    [Test]
    procedure DcfList_TextFilter_CaptionRefused_KeepsName()
    var
        P: TestPage "NB Dcf List";
    begin
        Initialize();
        P.OpenEdit();
        P.Filter.SetFilter(Name, 'Second');
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Dcf List, Id = 50111.', GetLastErrorText());
    end;

    // A StandardDialog on R1: not a measured page type.
    [Test]
    procedure StandardDialog_R1_KeepsName()
    var
        P: TestPage "NB Dialog";
    begin
        Initialize();
        P.OpenEdit();
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Dialog, Id = 50107.', GetLastErrorText());
    end;

    // New() on the new row OpenNew started (main opens the Card on a new row; al-runner issue 10776 measures that open):
    // no cell measures a new row.
    [Test]
    procedure Card_OpenNew_ThenNew_KeepsName()
    var
        P: TestPage "NB Card";
    begin
        Initialize();
        P.OpenNew();
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB Card, Id = 50101.', GetLastErrorText());
    end;

    // A page without a source table whose Caption property is not its name: no cell measures it (the pinned pages without a
    // source table have their name as caption).
    [Test]
    procedure NoSourceCaptionCard_KeepsName()
    var
        P: TestPage "NB NoSrc Card";
    begin
        Initialize();
        P.OpenEdit();
        asserterror P.New();
        Assert.AreEqual('New method failed because Insert is not allowed. Page = NB NoSrc Card, Id = 50108.', GetLastErrorText());
    end;

    [PageHandler]
    procedure NbCardPageHandler(var P: TestPage "NB Card")
    begin
        asserterror P.New();
        HandlerText := GetLastErrorText();
    end;

    local procedure Initialize()
    var
        Row: Record "NB Row";
    begin
        Row.DeleteAll();
        HandlerText := '';
        Row."No." := 'R2';
        Row.Name := 'Second';
        Row.Insert();
        Row."No." := 'R1';
        Row.Name := 'First';
        Row.Insert();
    end;
}

codeunit 50110 "NB Assert"
{
    procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected [%1] but was [%2]', Expected, Actual);
    end;
}
