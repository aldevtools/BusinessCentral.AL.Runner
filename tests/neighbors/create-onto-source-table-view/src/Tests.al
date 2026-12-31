codeunit 54712 "N11 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Trace: Codeunit "N11 Trace";
        OutsideTok: Label 'Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''', Locked = true;

    // Keep first: asserterror rolls the uncommitted new row back here, which the cells of corpus PR 3140 do not measure.
    [Test]
    procedure Card_Link_SetValueOutside_UnderAssertError()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardLink.Invoke();
        Target."No.".SetValue('N1');
        asserterror Target.Name.SetValue('typed');
        Target.Close();
    end;

    [Test]
    procedure DocumentWithPart_Link_RowInsideTheView()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Document";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.DocumentLink.Invoke();
        Target."No.".SetValue('N1');
        Target.Name.SetValue('typed');
        Target.Close();
        Same(Stored('N1'), 'Second,C2,typed');
    end;

    [Test]
    procedure DocumentWithPart_View_RowOutsideTheView()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Document";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.DocumentView.Invoke();
        Target."No.".SetValue('N1');
        asserterror Target.Name.SetValue('typed');
        Same(GetLastErrorText(), OutsideTok);
    end;

    [Test]
    procedure DocumentWithoutView_RunPageView_OnOpenPage()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Document None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.DocumentNoneView.Invoke();
        Same(Trace.Take(), 'open ;');
    end;

    [Test]
    procedure Card_Link_SetValueOutside_CloseStoresTheValue()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardLink.Invoke();
        Target."No.".SetValue('N1');
        if TryCardName(Target, 'typed') then
            Error('no error');
        Same(GetLastErrorText(), OutsideTok);
        Same(Target.Name.Value(), 'typed');
        Target.Close();
        Same(Stored('N1'), 'Second,,typed');
    end;

    [Test]
    procedure Card_Link_SetValueOutside_ThenAnotherSetValue()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardLink.Invoke();
        Target."No.".SetValue('N1');
        if TryCardName(Target, 'typed') then
            Error('no error');
        Target.Name.SetValue('again');
    end;

    [Test]
    procedure Card_Link_SetValueOutside_FieldWithOnValidate()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardLink.Invoke();
        Target."No.".SetValue('N1');
        asserterror Target.Checked.SetValue('typed');
    end;

    [Test]
    procedure Card_Link_ActivateOutside()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardLink.Invoke();
        Target."No.".SetValue('N1');
        asserterror Target.Name.Activate();
    end;

    [Test]
    procedure Card_LinkConst()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardLinkConst.Invoke();
        Same(Target.Name.Value(), '');
    end;

    [Test]
    procedure Card_ViewWithSorting()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardViewSorted.Invoke();
        Same(Target.Name.Value(), '');
    end;

    [Test]
    procedure CardWithoutView_RunPageView_OnOpenPage()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardNoneView.Invoke();
        // BC answers 'open view;' (corpus PR 3140, RunPageModeCreate_CardNone_View): main's answer until the pin.
        Same(Trace.Take(), 'open ;');
    end;

    [Test]
    procedure CardWithoutView_RunPageViewWithSorting_OnOpenPage()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardNoneViewSorted.Invoke();
        Same(Trace.Take(), 'open ;');
    end;

    [Test]
    procedure CardWithoutView_RunPageViewEdit_OnOpenPage()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.CardNoneViewEdit.Invoke();
        Same(Trace.Take(), 'open ;');
    end;

    [Test]
    procedure ListWithoutView_Link_SetValueOutside_CloseStoresTheValue()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 List None";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.ListNoneLink.Invoke();
        Target."No.".SetValue('N1');
        if TryListName(Target) then
            Error('no error');
        Same(GetLastErrorText(), OutsideTok);
        Target.Close();
        Same(Stored('N1'), 'First,,typed');
    end;

    [Test]
    procedure List_NotOpenedByCreate_SetValueOutside()
    var
        Target: TestPage "N11 List None";
    begin
        Reset();
        Target.OpenNew();
        Target.Filter.SetFilter(Cust, 'C2');
        Target.New();
        Target."No.".SetValue('N1');
        if TryListName(Target) then
            Error('no error');
        Same(GetLastErrorText(), OutsideTok);
        Same(Target.Name.Value(), 'typed');
    end;

    [Test]
    procedure Worksheet_Link()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Worksheet";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.WorksheetLink.Invoke();
        Same(Target.Name.Value(), '');
    end;

    [Test]
    procedure Card_Link_GetPositionInOnOpenPage()
    var
        Launcher: TestPage "N11 Launcher";
        Target: TestPage "N11 Card Position";
    begin
        Start(Launcher);
        Target.Trap();
        Launcher.PositionLink.Invoke();
        Same(Trace.Take(), 'open Field1=0(0),Field2=0();');
    end;

    [TryFunction]
    local procedure TryCardName(var Target: TestPage "N11 Card"; Value: Text)
    begin
        Target.Name.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryListName(var Target: TestPage "N11 List None")
    begin
        Target.Name.SetValue('typed');
    end;

    local procedure Reset()
    var
        Row: Record "N11 Row";
    begin
        Row.DeleteAll();
        Row.Kind := Row.Kind::First;
        Row."No." := 'A1';
        Row.Cust := 'C2';
        Row.Insert();
        Trace.Take();
    end;

    local procedure Start(var Launcher: TestPage "N11 Launcher")
    begin
        Reset();
        Launcher.OpenEdit();
        Trace.Take();
    end;

    local procedure Stored(No: Code[10]): Text
    var
        Row: Record "N11 Row";
    begin
        Row.SetRange("No.", No);
        Row.FindFirst();
        exit(StrSubstNo('%1,%2,%3', Row.Kind, Row.Cust, Row.Name));
    end;

    local procedure Same(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;
}
