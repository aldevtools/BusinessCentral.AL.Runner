// The shapes that run: codeunit 50140. The shapes that keep main's way where main fails: codeunit 50141, after it.
codeunit 50140 "Repro Arith Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UnaryMinusVisible_Card_IsEvaluated()
    var
        Card: TestPage "Repro Negate Visible";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', false, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure NegativeLiteralEditable_Card_Opens()
    var
        Card: TestPage "Repro Neg Literal Editable";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        CheckBool('editable', true, Card.Description.Editable());
        Card.Close();
    end;

    [Test]
    procedure VisibleDivZero_CardGroup_ReadsYesNextToAPlainOne()
    var
        Card: TestPage "Repro Group Div Zero";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('description visible', true, Card.Description.Visible());
        CheckBool('note visible', false, Card.Note.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleDivZero_CardGroup_TrapPageRunReadsYes()
    var
        Card: TestPage "Repro Group Div Zero";
        Opener: Codeunit "Repro Arith Opener";
    begin
        Setup();
        Card.Trap();
        Opener.RunGroupPage(1);
        Check('description', 'D1', Card.Description.Value());
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure EditableDivOne_Card_OpenViewRaisesParseError()
    var
        Card: TestPage "Repro Editable Div One";
    begin
        Setup();
        asserterror Card.OpenView();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure ActionEnabledPlus_Card_OpenEditRaisesParseError()
    var
        Card: TestPage "Repro Action Enabled Plus";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EditableDivOne_CardLogged_RaisesAfterTheFirstRow()
    var
        Card: TestPage "Repro Editable Logged";
        Log: Codeunit "Repro Arith Log";
    begin
        Setup();
        Log.Take();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
        Check('triggers', 'OnInit,OnOpenPage,OnAfterGetRecord,OnAfterGetCurrRecord', Log.Take());
    end;

    [Test]
    procedure VisibleDivZero_CardTriggerError_OpenViewRaisesTheTriggerError()
    var
        Card: TestPage "Repro Visible Div Trig Err";
    begin
        Setup();
        asserterror Card.OpenView();
        Check('error', 'Row trigger failed.', GetLastErrorText());
    end;

    [Test]
    procedure EditableDivOne_CardSourceTableView_OpenEditRaisesParseError()
    var
        Card: TestPage "Repro View Editable Div";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure VisibleDivZero_CardSourceTableView_ReadsYes()
    var
        Card: TestPage "Repro View Visible Div";
    begin
        Setup();
        Card.OpenView();
        Check('description', 'D1', Card.Description.Value());
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure EditableDivOne_CardTriggerError_OpenEditRaisesTheTriggerError()
    var
        Card: TestPage "Repro Editable Div Trig Err";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error', 'Row trigger failed.', GetLastErrorText());
    end;

    local procedure Setup()
    var
        Entry: Record "Repro Entry";
    begin
        Entry.DeleteAll();
        Entry.Init();
        Entry."Entry No." := 1;
        Entry.Description := 'D1';
        Entry.Note := 'N1';
        Entry.Insert();
        Commit();
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, found <%3>.', What, Expected, Actual);
    end;

    local procedure CheckBool(What: Text; Expected: Boolean; Actual: Boolean)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, found %3.', What, Expected, Actual);
    end;
}

// What BC does here is in the pull request. Each shape keeps main's way, which fails or reads what BC does not: the runner
// refuses where the expression raises as AL code, and otherwise gives main's result.
codeunit 50141 "Repro Arith Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure HideValueDiv_Card_OpensAndValueReadRaises()
    var
        Card: TestPage "Repro HideValue Div";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        asserterror Check('description', 'D1', Card.Description.Value());
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure VisibleDivZero_NestedGroup_ReadsYes()
    var
        Card: TestPage "Repro Nested Group Div";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure GroupVisibleDivZero_Card_FieldReadsYes()
    var
        Card: TestPage "Repro Group Visible Div";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleDivOne_WorksheetRepeater_Read()
    var
        Sheet: TestPage "Repro Worksheet Div";
    begin
        Setup();
        Sheet.OpenView();
        Sheet.GoToKey(1);
        CheckBool('visible', false, Sheet.Description.Visible());
        Sheet.Close();
    end;

    [Test]
    procedure VisibleDivOne_ListPartOnCard_ReadsNo()
    var
        Host: TestPage "Repro Part Host";
    begin
        Setup();
        Host.OpenView();
        CheckBool('visible', false, Host.Lines.Description.Visible());
        Host.Close();
    end;

    [Test]
    procedure VisibleDivZero_VariableControl_ReadsYes()
    var
        Card: TestPage "Repro Variable Div";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Shown.Visible());
        Card.Close();
    end;

    [Test]
    procedure EditableDivOne_ListOpenView_Raises()
    var
        List: TestPage "Repro List Editable Div";
    begin
        Setup();
        asserterror List.OpenView();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EditableDivOne_WithOnFindRecord_Raises()
    var
        Card: TestPage "Repro Editable Find Div";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EditableDivOne_NoRow_Raises()
    var
        Entry: Record "Repro Entry";
        Card: TestPage "Repro Editable Div One";
    begin
        Entry.DeleteAll();
        Commit();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure ActionVisiblePlus_Card_ReadsYes()
    var
        Card: TestPage "Repro Action Visible Plus";
    begin
        Setup();
        Card.OpenView();
        CheckBool('visible', true, Card.Go.Visible());
        Card.Close();
    end;

    [Test]
    procedure ExtensionControlVisibleDivZero_ReadsYes()
    var
        Card: TestPage "Repro Ext Base";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.ExtNote.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleDivZero_WithOnFindRecord_ReadsYes()
    var
        Card: TestPage "Repro Visible Find Div";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleDivZero_NextToIssue8660Control_ReadsYes()
    var
        Card: TestPage "Repro Visible 8660 Div";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('description visible', true, Card.Description.Visible());
        CheckBool('next visible', true, Card.NextNo.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleAndEditableDiv_OnePage_OpenEditRaises()
    var
        Card: TestPage "Repro Both Kinds Div";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure VisibleDivOne_EmptyList_ReadsNo()
    var
        Entry: Record "Repro Entry";
        List: TestPage "Repro Entry List Div One";
    begin
        Entry.DeleteAll();
        Commit();
        List.OpenView();
        CheckBool('visible', false, List.Description.Visible());
        List.Close();
    end;

    [Test]
    [HandlerFunctions('DivZeroHandler')]
    procedure VisibleDivZero_RunModalReturnUsed_ReadsYes()
    var
        Opener: Codeunit "Repro Arith Opener";
    begin
        Setup();
        Opener.RunModalUsed(1);
    end;

    [ModalPageHandler]
    procedure DivZeroHandler(var Card: TestPage "Repro Entry Div Zero")
    begin
        CheckBool('visible', true, Card.Description.Visible());
        Card.OK().Invoke();
    end;

    local procedure Setup()
    var
        Entry: Record "Repro Entry";
    begin
        Entry.DeleteAll();
        Entry.Init();
        Entry."Entry No." := 1;
        Entry.Description := 'D1';
        Entry.Note := 'N1';
        Entry.Insert();
        Commit();
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, found <%3>.', What, Expected, Actual);
    end;

    local procedure CheckBool(What: Text; Expected: Boolean; Actual: Boolean)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, found %3.', What, Expected, Actual);
    end;
}
