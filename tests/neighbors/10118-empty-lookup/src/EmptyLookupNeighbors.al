// Neighbors of al-runner issue 10118: a lookup page opened over an empty view stamps and validates the key filters
// (corpus PR 1873, empty_view_open.rs). Each test changes one fact of the served cells. Every test expects the trace of
// the served cell (Open, the key validation, New, AGCR, the handler on no row), so a test that keeps main's landing fails
// on main and head alike with the same trace.

table 79560 "NB ELK Hdr"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB ELK List";
    fields
    {
        field(1; "Doc Type"; Option)
        {
            OptionMembers = Quote,"Order";
            DataClassification = SystemMetadata;
        }
        field(3; "No."; Code[20])
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NB ELK Log";
            begin
                Log.Add('V(' + "No." + ')');
                if Log.FailNo() then
                    Error('NB ELK No. validate %1', "No.");
            end;
        }
        field(4; "Group Code"; Code[20]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Doc Type", "No.") { Clustered = true; }
    }
}

table 79561 "NB ELK Int"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Entry No."; Integer)
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NB ELK Log";
            begin
                Log.Add('V(' + Format("Entry No.") + ')');
            end;
        }
        field(2; "No."; Code[20]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 79562 "NB ELK Ext Hdr"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc Type"; Option)
        {
            OptionMembers = Quote,"Order";
            DataClassification = SystemMetadata;
        }
        field(3; "No."; Code[20])
        {
            DataClassification = SystemMetadata;
            trigger OnValidate()
            var
                Log: Codeunit "NB ELK Log";
            begin
                Log.Add('V(' + "No." + ')');
            end;
        }
    }
    keys
    {
        key(PK; "Doc Type", "No.") { Clustered = true; }
    }
}

tableextension 79563 "NB ELK Ext Hdr Ext" extends "NB ELK Ext Hdr"
{
    fields
    {
        modify("No.")
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB ELK Log";
            begin
                Log.Add('XV(' + Rec."No." + ')');
            end;
        }
    }
}

codeunit 79560 "NB ELK Log"
{
    SingleInstance = true;
    var
        Trace: Text;
        FailNoOn: Boolean;

    procedure Add(Line: Text)
    begin
        if Trace <> '' then
            Trace += ';';
        Trace += Line;
    end;

    procedure Take(): Text
    var
        T: Text;
    begin
        T := Trace;
        Trace := '';
        exit(T);
    end;

    procedure Reset()
    begin
        Trace := '';
        FailNoOn := false;
    end;

    procedure SetFailNo(On: Boolean)
    begin
        FailNoOn := On;
    end;

    procedure FailNo(): Boolean
    begin
        exit(FailNoOn);
    end;
}

page 79560 "NB ELK List"
{
    PageType = List;
    SourceTable = "NB ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

page 79561 "NB ELK Int List"
{
    PageType = List;
    SourceTable = "NB ELK Int";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Format(Rec."Entry No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Format(Rec."Entry No.") + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

page 79562 "NB ELK ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

page 79563 "NB ELK View List"
{
    PageType = List;
    SourceTable = "NB ELK Hdr";
    SourceTableView = sorting("Doc Type", "No.") order(descending);
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

page 79564 "NB ELK Find List"
{
    PageType = List;
    SourceTable = "NB ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

page 79565 "NB ELK Card"
{
    PageType = Card;
    SourceTable = "NB ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

page 79566 "NB ELK Ext List"
{
    PageType = List;
    SourceTable = "NB ELK Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

pageextension 79567 "NB ELK Ext List Ext" extends "NB ELK Ext List"
{
}

page 79568 "NB ELK TExt List"
{
    PageType = List;
    SourceTable = "NB ELK Ext Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Log.Add('Open');
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('New(' + Rec."No." + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        Log: Codeunit "NB ELK Log";
}

codeunit 79561 "NB ELK Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB ELK Log";

    local procedure Start(WithRow: Boolean)
    var
        Hdr: Record "NB ELK Hdr";
        IntRec: Record "NB ELK Int";
        ExtHdr: Record "NB ELK Ext Hdr";
    begin
        Hdr.DeleteAll();
        IntRec.DeleteAll();
        ExtHdr.DeleteAll();
        if WithRow then begin
            Hdr."Doc Type" := Hdr."Doc Type"::Order;
            Hdr."No." := 'ORD-001';
            Hdr.Insert(false);
        end;
        Log.Reset();
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    // The served cell itself: Page.RunModal(0, Rec) of a read-only List over an empty table.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Served_RunModal0_EmptyTable()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // The served cell: a Page variable's LookupMode over an empty table.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Served_VariableLookup_EmptyTable()
    var
        Hdr: Record "NB ELK Hdr";
        P: Page "NB ELK List";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // The regression shape (pages/run-modal/Y68LookupGetRecord.al:446): a Page variable's LookupMode over a table that has
    // rows, filtered to none, then GetRecord. Only Page.RunModal(0, Rec) was measured over such a table.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure VariableLookup_TableWithRows_GetRecord()
    var
        Hdr: Record "NB ELK Hdr";
        Cur: Record "NB ELK Hdr";
        P: Page "NB ELK List";
    begin
        Start(true);
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add('cur=' + Cur."No.");
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No);cur=ORD-X');
    end;

    // The served cell: Page.RunModal(Id, Rec) over an empty table.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Served_RunModalId_EmptyTable()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK List", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // Page.RunModal(Id, Rec) over a table that has rows, filtered to none: served (corpus PR 1882 RunModalId_Hidden_*).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModalId_TableWithRows()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(true);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK List", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // An Integer key field (the probe's keys are Option and Code).
    [Test]
    [HandlerFunctions('IntListCancel')]
    procedure IntegerKey_RunModalId()
    var
        IntRec: Record "NB ELK Int";
    begin
        Start(false);
        IntRec.SetRange("Entry No.", 7);
        if Page.RunModal(Page::"NB ELK Int List", IntRec) = Action::LookupOK then;
        Check('Open;V(7);New(7);AGCR(7);H(,first=No)');
    end;

    // A key filter in filter group 3 (the probe measured groups 0 and 2).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure FilterGroup3_RunModal0()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.FilterGroup(3);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.FilterGroup(0);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // MarkedOnly on the handed record.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure MarkedOnly_RunModal0()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        Hdr.MarkedOnly(true);
        if Page.RunModal(0, Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // A page extension on the lookup page.
    [Test]
    [HandlerFunctions('ExtListCancel')]
    procedure PageExtension_RunModalId()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK Ext List", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // A table extension trigger on the key field.
    [Test]
    [HandlerFunctions('TExtListCancel')]
    procedure TableExtensionValidate_RunModalId()
    var
        ExtHdr: Record "NB ELK Ext Hdr";
    begin
        Start(false);
        ExtHdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK TExt List", ExtHdr) = Action::LookupOK then;
        Check('Open;XV(ORD-X);V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // A ListPlus page in lookup mode.
    [Test]
    [HandlerFunctions('ListPlusCancel')]
    procedure ListPlus_RunModalId()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK ListPlus", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // A page with SourceTableView.
    [Test]
    [HandlerFunctions('ViewListCancel')]
    procedure SourceTableView_RunModalId()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK View List", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // A page with OnFindRecord.
    [Test]
    [HandlerFunctions('FindListCancel')]
    procedure OnFindRecord_RunModalId()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK Find List", Hdr) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // Page.RunModal(Id, Rec, FieldNo).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RunModalFieldNo()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Hdr.SetRange("No.", 'ORD-X');
        if Page.RunModal(Page::"NB ELK List", Hdr, Hdr.FieldNo("No.")) = Action::LookupOK then;
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No)');
    end;

    // The statement form on a Card whose key validation errors: refused (what BC does is not measured).
    [Test]
    [HandlerFunctions('CardOK')]
    procedure StatementCard_ValidateError()
    var
        Hdr: Record "NB ELK Hdr";
    begin
        Start(false);
        Log.SetFailNo(true);
        Hdr.SetRange("No.", 'ORD-X');
        Page.RunModal(Page::"NB ELK Card", Hdr);
        Check('Open;V(ORD-X)');
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NB ELK List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure IntListCancel(var P: TestPage "NB ELK Int List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ListPlusCancel(var P: TestPage "NB ELK ListPlus")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ViewListCancel(var P: TestPage "NB ELK View List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure FindListCancel(var P: TestPage "NB ELK Find List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ExtListCancel(var P: TestPage "NB ELK Ext List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure TExtListCancel(var P: TestPage "NB ELK TExt List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CardOK(var P: TestPage "NB ELK Card")
    begin
        Log.Add('H(' + P."No.".Value() + ')');
        P.OK().Invoke();
    end;
}

// Its own codeunit: the head refuses this test, and a refusal flags the tests that run after it in the same codeunit.
codeunit 79562 "NB ELK GetRecord Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB ELK Log";

    // GetRecord after the served cell over an empty table: not measured (corpus PR 1873 reads no GetRecord). Main hands back
    // the key filter values, the rule pinned over a table with rows (pages/run-modal/Y68LookupGetRecord.al:446).
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Served_VariableLookup_EmptyTable_GetRecord()
    var
        Hdr: Record "NB ELK Hdr";
        Cur: Record "NB ELK Hdr";
        P: Page "NB ELK List";
    begin
        Hdr.DeleteAll();
        Log.Reset();
        Hdr.SetRange("No.", 'ORD-X');
        P.SetTableView(Hdr);
        P.LookupMode(true);
        P.RunModal();
        P.GetRecord(Cur);
        Log.Add('cur=' + Cur."No.");
        Check('Open;V(ORD-X);New(ORD-X);AGCR(ORD-X);H(,first=No);cur=ORD-X');
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "NB ELK List")
    begin
        Log.Add('H(' + P."No.".Value() + ',first=' + Format(P.First()) + ')');
        P.Cancel().Invoke();
    end;
}
