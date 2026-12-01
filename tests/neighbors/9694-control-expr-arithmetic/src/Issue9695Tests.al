// The reporter's tests of al-runner issue 9695, the codeunit renumbered 50111.
codeunit 50111 "Repro Expression Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EditableDividesByZero_OpenRaisesParseError()
    var
        Card: TestPage "Repro Editable Div Zero";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EditableDivTrueForEveryRow_OpenRaisesParseError()
    var
        Card: TestPage "Repro Editable Div One";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EditablePlusTrueForEveryRow_OpenRaisesParseError()
    var
        Card: TestPage "Repro Editable Plus One";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EditableSlashByZero_OpenRaisesParseError()
    var
        Card: TestPage "Repro Editable Slash Zero";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EnabledDividesByZero_OpenRaisesParseError()
    var
        Card: TestPage "Repro Enabled Div Zero";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EnabledPlusTrueForEveryRow_OpenRaisesParseError()
    var
        Card: TestPage "Repro Enabled Plus One";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error code', 'Expression:Parse', GetLastErrorCode());
    end;

    [Test]
    procedure EditablePlainComparison_OpensAndIsEvaluated()
    var
        Card: TestPage "Repro Editable Plain";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey(1);
        Check('description', 'D1', Card.Description.Value());
        if not Card.Description.Editable() then
            Error('editable: expected true, found false.');
        Card.Close();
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
}
