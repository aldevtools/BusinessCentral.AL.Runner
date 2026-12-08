// The extending app, as another app extends Base Application's load pages: the host gets modify(ViewBy) with an OnAfterValidate,
// modify(ViewAs) with an Editable, a plain ListPart and a ListPart with the load lines' facts (each `Visible = Flag`), an action
// with `Visible` from a Boolean and an OnOpenPage that exits; the load lines get modify(Available) with `Visible = not Flag` and two added columns with
// `Visible = Flag`, one bound to an extension variable and one to a field of Rec. Flag is false.
//
// N10470 Served Tests: the reads of corpus PR 2039 (pages/extensions/ModifyVariableControlLoadPartReads.al), refused on main and
// served on the head. N10470 Refused Tests: the neighbors that differ in one fact the probe does not measure, refused on both.
// N10470 Same Tests: shapes main already answers.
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
                    PreviousFound := true;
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
        if not Flag then
            exit;
    end;

    var
        Log: Codeunit "N10470 Log";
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
    end;

    trigger OnAfterGetRecord()
    begin
        if not Flag then
            exit;
        ExtQty := Rec.Capacity;
    end;

    var
        Log: Codeunit "N10470 Log";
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
    }

    var
        Log: Codeunit "N10470 Log";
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

codeunit 51107 "N10470 Check"
{
    var
        Log: Codeunit "N10470 Log";

    procedure Row()
    var
        R: Record "N10470 Row";
    begin
        Log.Take();
        Log.TakePart();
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

    procedure ExpectSet(Value: Text)
    var
        Steps: Text;
    begin
        Steps := Log.Take();
        if Steps <> 'page.ViewBy(Month);ext.after.ViewBy(Month);' then
            Error('set: %1', Steps);
        if Value <> 'Month' then
            Error('value: %1', Value);
    end;
}

codeunit 51108 "N10470 Served Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Check: Codeunit "N10470 Check";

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
    end;

    // The reported handler's reads under Page.RunModal with a filtered record, then the SetValue and the action's Visible().
    [Test]
    [HandlerFunctions('ReportedSequenceHandler')]
    procedure ModalHandler_ReportedSequence()
    var
        R: Record "N10470 Row";
    begin
        Check.Row();
        R.SetRange("No.", 'ROW');
        Page.RunModal(Page::"N10470 ListPlus", R);
    end;

    [ModalPageHandler]
    procedure ReportedSequenceHandler(var P: TestPage "N10470 ListPlus")
    begin
        Check.Opened();
        if P.ViewAs.Value() <> 'Day' then
            Error('ViewAs: %1', P.ViewAs.Value());
        if not P.ViewAs.Editable() then
            Error('ViewAs is not editable');
        Check.Expect(
          Check.Answer(P.Lines.ExtQty.Visible()) + Check.Answer(P.Lines.ExtLoad.Visible()) +
          Check.Answer(P.Lines.Available.Visible()) + Check.Answer(P.Chart.Visible()),
          'false;false;true;false;');
        P.ViewBy.SetValue(Enum::"N10470 Period"::Month);
        Check.ExpectSet(P.ViewBy.Value());
        if P.PreviousSet.Visible() then
            Error('PreviousSet is visible');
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
    end;
}
