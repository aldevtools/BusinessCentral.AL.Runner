// The extending app, as another app extends Base Application's load pages: the host gets modify(ViewBy) with an OnAfterValidate,
// modify(ViewAs) with an Editable, a plain ListPart and a ListPart with the load lines' facts (each `Visible = Flag`), an action
// with `Visible` from a Boolean that the extension sets, an OnOpenPage and an OnAfterGetRecord that exit while Flag is false; the
// load lines get modify(Available) with `Visible = not Flag` and two added columns with `Visible = Flag`, one bound to an
// extension variable and one to a field of Rec. The extensions read Flag in OnOpenPage from "N10470 Way": false, true in the
// FlagTrue tests.
//
// N10470 Served Tests: the reads of corpus PR 2039 (pages/extensions/ModifyVariableControlLoadPartReads.al), refused on main and
// served on the head; each asserts that the read, the SetValue and the close run no trigger of the parts. N10470 Refused Tests:
// the neighbors that differ in one fact the probe does not measure, refused on both. N10470 Same Tests: shapes main already
// answers.
page 51100 "N10470 Chart"
{
    PageType = ListPart;
    SourceTable = "N10470 Line";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }
}

page 51101 "N10470 Coded Chart"
{
    Caption = 'Coded Chart';
    DeleteAllowed = false;
    Editable = false;
    InsertAllowed = false;
    LinksAllowed = false;
    PageType = ListPart;
    SaveValues = true;
    SourceTable = "N10470 Line";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field(Capacity; Rec.Capacity) { ApplicationArea = All; Caption = 'Capacity'; ToolTip = 'The capacity.'; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillLines();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

// A ListPart with only part of the load lines' triggers: OnAfterGetRecord.
page 51102 "N10470 Half Coded Chart"
{
    PageType = ListPart;
    SourceTable = "N10470 Line";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Capacity; Rec.Capacity) { ApplicationArea = All; } }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

pageextension 51103 "N10470 ListPlus Ext" extends "N10470 ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
                if Flag and (ViewBy <> ViewBy::Day) then
                    UpdateParts();
            end;
        }
        modify(ViewAs)
        {
            Editable = not Flag;
        }
        addlast(Content)
        {
            part(Chart; "N10470 Chart") { ApplicationArea = All; Visible = Flag; }
            part(CodedChart; "N10470 Coded Chart") { ApplicationArea = All; Caption = 'Coded chart'; Visible = Flag; }
            part(HalfCodedChart; "N10470 Half Coded Chart") { ApplicationArea = All; Visible = Flag; }
        }
    }

    actions
    {
        addlast(Processing)
        {
            action(PreviousSet)
            {
                ApplicationArea = All;
                Visible = PreviousFound;
                Enabled = PreviousFound;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Flag := Way.ExtensionsWay();
        if not Flag then
            exit;
    end;

    trigger OnAfterGetRecord()
    begin
        if not Flag then
            exit;
        UpdateParts();
    end;

    local procedure UpdateParts()
    begin
        PreviousFound := true;
    end;

    var
        Log: Codeunit "N10470 Log";
        Way: Codeunit "N10470 Way";
        Flag: Boolean;
        PreviousFound: Boolean;
}

pageextension 51104 "N10470 Lines Ext" extends "N10470 Lines"
{
    layout
    {
        modify(Available)
        {
            Visible = not Flag;
        }
        addafter(Capacity)
        {
            field(ExtQty; ExtQty) { ApplicationArea = All; Caption = 'Ext Qty.'; DecimalPlaces = 0 : 5; ToolTip = 'Qty.'; Visible = Flag; }
            field(ExtLoad; Rec.Load) { ApplicationArea = All; Caption = 'Ext Load'; ToolTip = 'Load.'; Visible = Flag; }
        }
    }

    trigger OnOpenPage()
    begin
        Log.AddPart('linesext.OnOpenPage');
        Flag := Way.ExtensionsWay();
    end;

    trigger OnAfterGetRecord()
    begin
        if not Flag then
            exit;
        ExtQty := Rec.Capacity;
    end;

    var
        Log: Codeunit "N10470 Log";
        Way: Codeunit "N10470 Way";
        Flag: Boolean;
        ExtQty: Decimal;
}

pageextension 51105 "N10470 Other ListPlus Ext" extends "N10470 Other ListPlus"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
            end;
        }
        addlast(Content)
        {
            // The plain ListPart of corpus PR 2006 from a third app, neither the host's nor this extension's.
            part(ThirdChart; "N10470 Third Chart") { ApplicationArea = All; Visible = Flag; }
        }
    }

    var
        Log: Codeunit "N10470 Log";
        Flag: Boolean;
}

pageextension 51106 "N10470 Other Ext Lines Ext" extends "N10470 Other Ext Lines"
{
    layout
    {
        modify(Capacity) { Visible = not Flag; }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Flag: Boolean;
}

// The two extensions of "N10470 Two Ext Lines", each as the measured extension of the lines.
pageextension 51112 "N10470 Two Ext Lines Ext A" extends "N10470 Two Ext Lines"
{
    layout
    {
        modify(Capacity) { Visible = not Flag; }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Flag: Boolean;
}

// The second one, with the measured extension's triggers only.
pageextension 51113 "N10470 Two Ext Lines Ext B" extends "N10470 Two Ext Lines"
{
    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Flag: Boolean;
}

// The measured extension of the lines, with an added column that has a trigger (OnDrillDown).
pageextension 51114 "N10470 Trigger Col Lines Ext" extends "N10470 Trigger Col Lines"
{
    layout
    {
        modify(Capacity) { Visible = not Flag; }
        addafter(Capacity)
        {
            field(ExtQty; ExtQty)
            {
                ApplicationArea = All;
                Visible = Flag;

                trigger OnDrillDown()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Flag: Boolean;
        ExtQty: Decimal;
}

// The measured extension of the lines, with an added column whose Visible is a literal.
pageextension 51115 "N10470 Literal Col Lines Ext" extends "N10470 Literal Col Lines"
{
    layout
    {
        modify(Capacity) { Visible = not Flag; }
        addafter(Capacity)
        {
            field(ExtQty; ExtQty) { ApplicationArea = All; Visible = false; }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Flag: Boolean;
        ExtQty: Decimal;
}

// A ListPlus host in this app, over the load lines of the pages' app: the lines are of another app than the host's.
page 51116 "N10470 Own Host"
{
    PageType = ListPlus;
    SourceTable = "N10470 Row";

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('page.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
            }
            part(Lines; "N10470 Bare Lines") { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "N10470 Log";

    protected var
        ViewBy: Enum "N10470 Period";
}

pageextension 51117 "N10470 Own Host Ext" extends "N10470 Own Host"
{
    layout
    {
        modify(ViewBy)
        {
            trigger OnAfterValidate()
            begin
                Log.Add('ext.after.ViewBy(' + Format(ViewBy) + ')');
            end;
        }
    }

    var
        Log: Codeunit "N10470 Log";
}

// Whether the pages are opened the extensions' way (their Flag), as the probe's codeunit 78836 "PAG ModVarLP Way": the tests set
// it, false unless a FlagTrue test.
codeunit 51111 "N10470 Way"
{
    SingleInstance = true;

    var
        Way: Boolean;

    procedure SetExtensionsWay(NewWay: Boolean)
    begin
        Way := NewWay;
    end;

    procedure ExtensionsWay(): Boolean
    begin
        exit(Way);
    end;
}

codeunit 51107 "N10470 Check"
{
    var
        Log: Codeunit "N10470 Log";
        Way: Codeunit "N10470 Way";

    procedure Row()
    var
        R: Record "N10470 Row";
    begin
        Log.Take();
        Log.TakePart();
        Way.SetExtensionsWay(false);
        R."No." := 'ROW';
        if R.Insert() then;
    end;

    // After the open: the triggers the open ran are not the read's.
    procedure Opened()
    begin
        Log.Take();
        Log.TakePart();
    end;

    procedure Answer(Value: Boolean): Text
    begin
        if Value then
            exit('true;');
        exit('false;');
    end;

    // The read's answer, then that the read ran no trigger of the parts and that the SetValue runs the page's OnValidate and then
    // the extension's OnAfterValidate.
    procedure Expect(Read: Text; Expected: Text)
    var
        AtRead: Text;
    begin
        AtRead := Log.TakePart();
        if Read <> Expected then
            Error('read: %1, expected %2', Read, Expected);
        if AtRead <> '' then
            Error('the read ran %1', AtRead);
    end;

    // The SetValue runs the page's OnValidate and the extension's OnAfterValidate, and no trigger of the parts (`parts at set month`
    // is empty in every cell of the probe).
    procedure ExpectSet(Value: Text)
    var
        Steps: Text;
        AtSet: Text;
    begin
        Steps := Log.Take();
        AtSet := Log.TakePart();
        if Steps <> 'page.ViewBy(Month);ext.after.ViewBy(Month);' then
            Error('set: %1', Steps);
        if Value <> 'Month' then
            Error('value: %1', Value);
        if AtSet <> '' then
            Error('the SetValue ran %1', AtSet);
    end;

    // The close runs no trigger (`close` and `parts at close` are empty in every cell of the probe).
    procedure Closed()
    var
        AtClose: Text;
    begin
        AtClose := Log.Take() + Log.TakePart();
        if AtClose <> '' then
            Error('the close ran %1', AtClose);
    end;
}

codeunit 51108 "N10470 Served Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Check: Codeunit "N10470 Check";
        FlagTrue: Boolean;

    [Test]
    procedure LinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure ModifiedColumnVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.Available.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure AddedVariableColumnVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.ExtQty.Visible()), 'false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure AddedFieldColumnVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.ExtLoad.Visible()), 'false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure LinesVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure HiddenPlainListPartVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Chart.Visible()), 'false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure HiddenCodedListPartVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.CodedChart.Visible()), 'false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure BareLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // The extensions' Flag true (ModifyVariableControl_AfterLoadPartReads_FlagTrue_OpenEdit_AllReads without the actions' Visible()
    // at the open): ViewAs is not editable, the modified column is hidden, the added columns and the extension's ListParts are
    // shown; the SetValue's OnAfterValidate shows the action.
    [Test]
    procedure FlagTrue_AllReads_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
        Way: Codeunit "N10470 Way";
    begin
        Check.Row();
        Way.SetExtensionsWay(true);
        P.OpenEdit();
        Check.Opened();
        Check.Expect(
          Check.Answer(P.ViewAs.Editable()) + Check.Answer(P.Lines.Capacity.Visible()) + Check.Answer(P.Lines.Available.Visible()) +
          Check.Answer(P.Lines.ExtQty.Visible()) + Check.Answer(P.Lines.ExtLoad.Visible()) + Check.Answer(P.Lines.Visible()) +
          Check.Answer(P.Chart.Visible()) + Check.Answer(P.CodedChart.Visible()),
          'false;true;false;true;true;true;true;true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        if not P.PreviousSet.Visible() then
            Error('PreviousSet is not visible');
        P.Close();
        Check.Closed();
    end;

    // The reported handler's reads under Page.RunModal with a filtered record, then the SetValue and the action's Visible().
    [Test]
    [HandlerFunctions('ReportedSequenceHandler')]
    procedure ModalHandler_ReportedSequence()
    begin
        RunReportedSequence(false);
    end;

    // The same with the extensions' Flag true (ModifyVariableControl_AfterLoadPartReads_FlagTrue_ReportedSequence_SetViewAs without
    // the SetValue of ViewAs).
    [Test]
    [HandlerFunctions('ReportedSequenceHandler')]
    procedure FlagTrue_ReportedSequence()
    begin
        RunReportedSequence(true);
    end;

    local procedure RunReportedSequence(ExtensionsWay: Boolean)
    var
        R: Record "N10470 Row";
        Way: Codeunit "N10470 Way";
    begin
        Check.Row();
        Way.SetExtensionsWay(ExtensionsWay);
        FlagTrue := ExtensionsWay;
        R.SetRange("No.", 'ROW');
        Page.RunModal(Page::"N10470 ListPlus", R);
        Check.Closed();
    end;

    [ModalPageHandler]
    procedure ReportedSequenceHandler(var P: TestPage "N10470 ListPlus")
    begin
        Check.Opened();
        if P.ViewAs.Value() <> 'Day' then
            Error('ViewAs: %1', P.ViewAs.Value());
        if P.ViewAs.Editable() = FlagTrue then
            Error('ViewAs editable: %1', P.ViewAs.Editable());
        if FlagTrue then
            Check.Expect(
              Check.Answer(P.Lines.ExtQty.Visible()) + Check.Answer(P.Lines.ExtLoad.Visible()) +
              Check.Answer(P.Lines.Available.Visible()) + Check.Answer(P.Chart.Visible()),
              'true;true;false;true;')
        else
            Check.Expect(
              Check.Answer(P.Lines.ExtQty.Visible()) + Check.Answer(P.Lines.ExtLoad.Visible()) +
              Check.Answer(P.Lines.Available.Visible()) + Check.Answer(P.Chart.Visible()),
              'false;false;true;false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        if P.PreviousSet.Visible() <> FlagTrue then
            Error('PreviousSet visible: %1', P.PreviousSet.Visible());
        P.OK().Invoke();
    end;
}

codeunit 51109 "N10470 Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Check: Codeunit "N10470 Check";

    [Test]
    procedure LinesColumnEnabled_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.Capacity.Enabled()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure CodedListPartColumnVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.CodedChart.Capacity.Visible()), 'false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure HalfCodedListPartVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.HalfCodedChart.Visible()), 'false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure CurrRecLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.CurrRecLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure EditableLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.EditableLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure SameAppExtendedLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.SameAppLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure OtherExtensionTriggerLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.OtherExtLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure LinkedLinesVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.LinkedLines.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    [Test]
    procedure OpenNew_LinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenNew();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;
    // Lines with a second page extension.
    [Test]
    procedure TwoExtensionsLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.TwoExtLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // Lines whose extension adds a column with a trigger.
    [Test]
    procedure TriggerAddedColumnLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.TriggerColLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // Lines whose extension adds a column with a literal Visible.
    [Test]
    procedure LiteralAddedColumnLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.LiteralColLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // A column of the lines with one property more: Style.
    [Test]
    procedure StyleLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.StyleLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // The lines' repeater without ShowCaption = false.
    [Test]
    procedure CaptionRepeaterLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.CaptionLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // Lines with an action.
    [Test]
    procedure ActionLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.ActionLines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // An extension's ListPart whose page is in a third app.
    [Test]
    procedure ThirdAppListPartVisible_ThenSet()
    var
        P: TestPage "N10470 Other ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.ThirdChart.Visible()), 'false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // Lines of another app than the host's.
    [Test]
    procedure OtherAppHostLinesColumnVisible_ThenSet()
    var
        P: TestPage "N10470 Own Host";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.Lines.Capacity.Visible()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;
}

codeunit 51110 "N10470 Same Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Check: Codeunit "N10470 Check";

    // The SetValue with no part read before it: main serves it already (corpus PR 1822).
    [Test]
    procedure NoPartRead_Set()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;

    // A read of the host's own variable-bound control (corpus PR 1917): main serves it already.
    [Test]
    procedure ViewAsEditable_ThenSet()
    var
        P: TestPage "N10470 ListPlus";
    begin
        Check.Row();
        P.OpenEdit();
        Check.Opened();
        Check.Expect(Check.Answer(P.ViewAs.Editable()), 'true;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        P.Close();
        Check.Closed();
    end;
}
