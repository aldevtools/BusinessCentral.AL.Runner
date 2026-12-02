// Review round 6 of PR 9710: a trigger error on a page whose Editable has arithmetic, each run on a BC 29.1.57326.57497
// container. OnInit and OnOpenPage run before the client compile, so their error fails the open as on main;
// OnAfterGetRecord at OpenEdit gives BC's trigger error where main closes the page, so the runner fails the open with an
// error whose text it does not answer: a bare asserterror passes, a read of the text is refused.
codeunit 50198 "Repro Arith Trigger Errors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure EditableDivOne_CardInitError_OpenEditRaisesTheTriggerError()
    var
        Card: TestPage "Repro Editable Div Init Err";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error', 'Init trigger failed.', GetLastErrorText());
    end;

    [Test]
    procedure EditableDivOne_CardOpenPageError_OpenEditRaisesTheTriggerError()
    var
        Card: TestPage "Repro Editable Div Open Err";
    begin
        Setup();
        asserterror Card.OpenEdit();
        Check('error', 'Open trigger failed.', GetLastErrorText());
    end;

    [Test]
    procedure EditableDivOne_CardTriggerError_OpenEditFails()
    var
        Card: TestPage "Repro Editable Div Trig Err";
    begin
        Setup();
        asserterror Card.OpenEdit();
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
