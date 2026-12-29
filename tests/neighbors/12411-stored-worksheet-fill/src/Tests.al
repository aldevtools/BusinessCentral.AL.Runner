codeunit 50121 "Repro Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure RemoveLines()
    var
        ReproLine: Record "Repro Line";
    begin
        ReproLine.DeleteAll(false);
    end;

    local procedure OpenA(var ReproPage: TestPage "Repro A")
    begin
        RemoveLines();
        ReproPage.OpenEdit();
    end;

    local procedure BothLines(var ReproPage: TestPage "Repro A")
    begin
        ReproPage.First();
        Same('1', ReproPage."Line No.".Value());
        Same('Yes', Format(ReproPage.Next()));
        Same('2', ReproPage."Line No.".Value());
        Same('No', Format(ReproPage.Next()));
    end;

    [Test]
    procedure A_StoredTable()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure A_SecondFillWithoutUpdate()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        BothLines(ReproPage);
        ReproPage.NoUpdate.SetValue('Y');
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure A_IdleAction()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        ReproPage.Idle.Invoke();
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure B_FilterAtOpen()
    var
        ReproPage: TestPage "Repro B";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.First();
        Same('1', ReproPage."Line No.".Value());
        Same('Yes', Format(ReproPage.Next()));
        Same('2', ReproPage."Line No.".Value());
        Same('No', Format(ReproPage.Next()));
        ReproPage.Close();
    end;

    [Test]
    procedure C_SecondKey()
    var
        ReproPage: TestPage "Repro C";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.First();
        Same('2', ReproPage."Line No.".Value());
        Same('Yes', Format(ReproPage.Next()));
        Same('1', ReproPage."Line No.".Value());
        Same('No', Format(ReproPage.Next()));
        ReproPage.Close();
    end;

    [Test]
    procedure D_Tree()
    var
        ReproPage: TestPage "Repro D";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.First();
        Same('1', ReproPage."Line No.".Value());
        Same('No', Format(ReproPage.Next()));
        ReproPage.Close();
    end;

    [Test]
    procedure E_FlowFilterAndTrigger()
    var
        ReproPage: TestPage "Repro E";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.First();
        Same('1', ReproPage."Line No.".Value());
        Same('12', ReproPage.Shown.Value());
        Same('Yes', Format(ReproPage.Next()));
        Same('2', ReproPage."Line No.".Value());
        Same('22', ReproPage.Shown.Value());
        Same('No', Format(ReproPage.Next()));
        ReproPage.Close();
    end;

    // A second fill with CurrPage.Update(true) on a flat page with OnAfterGetRecord.
    [Test]
    procedure Neighbor_SavedSecondFill()
    var
        ReproPage: TestPage "Repro Flat Saved";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.Next();
        ReproPage.Preset.SetValue('Y');
        Same('2', ReproPage."Line No.".Value());
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_CurrRecordOnly()
    var
        ReproPage: TestPage "Repro Curr Only";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.First();
        Same('1', ReproPage."Line No.".Value());
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_InsertAllowed()
    var
        ReproPage: TestPage "Repro Allowed";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.First();
        Same('1', ReproPage."Line No.".Value());
        ReproPage.Close();
    end;

    // The refused steps come last: a test after a refused one is flagged for that alone.
    [Test]
    procedure Neighbor_SavedSecondFillIndented()
    var
        ReproPage: TestPage "Repro Indented Saved";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        ReproPage.Preset.SetValue('Y');
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_ThirdFill()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        ReproPage.Preset.SetValue('Y');
        ReproPage.Preset.SetValue('Z');
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_ActionAfterSavedFill()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.SavedPreset.SetValue('X');
        ReproPage.Idle.Invoke();
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_ActionUpdateSaving()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        ReproPage.UpdateSaving.Invoke();
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_ActionSaveRecord()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        ReproPage.SaveRec.Invoke();
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_ActionAssigns()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        ReproPage.Assign.Invoke();
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_LaterFillChangedRowNoUpdate()
    var
        ReproPage: TestPage "Repro A";
    begin
        OpenA(ReproPage);
        ReproPage.Preset.SetValue('X');
        ReproPage.Changed.SetValue('Y');
        BothLines(ReproPage);
        ReproPage.Close();
    end;

    [Test]
    procedure Neighbor_PageVariableColumn()
    var
        ReproPage: TestPage "Repro Var Column";
    begin
        RemoveLines();
        ReproPage.OpenEdit();
        ReproPage.Preset.SetValue('X');
        Same('1', ReproPage.Noted.Value());
        ReproPage.Close();
    end;
}
