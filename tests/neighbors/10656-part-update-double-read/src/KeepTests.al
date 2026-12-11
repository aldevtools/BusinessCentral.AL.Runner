// Tests of the neighbor app of al-runner issue 10668 (open item 2, from 10656) whose opens keep main's path because one fact
// differs from the shapes corpus PRs 2072 and 2157 measure. An open the corpus does not measure keeps main's path for every later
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

    // The part's Last in the earlier open (no cell makes it): main's, the field does not run at the open.
    [Test]
    procedure Field_FirstOpenPartLast_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Last();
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

codeunit 70665 "NB10656 Keep Part Last"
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

    // The part's Last in the earlier open (no cell makes it): main's one read.
    [Test]
    procedure Update_FirstOpenPartLast_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Last();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, the part's Last, then a read of the field: no cell reads it after Last, and main's path
    // would run its source a second time, so the read is refused.
    [Test]
    procedure Field_ReadAfterPartLast_Refused()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Last();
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

codeunit 70691 "NB10656 Keep Next No"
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

    // The part's Next answers No in the earlier open (filter No. Z, then Next; no cell makes it): main's one read.
    [Test]
    procedure Update_FirstOpenPartNextNo_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'Z');
        if H.Lines.Next() then
            Error('moved');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, a part filter that leaves no row and a Next that answers No, then a read of the field: no
    // cell makes that Next, so the read is refused.
    [Test]
    procedure Field_ReadAfterPartNextNo_Refused()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'Z');
        if H.Lines.Next() then
            Error('moved');
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}

codeunit 70692 "NB10656 Keep Bulk Write"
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

    // The field cell's open, a read, a ModifyAll of the test (a bulk write: no cell makes one), then a read of the field:
    // main's path would run its source a second time, so the read is refused.
    [Test]
    procedure Field_ReadAfterModifyAll_Refused()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        H.Close();
    end;
}
