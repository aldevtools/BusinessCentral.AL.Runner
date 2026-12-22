// One test per operator no cell has for its place (MeasuredOps.al): main's way, the row saved. Review of pull request 9710.
codeunit 50199 "Repro Arith Unmeasured Op"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CardEnabledSlash_SavesTheRow()
    var
        TP: TestPage "Repro Op Card Enabled Slash";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure CardEnabledMod_SavesTheRow()
    var
        TP: TestPage "Repro Op Card Enabled Mod";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure CardEnabledMinus_SavesTheRow()
    var
        TP: TestPage "Repro Op Card Enabled Minus";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListVisibleSlash_SavesTheRow()
    var
        TP: TestPage "Repro Op List Visible Slash";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListVisibleMod_SavesTheRow()
    var
        TP: TestPage "Repro Op List Visible Mod";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListVisibleTimes_SavesTheRow()
    var
        TP: TestPage "Repro Op List Visible Times";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListVisibleMinus_SavesTheRow()
    var
        TP: TestPage "Repro Op List Visible Minus";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEditableSlash_SavesTheRow()
    var
        TP: TestPage "Repro Op List Editable Slash";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEditableMod_SavesTheRow()
    var
        TP: TestPage "Repro Op List Editable Mod";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEditableTimes_SavesTheRow()
    var
        TP: TestPage "Repro Op List Editable Times";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEditablePlus_SavesTheRow()
    var
        TP: TestPage "Repro Op List Editable Plus";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEditableMinus_SavesTheRow()
    var
        TP: TestPage "Repro Op List Editable Minus";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEnabledDiv_SavesTheRow()
    var
        TP: TestPage "Repro Op List Enabled Div";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEnabledSlash_SavesTheRow()
    var
        TP: TestPage "Repro Op List Enabled Slash";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEnabledMod_SavesTheRow()
    var
        TP: TestPage "Repro Op List Enabled Mod";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEnabledTimes_SavesTheRow()
    var
        TP: TestPage "Repro Op List Enabled Times";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ListEnabledMinus_SavesTheRow()
    var
        TP: TestPage "Repro Op List Enabled Minus";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ActionEnabledDiv_SavesTheRow()
    var
        TP: TestPage "Repro Op Action Enabled Div";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ActionEnabledSlash_SavesTheRow()
    var
        TP: TestPage "Repro Op Action Enabled Slash";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ActionEnabledMod_SavesTheRow()
    var
        TP: TestPage "Repro Op Action Enabled Mod";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ActionEnabledTimes_SavesTheRow()
    var
        TP: TestPage "Repro Op Action Enabled Times";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
        CheckSaved('N2');
    end;

    [Test]
    procedure ActionEnabledMinus_SavesTheRow()
    var
        TP: TestPage "Repro Op Action Enabled Minus";
    begin
        Setup();
        TP.OpenEdit();
        TP.GoToKey(1);
        TP.Note.SetValue('N2');
        TP.Close();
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
