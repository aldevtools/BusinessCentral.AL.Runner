// The shapes the probe did not measure keep main's way: each opens, edits the row, and checks what was saved. None reads a
// Visible, and no expression raises as AL code. On BC 29.1 each passes; the review of pull request 9710 asked for them.
codeunit 50144 "Repro Arith Main Way"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherTriggers_Card_SavesTheRow()
    var
        Card: TestPage "Repro Trigger Times";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.OK().Invoke();
        CheckSaved('N2');
    end;

    [Test]
    procedure NestedGroup_Card_SavesTheRow()
    var
        Card: TestPage "Repro Nested Group Plus";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure GroupVisible_Card_SavesTheRow()
    var
        Card: TestPage "Repro Group Visible Times";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure VariableControl_Card_SavesTheRow()
    var
        Card: TestPage "Repro Variable Times";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ActionVisible_Card_SavesTheRow()
    var
        Card: TestPage "Repro Action Visible Minus";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure Worksheet_SavesTheRow()
    var
        Sheet: TestPage "Repro Worksheet Times";
    begin
        Setup();
        Sheet.OpenEdit();
        Sheet.GoToKey(1);
        Sheet.Note.SetValue('N2');
        Sheet.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListPartOnCard_SavesTheRow()
    var
        Host: TestPage "Repro Part Times Host";
    begin
        Setup();
        Host.OpenEdit();
        Host.Lines.First();
        Host.Lines.Note.SetValue('N2');
        Host.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure PartOnThePage_Card_SavesTheRow()
    var
        Card: TestPage "Repro With Part Times";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure NextToIssue8660Control_Card_SavesTheRow()
    var
        Card: TestPage "Repro 8660 Times";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure EmptyList_NewRowIsSaved()
    var
        Entry: Record "Repro Entry";
        List: TestPage "Repro Entry List Div One";
    begin
        Entry.DeleteAll();
        Commit();
        List.OpenEdit();
        List.New();
        List."Entry No.".SetValue(1);
        List.Note.SetValue('N2');
        List.Close();
        CheckSaved('N2');
    end;

    [Test]
    [HandlerFunctions('TriggerTimesHandler')]
    procedure RunModalResultUsed_SavesTheRow()
    var
        Opener: Codeunit "Repro Main Way Opener";
    begin
        Setup();
        if Opener.RunModalUsed(1) = '' then
            Error('RunModal returned no action.');
        CheckSaved('N2');
    end;

    [ModalPageHandler]
    procedure TriggerTimesHandler(var Card: TestPage "Repro Trigger Times")
    begin
        Card.Note.SetValue('N2');
        Card.OK().Invoke();
    end;

    [Test]
    procedure ExtensionControl_Card_SavesTheRow()
    var
        Card: TestPage "Repro Entry Plain";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Note.SetValue('N2');
        Card.Close();
        CheckSaved('N2');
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

    local procedure CheckSaved(Expected: Text)
    var
        Entry: Record "Repro Entry";
    begin
        Entry.Get(1);
        if Entry.Note <> Expected then
            Error('stored note: expected <%1>, found <%2>.', Expected, Entry.Note);
    end;
}
