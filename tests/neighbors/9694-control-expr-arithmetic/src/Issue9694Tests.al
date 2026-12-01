// The reporter's tests of al-runner issue 9694, unchanged.
codeunit 50101 "Repro Entry Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;

    [Test]
    procedure OpenEdit_VisibleDividesByZero_ShowsAndSavesTheRow()
    var
        Entry: Record "Repro Entry";
        Card: TestPage "Repro Entry Div Zero";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Check('description', 'D1', Card.Description.Value());
        Check('note', 'N1', Card.Note.Value());
        Card.Note.SetValue('N2');
        Card.Close();
        Entry.Get(1);
        Check('stored note', 'N2', Entry.Note);
    end;

    [Test]
    [HandlerFunctions('DivZeroHandler')]
    procedure RunModal_VisibleDividesByZero_ShowsAndSavesTheRow()
    var
        Entry: Record "Repro Entry";
        Opener: Codeunit "Repro Entry Opener";
    begin
        Setup();
        Shown := '';
        Opener.Open(1);
        Check('shown', 'D1/N1', Shown);
        Entry.Get(1);
        Check('stored note', 'N2', Entry.Note);
    end;

    [Test]
    procedure VisibleDividesByZero_ControlIsVisible()
    var
        Card: TestPage "Repro Entry Div Zero";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleSlashByZero_ControlIsVisible()
    var
        Card: TestPage "Repro Entry Slash Zero";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        Check('description', 'D1', Card.Description.Value());
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleDivFalseForEveryRow_ControlIsVisible()
    var
        Card: TestPage "Repro Entry Div One";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisiblePlusFalseForEveryRow_ControlIsVisible()
    var
        Card: TestPage "Repro Entry Plus One";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisibleTimesFalseForEveryRow_ControlIsVisible()
    var
        Card: TestPage "Repro Entry Times One";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', true, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure VisiblePlainComparisonFalse_ControlIsHidden()
    var
        Card: TestPage "Repro Entry Plain";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey(1);
        CheckBool('visible', false, Card.Description.Visible());
        Card.Close();
    end;

    [Test]
    procedure ListVisibleDividesByZero_OpensAndControlIsHidden()
    var
        List: TestPage "Repro Entry List Div Zero";
    begin
        Setup();
        List.OpenView();
        List.GoToKey(1);
        Check('description', 'D1', List.Description.Value());
        CheckBool('visible', false, List.Description.Visible());
        List.Close();
    end;

    [Test]
    procedure ListVisibleDivTrueForEveryRow_ControlIsHidden()
    var
        List: TestPage "Repro Entry List Div One";
    begin
        Setup();
        List.OpenView();
        List.GoToKey(1);
        CheckBool('visible', false, List.Description.Visible());
        List.Close();
    end;

    [ModalPageHandler]
    procedure DivZeroHandler(var Card: TestPage "Repro Entry Div Zero")
    begin
        Shown := Card.Description.Value() + '/' + Card.Note.Value();
        Card.Note.SetValue('N2');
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
