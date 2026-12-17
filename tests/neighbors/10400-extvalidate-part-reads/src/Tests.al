// One test per neighbor shape of al-runner issue 10400 (assumption ext-validate-variable-control-after-part-reads, corpus
// probe pages/extensions/ModifyVariableControlPartReads.al, ModifyVariableControl_AfterPartReads_*). Each expected log is the
// one BC gives without the read (corpus PR 1822); the refused shapes keep that expectation and run on neither binary.

// Visible() or Editable() of a part, or of a column of the page's own ListPart, before the SetValue: refused on main, served on
// the head.
codeunit 51041 "N10400 Served Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N10400 Log";

    local procedure Init(var Row: Record "N10400 Row"; WithRow: Boolean)
    var
        Line: Record "N10400 Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        if WithRow then begin
            Row."No." := 'ROW';
            Row.Insert();
            Row.SetRecFilter();
        end;
        Line."Line No." := 1;
        Line.Capacity := 8;
        Line.Insert();
        Log.Take();
    end;

    local procedure CheckMonth(Shown: Text)
    begin
        if Shown <> 'Month' then
            Error('The control shows %1', Shown);
    end;

    local procedure Check(Read: Boolean; Want: Boolean)
    begin
        if Read <> Want then
            Error('The read answered %1', Read);
    end;

    [Test]
    procedure ListPlus_ColumnVisible_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Lines.Capacity.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_PartVisible_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Lines.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_HiddenExtensionPartVisible_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.ExtCard.Visible(), false);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_PartAndColumnEditable_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Lines.Editable(), true);
        Check(P.Lines.Capacity.Editable(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_OpenView_PartAndColumnEditable_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenView();
        Log.Take();
        Check(P.Lines.Editable(), false);
        Check(P.Lines.Capacity.Editable(), false);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ReadsBetweenSets()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        P.ViewBy.SetValue(Enum::"N10400 Period"::Week);
        Log.Expect('page.ViewBy(Week);ext.after.ViewBy(Week);');
        Check(P.Lines.Capacity.Visible(), true);
        Check(P.ExtCard.Visible(), false);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    [HandlerFunctions('ReportedSequenceHandler')]
    procedure ListPlus_ModalHandler_ReportedSequence()
    var
        Row: Record "N10400 Row";
        Dummy: Integer;
    begin
        Init(Row, true);
        Page.RunModal(Page::"N10400 ListPlus", Row);
        Log.Expect('page.ViewAs(Week);page.ViewBy(Month);ext.after.ViewBy(Month);');
    end;

    [ModalPageHandler]
    procedure ReportedSequenceHandler(var P: TestPage "N10400 ListPlus")
    begin
        Log.Take();
        if P.ViewAs.Value() <> 'Day' then
            Error('ViewAs shows %1', P.ViewAs.Value());
        Check(P.ViewAs.Editable(), true);
        P.ViewAs.SetValue(Enum::"N10400 Period"::Week);
        Check(P.Lines.Capacity.Visible(), true);
        Check(P.ExtCard.Visible(), false);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        CheckMonth(P.ViewBy.Value());
    end;
}

// Part reads the probe does not measure: refused on main and on the head (the SetValue after them is not served).
codeunit 51042 "N10400 Refused Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N10400 Log";

    local procedure Init(var Row: Record "N10400 Row"; WithRow: Boolean)
    var
        Line: Record "N10400 Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        if WithRow then begin
            Row."No." := 'ROW';
            Row.Insert();
            Row.SetRecFilter();
        end;
        Line."Line No." := 1;
        Line.Capacity := 8;
        Line.Insert();
        Log.Take();
    end;

    local procedure CheckMonth(Shown: Text)
    begin
        if Shown <> 'Month' then
            Error('The control shows %1', Shown);
    end;

    local procedure Check(Read: Boolean; Want: Boolean)
    begin
        if Read <> Want then
            Error('The read answered %1', Read);
    end;

    [Test]
    procedure ListPlus_ColumnEnabled_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Lines.Capacity.Enabled(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ColumnValue_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        if P.Lines.Capacity.Value() = '' then Error('no value');
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ColumnOfPartWithCode_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Coded.Capacity.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_LinkedPartVisible_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Linked.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ColumnOfTemporaryTablePart_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.TempLines.Capacity.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ColumnOfExtensionListPart_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.ExtLines.Capacity.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ExtensionListPartVisible_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.ExtLines.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_OpenNew_PartVisible_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenNew();
        Log.Take();
        Check(P.Lines.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure List_ColumnVisible_ThenSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 List";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Lines.Capacity.Visible(), true);
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;
}

// Shapes main already answers: they do not differ.
codeunit 51043 "N10400 Same Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N10400 Log";

    local procedure Init(var Row: Record "N10400 Row"; WithRow: Boolean)
    var
        Line: Record "N10400 Line";
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        if WithRow then begin
            Row."No." := 'ROW';
            Row.Insert();
            Row.SetRecFilter();
        end;
        Line."Line No." := 1;
        Line.Capacity := 8;
        Line.Insert();
        Log.Take();
    end;

    local procedure CheckMonth(Shown: Text)
    begin
        if Shown <> 'Month' then
            Error('The control shows %1', Shown);
    end;

    local procedure Check(Read: Boolean; Want: Boolean)
    begin
        if Read <> Want then
            Error('The read answered %1', Read);
    end;

    [Test]
    procedure ListPlus_SetWithoutRead()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        
        P.ViewBy.SetValue(Enum::"N10400 Period"::Month);
        Log.Expect('page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_PartReadsWithoutSet()
    var
        Row: Record "N10400 Row";
        P: TestPage "N10400 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Check(P.Lines.Capacity.Visible(), true);
        Check(P.ExtCard.Visible(), false);
        P.Close();
    end;
}
