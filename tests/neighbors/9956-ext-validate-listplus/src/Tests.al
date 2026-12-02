// One test per neighbor shape of al-runner issue 9956 (assumption ext-validate-variable-control-page-types, corpus PR 1822,
// pages/extensions/ModifyVariableControlPageTypes.al). Each expected log is the one the probe measured on BC for its cell;
// the refused shapes keep that expectation and run on neither binary.

// Served through the assumption: refused on main.
codeunit 50940 "N9956 Served Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure ListPlus_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_OpenEdit_WithoutOwnTrigger()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.Note.SetValue('first');
        Log.Expect('low.before.Note(first);high.before.Note(first);low.after.Note(first);high.after.Note(first);');
        P.Close();
    end;

    [Test]
    procedure ListPlus_OpenView()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 ListPlus";
    begin
        Init(Row, true);
        P.OpenView();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_OpenNew()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 ListPlus";
    begin
        Init(Row, true);
        P.OpenNew();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure ListPlus_OpenEditNoRow()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 ListPlus";
    begin
        Init(Row, true);
        Row.DeleteAll();
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        P.Close();
    end;

    [Test]
    procedure ListPlus_TrapRunWithRecord()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 ListPlus";
    begin
        Init(Row, true);
        P.Trap();
        Page.Run(Page::"N9956 ListPlus", Row);
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        P.Close();
    end;

    [Test]
    [HandlerFunctions('ListPlusPageHandler')]
    procedure ListPlus_PageHandlerRunWithRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.Run(Page::"N9956 ListPlus", Row);
    end;

    [Test]
    [HandlerFunctions('ListPlusModalHandler')]
    procedure ListPlus_ModalHandlerRunModalWithRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N9956 ListPlus", Row);
    end;

    [Test]
    [HandlerFunctions('ListPlusModalHandler')]
    procedure ListPlus_ModalHandlerRunModalWithoutRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N9956 ListPlus");
    end;

    [Test]
    [HandlerFunctions('XAppListPlusModalHandler')]
    procedure XAppListPlus_ModalHandlerRunModalWithRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N9956 XA ListPlus", Row);
    end;

    [Test]
    procedure XAppListPlus_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 XA ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('xa.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure List_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 List";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure Document_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Document";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure Worksheet_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Worksheet";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure Navigate_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Navigate";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure Confirm_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Confirm";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    procedure Dialog_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Dialog";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    [HandlerFunctions('CardModalHandler')]
    procedure Card_ModalHandlerRunModalWithRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N9956 Card", Row);
    end;

    [PageHandler]
    procedure ListPlusPageHandler(var P: TestPage "N9956 ListPlus")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;

    [ModalPageHandler]
    procedure ListPlusModalHandler(var P: TestPage "N9956 ListPlus")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;

    [ModalPageHandler]
    procedure XAppListPlusModalHandler(var P: TestPage "N9956 XA ListPlus")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('xa.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;

    [ModalPageHandler]
    procedure CardModalHandler(var P: TestPage "N9956 Card")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;
}

// The pinned cells (W2ExtModify.al, ModifyVariableControlOnDialog.al): the same on both binaries, without the assumption.
codeunit 50941 "N9956 Pinned Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure Card_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Card";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    [HandlerFunctions('CardPageHandler')]
    procedure Card_PageHandlerRunWithRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.Run(Page::"N9956 Card", Row);
    end;

    [Test]
    procedure BareDialog_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Bare Dialog";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;

    [Test]
    [HandlerFunctions('BareDialogModalHandler')]
    procedure BareDialog_ModalHandlerRunModal()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N9956 Bare Dialog");
    end;

    [PageHandler]
    procedure CardPageHandler(var P: TestPage "N9956 Card")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;

    [ModalPageHandler]
    procedure BareDialogModalHandler(var P: TestPage "N9956 Bare Dialog")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;
}

// A ListPlus page without a source table.
codeunit 50950 "N9956 R Bare ListPlus"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure BareListPlus_OpenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Bare ListPlus";
    begin
        Init(Row, true);
        P.OpenEdit();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;
}

// A List opened with OpenView.
codeunit 50951 "N9956 R List View"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure List_OpenView()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 List";
    begin
        Init(Row, true);
        P.OpenView();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;
}

// A List opened with OpenNew.
codeunit 50952 "N9956 R List New"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure List_OpenNew()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 List";
    begin
        Init(Row, true);
        P.OpenNew();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;
}

// A List run modally under a ModalPageHandler.
codeunit 50953 "N9956 R List Modal"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    [HandlerFunctions('ListModalHandler')]
    procedure List_ModalHandlerRunModalWithRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N9956 List", Row);
    end;

    [ModalPageHandler]
    procedure ListModalHandler(var P: TestPage "N9956 List")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;
}

// A ListPlus page run by a RunModal whose result is used (lookup mode).
codeunit 50954 "N9956 R ListPlus Lookup"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    [HandlerFunctions('ListPlusModalHandler')]
    procedure ListPlus_RunModalResultUsed()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        if Page.RunModal(Page::"N9956 ListPlus", Row) = Action::LookupOK then;
    end;

    [ModalPageHandler]
    procedure ListPlusModalHandler(var P: TestPage "N9956 ListPlus")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;
}

// A ListPlus page run modally through a Page variable.
codeunit 50955 "N9956 R ListPlus Variable"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    [HandlerFunctions('ListPlusModalHandler')]
    procedure ListPlus_PageVariableRunModal()
    var
        Row: Record "N9956 Row";
        LP: Page "N9956 ListPlus";
    begin
        Init(Row, true);
        LP.SetRecord(Row);
        LP.RunModal();
    end;

    [ModalPageHandler]
    procedure ListPlusModalHandler(var P: TestPage "N9956 ListPlus")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;
}

// A ListPlus page whose mode the Edit action switched after the open.
codeunit 50956 "N9956 R ListPlus Switch"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure ListPlus_OpenViewThenEdit()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 ListPlus";
    begin
        Init(Row, true);
        P.OpenView();
        P.Edit().Invoke();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('low.before.ViewBy(Month);page.ViewBy(Month);low.after.ViewBy(Month);high.after.ViewBy(Month);');
        P.Close();
    end;
}

// The control on a ListPart, set through its host.
codeunit 50957 "N9956 R Part"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure Part_OnACard_OpenEdit()
    var
        Row: Record "N9956 Row";
        H: TestPage "N9956 Host";
    begin
        Init(Row, true);
        H.OpenEdit();
        Log.Take();
        H.Part.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        H.Close();
    end;
}

// A Card run by Page.RunModal(Id) without a record.
codeunit 50958 "N9956 R Card Modal"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    [HandlerFunctions('CardModalHandler')]
    procedure Card_ModalHandlerRunModalWithoutRecord()
    var
        Row: Record "N9956 Row";
    begin
        Init(Row, true);
        Page.RunModal(Page::"N9956 Card");
    end;

    [ModalPageHandler]
    procedure CardModalHandler(var P: TestPage "N9956 Card")
    begin
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
    end;
}

// A Document opened with OpenView.
codeunit 50959 "N9956 R Document View"
{
    Subtype = Test;

    var
        Log: Codeunit "N9956 Log";

    local procedure Init(var Row: Record "N9956 Row"; WithRow: Boolean)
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

    [Test]
    procedure Document_OpenView()
    var
        Row: Record "N9956 Row";
        P: TestPage "N9956 Document";
    begin
        Init(Row, true);
        P.OpenView();
        Log.Take();
        P.ViewBy.SetValue(Enum::"N9956 Period"::Month);
        Log.Expect('ext.before.ViewBy(Month);page.ViewBy(Month);ext.after.ViewBy(Month);');
        CheckMonth(P.ViewBy.Value());
        P.Close();
    end;
}
