// One test per neighbor shape of al-runner issue 10254 (assumption ext-validate-variable-control-after-property-reads, corpus
// probe pages/extensions/ModifyVariableControlPageTypes.al, ModifyVariableControl_AfterReads_*). Each expected log is the one BC gives without the read
// (corpus PR 1822); the refused shapes keep that expectation and run on neither binary.

// Editable() or Visible() of a control bound to a page variable before the SetValue: refused on main, served on the head.
codeunit 51010 "N10254 Served Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N10254 Log";

    local procedure Init(var Row: Record "N10254 Row"; WithRow: Boolean)
    begin
        Row.DeleteAll();
        if WithRow then begin
            Row."No." := 'ROW';
            Row.Insert();
            Row.SetRecFilter();
        end;
        Log.Take();
    end;

    local procedure CheckMonth(Shown: Text)
    begin
        if Shown <> 'Month' then
            Error('The control shows %1', Shown);
    end;

    local procedure Check(Read: Boolean)
    begin
        if not Read then
            Error('The read answered No');
    end;

    [Test]
    procedure ListPlus_EditableOfOther_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Note.Editable());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_VisibleOfOther_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Note.Visible());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_EditableAndVisibleOfSame_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.ViewBy.Editable());
        Check(P.ViewBy.Visible());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ReadsBetweenSets()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        P.ViewBy.SetValue(Enum::"N10254 Period"::Week);
        Log.Take();
        Check(P.Note.Editable());
        Check(P.Note.Visible());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ReadsThenTextSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.ViewBy.Editable());
        Check(P.ViewBy.Visible());
        P.Note.SetValue('first');
        Log.Expect('ext.before.Note(first);ext.after.Note(first);');
        P.Close();
    end;

    [Test]
    procedure List_ReadsThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 List";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.ViewBy.Editable());
        Check(P.ViewBy.Visible());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    [HandlerFunctions('ReadsThenSetModalHandler')]
    procedure ListPlus_ModalHandlerRunModalWithRecord_ReadsThenSet()
    var
        Row: Record "N10254 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N10254 ListPlus", Row);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
    end;

    [ModalPageHandler]
    procedure ReadsThenSetModalHandler(var P: TestPage "N10254 ListPlus")
    begin
        Log.Take();
        Check(P.Note.Editable());
        Check(P.Note.Visible());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        CheckMonth(P.ViewBy.Value());
    end;

    [Test]
    procedure ListPlus_VisibleOfControlWithVisibleVariable_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        if P.Shown.Visible() then Error('Shown');
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_EditableOfLockedControl_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        if P.Locked.Editable() then Error('Locked is editable');
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    // Visible = false on the page: the control is not on the TestPage (TestFieldNotFound).
    [Test]
    procedure ListPlus_VisibleOfHiddenControl_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
        Answer: Boolean;
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        asserterror Answer := P.Hidden.Visible();
        if GetLastErrorCode() <> 'TestFieldNotFound' then
            Error('The read failed with %1', GetLastErrorCode());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;
}

// The reads the probe does not measure before the SetValue: refused on main and on the head.
codeunit 51011 "N10254 R Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N10254 Log";

    local procedure Init(var Row: Record "N10254 Row"; WithRow: Boolean)
    begin
        Row.DeleteAll();
        if WithRow then begin
            Row."No." := 'ROW';
            Row.Insert();
            Row.SetRecFilter();
        end;
        Log.Take();
    end;

    local procedure CheckMonth(Shown: Text)
    begin
        if Shown <> 'Month' then
            Error('The control shows %1', Shown);
    end;

    local procedure Check(Read: Boolean)
    begin
        if not Read then
            Error('The read answered No');
    end;

    [Test]
    procedure ListPlus_EnabledOfOther_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Note.Enabled());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_CaptionOfOther_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        if P.Note.Caption() = '' then Error('No caption');
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_HideValueOfOther_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        if P.Note.HideValue() then Error('Hidden');
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_PageEditable_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Editable());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_EditableOfRecField_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P."No.".Editable());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_VisibleOfAction_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.Refresh.Visible());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_EditableOfExtensionControl_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P.ExtFlag.Editable());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    // Visible() of a control whose Visible is set fails as BC measures (corpus PR 1917:
    // ModifyVariableControl_AfterReads_Props_VisibleFalseOnPage); Editable() of it is not measured.
    [Test]
    procedure ListPlus_EditableOfHiddenControl_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
        Answer: Boolean;
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        asserterror Answer := P.Hidden.Editable();
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure List_VisibleOfRepeaterRecField_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 List";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        Check(P."No.".Visible());
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;
}

// Shapes main already answers: the same on the head.
codeunit 51012 "N10254 Same Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N10254 Log";

    local procedure Init(var Row: Record "N10254 Row"; WithRow: Boolean)
    begin
        Row.DeleteAll();
        if WithRow then begin
            Row."No." := 'ROW';
            Row.Insert();
            Row.SetRecFilter();
        end;
        Log.Take();
    end;

    local procedure CheckMonth(Shown: Text)
    begin
        if Shown <> 'Month' then
            Error('The control shows %1', Shown);
    end;

    local procedure Check(Read: Boolean)
    begin
        if not Read then
            Error('The read answered No');
    end;

    [Test]
    procedure ListPlus_ValueOfOther_ThenSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        if P.Note.Value() <> '' then Error('Note holds a value');
        P.ViewBy.SetValue(Enum::"N10254 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_ReadsWithoutSet()
    var
        Row: Record "N10254 Row";
        P: TestPage "N10254 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Check(P.Note.Editable());
        Check(P.ViewBy.Visible());
        Log.Expect('');
        P.Close();
    end;
}
