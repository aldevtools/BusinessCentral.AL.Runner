// Neighbors of al-runner issue 10825: TestPart.Caption() of a part (pages/part_caption.rs). Each test changes one fact the
// cells of corpus PRs 2240 and 2243 keep fixed, and asserts the caption main reads there; it fails if the gate stops sending
// that shape down main's path. The two _Measured tests are cells of corpus PR 2243 and differ by design. The tests marked
// "review round 1" add the shapes of al-runner PR 10830's review.

table 70100 "NB PCN Row"
{
    DataClassification = SystemMetadata;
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

page 70101 "NB PCN Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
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

page 70102 "NB PCN Update Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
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
    actions
    {
        area(Processing)
        {
            action(DoUpdate)
            {
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
            action(SetCaption)
            {
                trigger OnAction()
                begin
                    CurrPage.Caption := 'NB PCN Later';
                end;
            }
        }
    }
}

page 70103 "NB PCN Init Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
    trigger OnInit()
    begin
        CurrPage.Caption := 'NB PCN Init Caption';
    end;
}

page 70104 "NB PCN Editable Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

page 70105 "NB PCN Set Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'NB PCN Set Caption';
    end;
}

page 70106 "NB PCN Card Info"
{
    PageType = Card;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
}

page 70107 "NB PCN Ext Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
}

pageextension 70108 "NB PCN Ext Info Ext" extends "NB PCN Ext Info"
{
    layout
    {
        addlast(Content)
        {
            field(NameExt; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 70109 "NB PCN Dce Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    DataCaptionExpression = 'X ' + Rec.Name;
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
}

page 70110 "NB PCN Dce Lines"
{
    PageType = ListPart;
    SourceTable = "NB PCN Row";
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
            }
        }
    }
}

page 70111 "NB PCN Empty Dce Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    DataCaptionExpression = Rec.Name;
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
}

page 70116 "NB PCN Dcf Lines"
{
    PageType = ListPart;
    SourceTable = "NB PCN Row";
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

page 70117 "NB PCN Range Lines"
{
    PageType = ListPart;
    SourceTable = "NB PCN Row";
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
    trigger OnOpenPage()
    begin
        Rec.SetRange(Name, 'First');
    end;
}

page 70118 "NB PCN Init Set Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
    trigger OnInit()
    begin
        CurrPage.Caption := 'NB PCN Init Caption';
    end;

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'NB PCN Open Caption';
    end;
}

page 70119 "NB PCN Trigger Lines"
{
    PageType = ListPart;
    SourceTable = "NB PCN Row";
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
    trigger OnAfterGetRecord()
    begin
    end;
}

page 70120 "NB PCN Range Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Name, 'First');
    end;
}

page 70121 "NB PCN Reads Info"
{
    PageType = CardPart;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
    trigger OnOpenPage()
    var
        T: Text;
    begin
        T := CurrPage.Caption;
        T := CurrPage.Caption;
        T := CurrPage.Caption;
    end;
}

page 70112 "NB PCN Host"
{
    PageType = Card;
    SourceTable = "NB PCN Row";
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
            part(Info; "NB PCN Info") { SubPageLink = "No." = field("No."); }
            part(Free; "NB PCN Info") { }
            part(Upd; "NB PCN Update Info") { SubPageLink = "No." = field("No."); }
            part(Init; "NB PCN Init Info") { SubPageLink = "No." = field("No."); }
            part(Edit; "NB PCN Editable Info") { SubPageLink = "No." = field("No."); }
            part(SetCap; "NB PCN Set Info") { SubPageLink = "No." = field("No."); }
            part(CardInfo; "NB PCN Card Info") { SubPageLink = "No." = field("No."); }
            part(Ext; "NB PCN Ext Info") { SubPageLink = "No." = field("No."); }
            part(Dce; "NB PCN Dce Info") { SubPageLink = "No." = field("No."); }
            part(DceLines; "NB PCN Dce Lines") { SubPageLink = "No." = field("No."); }
            part(EmptyDce; "NB PCN Empty Dce Info") { SubPageLink = "No." = field("No."); }
            part(DcfLines; "NB PCN Dcf Lines") { SubPageLink = "No." = field("No."); }
            part(RangeLines; "NB PCN Range Lines") { }
            part(InitSet; "NB PCN Init Set Info") { SubPageLink = "No." = field("No."); }
            part(TrigLines; "NB PCN Trigger Lines") { SubPageLink = "No." = field("No."); }
            part(RangeInfo; "NB PCN Range Info") { SubPageLink = "No." = field("No."); }
            part(ReadsInfo; "NB PCN Reads Info") { SubPageLink = "No." = field("No."); }
        }
    }
}

// A host of its own: a part linked by const or filter terms changes what a move and OpenNew of the host do.
page 70122 "NB PCN Link Host"
{
    PageType = Card;
    SourceTable = "NB PCN Row";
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
            part(ViewLines; "NB PCN Dcf Lines") { SubPageView = where(Name = const('First')); }
            part(ConstLines; "NB PCN Dcf Lines") { SubPageLink = Name = const('First'); }
            part(FilterLines; "NB PCN Dcf Lines") { SubPageLink = Name = filter('First'); }
            part(FieldFilterLines; "NB PCN Dcf Lines") { SubPageLink = Name = field(filter(Name)); }
        }
    }
}

page 70113 "NB PCN Worksheet Host"
{
    PageType = Worksheet;
    SourceTable = "NB PCN Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
            }
            part(Info; "NB PCN Info") { SubPageLink = "No." = field("No."); }
        }
    }
}

page 70115 "NB PCN Doc Host"
{
    PageType = Document;
    SourceTable = "NB PCN Row";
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
            part(Dce; "NB PCN Dce Info") { SubPageLink = "No." = field("No."); }
        }
    }
}

codeunit 70114 "NB PCN Tests"
{
    Subtype = Test;

    // Measured (corpus PR 2243 OpenEdit_Host_CardPart_Caption): the part's caption alone.
    [Test]
    procedure Base_Measured()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Info.Caption(), 'NB PCN Info');
    end;

    // Measured (corpus PR 2243 OpenEdit_Host_SetCaptionCardPart_Caption): CurrPage.Caption set in the part's OnOpenPage.
    [Test]
    procedure SetCaptionInOnOpenPage_Measured()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.SetCap.Caption(), 'NB PCN Set Info');
    end;

    // The host opened with OpenNew, and the part without a SubPageLink shows R1: no cell has a part on a row there.
    [Test]
    procedure OpenNewHost_UnlinkedPartOnRow()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenNew();
        Check(P.Free.Caption(), 'NB PCN Info - R1');
    end;

    // The host run by Page.Run under a PageHandler.
    [Test]
    [HandlerFunctions('HostPageHandler')]
    procedure PageHandlerHost()
    var
        Row: Record "NB PCN Row";
    begin
        Initialize();
        Row.Get('R1');
        Page.Run(Page::"NB PCN Host", Row);
        Check(Seen, 'NB PCN Info - R1');
    end;

    // A Worksheet host.
    [Test]
    procedure WorksheetHost()
    var
        P: TestPage "NB PCN Worksheet Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Info.Caption(), 'NB PCN Info - R1');
    end;

    // A Card page shown as a part.
    [Test]
    procedure CardPageAsPart()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.CardInfo.Caption(), 'NB PCN Card Info - R1');
    end;

    // The part on a new row.
    [Test]
    procedure PartOnNewRow()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Free.New();
        Check(P.Free.Caption(), 'New - NB PCN Info');
    end;

    // The part's row changed by the test.
    [Test]
    procedure PartRowChanged()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Info.Name.SetValue('Changed');
        Check(P.Info.Caption(), 'NB PCN Info - R1');
    end;

    // The part's own CurrPage.Update(false), from its action (al-runner issue 8430).
    [Test]
    procedure PartOwnUpdate()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Upd.DoUpdate.Invoke();
        Check(P.Upd.Caption(), 'NB PCN Update Info - R1');
    end;

    // CurrPage.Caption set by the part's action, after the open.
    [Test]
    procedure PartActionSetsCaption()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Upd.SetCaption.Invoke();
        Check(P.Upd.Caption(), 'NB PCN Later - R1');
    end;

    // CurrPage.Caption set in the part's OnInit.
    [Test]
    procedure PartOnInitSetsCaption()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Init.Caption(), 'NB PCN Init Caption - R1');
    end;

    // Another call of the part's code on its page: CurrPage.Editable(false) in OnOpenPage.
    [Test]
    procedure PartCodeCallsEditable()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Edit.Caption(), 'NB PCN Editable Info - R1');
    end;

    // A page extension of the part page.
    [Test]
    procedure PartPageExtension()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Ext.Caption(), 'NB PCN Ext Info - R1');
    end;

    // A DataCaptionExpression read after the host's Next().
    [Test]
    procedure DcePartAfterHostNext()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Next();
        Check(P.Dce.Caption(), 'NB PCN Dce Info - X Second');
    end;

    // A DataCaptionExpression of a part on a Document host: the cell's host is a Card.
    [Test]
    procedure DcePartOnDocumentHost()
    var
        P: TestPage "NB PCN Doc Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.Dce.Caption(), 'NB PCN Dce Info - X First');
    end;

    // A DataCaptionExpression on a ListPart.
    [Test]
    procedure DceListPart()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.DceLines.Caption(), 'X First');
    end;

    // A DataCaptionExpression whose value is empty: main refuses.
    [Test]
    procedure DcePartEmptyValue()
    var
        P: TestPage "NB PCN Host";
        Row: Record "NB PCN Row";
    begin
        Initialize();
        Row.Get('R1');
        Row.Name := '';
        Row.Modify();
        P.OpenEdit();
        Check(P.EmptyDce.Caption(), 'NB PCN Empty Dce Info');
    end;

    // A filter the test set on a ListPart whose DataCaptionFields names the filtered field (review round 1, HIGH 1): main
    // refuses it (al-runner issue 5593).
    [Test]
    procedure PartFilterOnDcfListPart()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.DcfLines.Filter.SetFilter(Name, 'First');
        Check(P.DcfLines.Caption(), 'NB PCN Dcf Lines - First');
    end;

    // A filter the part's OnOpenPage sets on its Rec, on a ListPart with DataCaptionFields (review round 1, MED 1): main
    // refuses it as well.
    [Test]
    procedure PartOnOpenPageSetsFilter()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.RangeLines.Caption(), 'NB PCN Range Lines - First');
    end;

    // CurrPage.Caption set in the part's OnInit and again in its OnOpenPage (review round 1, MED 2).
    [Test]
    procedure PartOnInitAndOnOpenPageSetCaption()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.InitSet.Caption(), 'NB PCN Open Caption - R1');
    end;

    // The test's own First() on a linked CardPart before the read (review round 1, LOW 1).
    [Test]
    procedure PartFirstBeforeCaption()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Info.First();
        Check(P.Info.Caption(), 'NB PCN Info - R1');
    end;

    // The test's own First() on the DataCaptionExpression part before the read (review round 1, LOW 1).
    [Test]
    procedure DcePartAfterPartFirst()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        P.Dce.First();
        Check(P.Dce.Caption(), 'NB PCN Dce Info - X First');
    end;

    // A ListPart with a trigger and no filter of its own (review round 2, LOW 1).
    [Test]
    procedure TriggerListPart()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.TrigLines.Caption(), 'NB PCN Trigger Lines');
    end;

    // A CardPart whose OnOpenPage sets a filter (review round 2, LOW 1).
    [Test]
    procedure CardPartOnOpenPageFilter()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.RangeInfo.Caption(), 'NB PCN Range Info - R1');
    end;

    // A SubPageView filter on the data caption field (review round 2, HIGH 2).
    [Test]
    procedure SubPageViewFilter()
    var
        P: TestPage "NB PCN Link Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.ViewLines.Caption(), 'NB PCN Dcf Lines - First');
    end;

    // A SubPageLink const() entry on the data caption field (review round 2, HIGH 2).
    [Test]
    procedure ConstLink()
    var
        P: TestPage "NB PCN Link Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.ConstLines.Caption(), 'NB PCN Dcf Lines - First');
    end;

    // A SubPageLink filter() entry on the data caption field (review round 2, HIGH 2).
    [Test]
    procedure FilterLink()
    var
        P: TestPage "NB PCN Link Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.FilterLines.Caption(), 'NB PCN Dcf Lines - First');
    end;

    // A SubPageLink field(filter()) entry on the data caption field (review round 2, HIGH 2).
    [Test]
    procedure FieldFilterLink()
    var
        P: TestPage "NB PCN Link Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.FieldFilterLines.Caption(), 'NB PCN Dcf Lines - First');
    end;

    // More value reads before the caption than any call list keeps (review round 2, HIGH 1): the measured answer.
    [Test]
    procedure ManyReads_Measured()
    var
        P: TestPage "NB PCN Host";
        I: Integer;
        V: Text;
    begin
        Initialize();
        P.OpenEdit();
        for I := 1 to 40 do
            V := P."No.".Value();
        Check(P.Info.Caption(), 'NB PCN Info');
    end;

    // The same before the DataCaptionExpression part's caption (review round 2, HIGH 1).
    [Test]
    procedure ManyReadsDce_Measured()
    var
        P: TestPage "NB PCN Host";
        I: Integer;
        V: Text;
    begin
        Initialize();
        P.OpenEdit();
        for I := 1 to 40 do
            V := P."No.".Value();
        Check(P.Dce.Caption(), 'X First');
    end;

    // The part's code reads CurrPage.Caption more often than code_calls keeps (same class as HIGH 1).
    [Test]
    procedure ManyCodeReads_Measured()
    var
        P: TestPage "NB PCN Host";
    begin
        Initialize();
        P.OpenEdit();
        Check(P.ReadsInfo.Caption(), 'NB PCN Reads Info');
    end;

    [PageHandler]
    procedure HostPageHandler(var P: TestPage "NB PCN Host")
    begin
        Seen := P.Info.Caption();
    end;

    local procedure Initialize()
    var
        Row: Record "NB PCN Row";
    begin
        Row.DeleteAll();
        Seen := '';
        Row."No." := 'R2';
        Row.Name := 'Second';
        Row.Insert();
        Row."No." := 'R1';
        Row.Name := 'First';
        Row.Insert();
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('caption: expected [%1] but was [%2]', Want, Got);
    end;

    var
        Seen: Text;
}
