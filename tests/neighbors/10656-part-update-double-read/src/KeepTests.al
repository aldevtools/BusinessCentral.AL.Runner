// Tests of the neighbor app of al-runner issue 10668 (open item 2, from 10656) whose opens keep main's path because one fact
// differs from the shapes corpus PRs 2072, 2157 and 2191 measure. An open the corpus does not measure keeps main's path for every later
// open of its page in the session (al-vm part_find_again_at_open.rs `warm_by_measured_opens`), so each codeunit varies one fact
// per host page: its test first opens and closes the page as the cells do (a measured open), then makes the varied open.

codeunit 70685 "NB10656 Keep Edit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // OpenView after an OpenEdit of the page (no cell opens it with OpenEdit): main's one read.
    [Test]
    procedure Update_ReopenAfterOpenEdit_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field host opened with OpenEdit after a measured open: main's, the field does not run at the open.
    [Test]
    procedure Field_OpenEdit_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}

codeunit 70686 "NB10656 Keep View Action"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // An earlier open by OpenEdit, switched to View by the built-in View action before Close: main's one read.
    [Test]
    procedure Update_OpenEditViewAction_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenEdit();
        H.View().Invoke();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The same on the field host: main's, the field does not run at the open.
    [Test]
    procedure Field_OpenEditViewAction_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenEdit();
        H.View().Invoke();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}

codeunit 70687 "NB10656 Keep Reverse"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The part's OnOpenPage inserts R3, R2, R1 and finds nothing (Rec on R1 by its last Insert): main's one read.
    [Test]
    procedure Update_PartReverseInsert_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::Reverse);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field host, the part's Rec on R1 by Get('R1'): main's, the field does not run at the open.
    [Test]
    procedure Field_PartGetFirst_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::GetFirst);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}

codeunit 70688 "NB10656 Keep Get First"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // Rec on R1 by Get('R1'), not FindFirst: main's one read.
    [Test]
    procedure Update_PartGetFirst_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::GetFirst);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // An Insert into a table whose OnInsert writes another table, in the earlier open (no cell measures that trigger):
    // main's, the field does not run at the open.
    [Test]
    procedure Field_FirstOpenTriggerWrite_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
        Trig: Record "NB10656 Other Trigger";
    begin
        Initialize(Mode::FirstRow);
        Trig.DeleteAll();
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Value();
        Trig.Init();
        Trig."No." := 'X';
        Trig.Insert(true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}

codeunit 70689 "NB10656 Keep One Row First"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // One part row found by FindFirst (mode OneRowFirst; the cells measure OneRow): main's one read.
    [Test]
    procedure Update_PartOneRowFirst_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::OneRowFirst);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=0;N:-1=0;');
        H.Close();
    end;

    // An earlier open in log mode GetFirst (Rec on R1 by Get): main's, the field does not run at the open.
    [Test]
    procedure Field_FirstOpenGetFirst_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::GetFirst);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::FirstRow);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}

codeunit 70664 "NB10656 Keep Filtered"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The part's view filtered to R2..R3: main's one read.
    [Test]
    procedure Update_PartFiltered_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::Filtered);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R2;N:1=1;R:R3;N:1=0;R:R2;N:-1=0;');
        H.Close();
    end;

    // A second variable opens the field host while the first is still open: main's, the field does not run at the open.
    [Test]
    procedure Field_EarlierOpenStillOpen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
        H2: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H2.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H2.Close();
        H.Close();
    end;
}

codeunit 70665 "NB10656 Keep Set Value"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The field cell's open, a SetValue of HostNo longer than the field, then a read of the field. On BC the SetValue of an
    // OpenView page does nothing (corpus PR 2157 HostFieldUpdatesPart_Reopen_HostSetValueTooLong_FieldRead); the runner
    // fails it,
    // and after a failed SetValue the read is refused.
    [Test]
    procedure Field_ReadAfterFailedSetValue_Refused()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        if TrySetHostNo(H, 'ABCDEFGHIJK') then;
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;

    [TryFunction]
    local procedure TrySetHostNo(var H: TestPage "NB10656 Host Field"; Value: Text)
    begin
        H.HostNo.SetValue(Value);
    end;
}

codeunit 70668 "NB10656 Keep Previous No"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The part's Previous answering No at R1 in the earlier open: the runner logs a Next(-1) BC does not read (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartPrevious_FieldRead, step), so that open is not a measured one: main's one read.
    [Test]
    procedure Update_FirstOpenPartPreviousNo_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        if H.Lines.Previous() then
            Error('moved');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, the part's Previous answering No, then a read of the field: refused.
    [Test]
    procedure Field_ReadAfterPartPreviousNo_Refused()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        if H.Lines.Previous() then
            Error('moved');
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70669 "NB10656 Keep Run Trigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // An Insert(true) into the AutoIncrement table (corpus PR 2191 writes with RunTrigger true into the two-field table
    // only), in the earlier open: main's one read.
    [Test]
    procedure Update_FirstOpenAutoIncInsertRunTrigger_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Value();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert(true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, an Insert(true) into the AutoIncrement table (corpus PR 2191 writes with RunTrigger true
    // into the two-field table only), then a read of the field: refused.
    [Test]
    procedure Field_ReadAfterAutoIncInsertRunTrigger_Refused()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Auto.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert(true);
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70693 "NB10656 Keep Props Table"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // A Modify of the table whose Name is NotBlank (corpus PR 2191 inserts into it only), in the earlier open: main's one read.
    [Test]
    procedure Update_FirstOpenPropsModify_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
        Props: Record "NB10656 Other Props";
    begin
        Initialize(Mode::FirstRow);
        Props.DeleteAll();
        Props.Init();
        Props."No." := 'X';
        Props.Name := 'N';
        Props.Insert();
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Value();
        Props.Get('X');
        Props.Name := 'M';
        Props.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, a Modify of the table whose Name is NotBlank (corpus PR 2191 inserts into it only), then a
    // read of the field: refused.
    [Test]
    procedure Field_ReadAfterPropsModify_Refused()
    var
        H: TestPage "NB10656 Host Field";
        Props: Record "NB10656 Other Props";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Props.DeleteAll();
        Props.Init();
        Props."No." := 'X';
        Props.Name := 'N';
        Props.Insert();
        H.OpenView();
        H.HostNo.Value();
        Props.Get('X');
        Props.Name := 'M';
        Props.Modify();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70699 "NB10656 Keep RecRef Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // A RecordRef Insert into the AutoIncrement table (the RecordRef Inserts of corpus PR 2191 are of the two-field
    // table), in the earlier open: main's one read.
    [Test]
    procedure Update_FirstOpenAutoIncRecRefInsert_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other AutoInc");
        RecRef.Init();
        RecRef.Field(2).Value := 'A';
        RecRef.Insert();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, a RecordRef Insert into the AutoIncrement table (the RecordRef Inserts of corpus PR 2191
    // are of the two-field table), then a read of the field: refused.
    [Test]
    procedure Field_ReadAfterAutoIncRecRefInsert_Refused()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Auto.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other AutoInc");
        RecRef.Init();
        RecRef.Field(2).Value := 'A';
        RecRef.Insert();
        RecRef.Close();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70666 "NB10656 Keep Still Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // A second variable opens the host while the first is still open: main's one read.
    [Test]
    procedure Update_EarlierOpenStillOpen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
        H2: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H2.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H2.Close();
        H.Close();
    end;
}

codeunit 70667 "NB10656 Keep Get First Open"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // An earlier open in log mode GetFirst (Rec on R1 by Get): main's one read.
    [Test]
    procedure Update_FirstOpenGetFirst_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::GetFirst);
        H.OpenView();
        H.Close();
        Log.SetMode(Mode::FirstRow);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}

codeunit 70691 "NB10656 Keep Edit Action"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The field cell's open, the Edit action, then a read of the field: on BC the action runs the field's source again and
    // reads the part (corpus PR 2157 HostFieldUpdatesPart_Reopen_EditAction_FieldRead), which the runner does not; refused, as
    // on main.
    [Test]
    procedure Field_ReadAfterEditAction_Refused()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Edit().Invoke();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70692 "NB10656 Keep Trigger Write"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // An Insert into a table whose OnInsert writes another table, in the earlier open (no cell measures that trigger):
    // main's one read.
    [Test]
    procedure Update_FirstOpenTriggerWrite_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
        Trig: Record "NB10656 Other Trigger";
    begin
        Initialize(Mode::FirstRow);
        Trig.DeleteAll();
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Value();
        Trig.Init();
        Trig."No." := 'X';
        Trig.Insert(true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, a read, that Insert, then a read of the field: refused.
    [Test]
    procedure Field_ReadAfterTriggerWrite_Refused()
    var
        H: TestPage "NB10656 Host Field";
        Trig: Record "NB10656 Other Trigger";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Trig.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Trig.Init();
        Trig."No." := 'X';
        Trig.Insert(true);
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70701 "NB10656 Keep RecRef RunTrigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The field cell's open, a RecordRef Insert(true) of the two-field table (the RecordRef cells of corpus PR 2191
    // write with RunTrigger false), then a read of the field: refused.
    [Test]
    procedure Field_ReadAfterRecRefInsertRunTrigger_Refused()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other");
        RecRef.Init();
        RecRef.Field(1).Value := 'Y';
        RecRef.Insert(true);
        RecRef.Close();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70702 "NB10656 Keep Props RunTrigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The field cell's open, an Insert(true) into the table whose Name is NotBlank (corpus PR 2191 inserts with
    // RunTrigger false), then a read of the field: refused.
    [Test]
    procedure Field_ReadAfterPropsInsertRunTrigger_Refused()
    var
        H: TestPage "NB10656 Host Field";
        Props: Record "NB10656 Other Props";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Props.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Props.Init();
        Props."No." := 'Y';
        Props.Name := 'N';
        Props.Insert(true);
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70703 "NB10656 Keep NotBlank False"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared)
    begin
        Log.Clear();
        Log.SetMode(NewMode);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The field cell's open, an Insert into a table whose Name declares NotBlank = false (no cell writes one), then a
    // read of the field: refused.
    [Test]
    procedure Field_ReadAfterNotBlankFalseInsert_Refused()
    var
        H: TestPage "NB10656 Host Field";
        PropsFalse: Record "NB10656 Other Props False";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        PropsFalse.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        PropsFalse.Init();
        PropsFalse."No." := 'Y';
        PropsFalse.Name := 'N';
        PropsFalse.Insert();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}
