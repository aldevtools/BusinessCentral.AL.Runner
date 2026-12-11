// Tests of the neighbor app of al-runner issue 10668 (open item 2, from 10656) whose opens keep main's path. Each test opens a
// host of Objects.al and checks the log of its open against main's answer (`NB10656 Check`). The tests whose open runs
// through the second read are in ServedTests.al: their log codeunit then carries the entry for the rest of its codeunit.
codeunit 70660 "NB10656 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        LogWide: Codeunit "NB10656 Log Wide";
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

    // The first open of the variable (the cells observe a reopen): main's one read.
    [Test]
    procedure Update_FirstOpen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field host on the first open of the variable: main's, the field does not run at the open.
    [Test]
    procedure Field_FirstOpen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // OpenEdit both times: main's one read.
    [Test]
    procedure Update_OpenEdit_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // OpenView after an OpenEdit of the variable: main's one read.
    [Test]
    procedure Update_ReopenAfterOpenEdit_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field host with OpenEdit both times: main's, the field does not run at the open.
    [Test]
    procedure Field_OpenEdit_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.Close();
        Log.Clear();
        H.OpenEdit();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The part's OnOpenPage inserts R3, R2, R1 and finds nothing (Rec on R1 by its last Insert): main's one read.
    [Test]
    procedure Update_PartReverseInsert_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::Reverse);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // Rec on R1 by Get('R1'), not FindFirst: main's one read.
    [Test]
    procedure Update_PartGetFirst_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::GetFirst);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // One part row: main's one read.
    [Test]
    procedure Update_PartOneRow_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::OneRowFirst);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=0;N:-1=0;');
        H.Close();
    end;

    // The part's view filtered to R2..R3: main's one read.
    [Test]
    procedure Update_PartFiltered_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::Filtered);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R2;N:1=1;R:R3;N:1=0;R:R2;N:-1=0;');
        H.Close();
    end;

    // Two host rows: main's one read.
    [Test]
    procedure Update_TwoHostRows_ReadsOnce()
    var
        H: TestPage "NB10656 Host Two Rows";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The host also declares OnAfterGetCurrRecord: main's one read.
    [Test]
    procedure Update_HostCurrRecord_ReadsOnce()
    var
        H: TestPage "NB10656 Host Curr";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The part's procedure asks CurrPage.Update(true): main's one read.
    [Test]
    procedure UpdateTrue_ReadsOnce()
    var
        H: TestPage "NB10656 Host Save";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field host with two rows: main's, the field does not run at the open.
    [Test]
    procedure Field_TwoHostRows_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field Two Rows";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field host, the part's Rec on R1 by Get('R1'): main's, the field does not run at the open.
    [Test]
    procedure Field_PartGetFirst_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::GetFirst);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The cells' shape, but the log codeunit declares `Entries: Text[1000]`: the gate pins the log whole, so main's one read.
    [Test]
    procedure Update_LogDeclaredOtherwise_ReadsOnce()
    var
        H: TestPage "NB10656 Host Wide";
    begin
        LogWide.Clear();
        LogWide.SetMode(Mode::FirstRow);
        H.OpenView();
        H.Close();
        LogWide.Clear();
        H.OpenView();
        Check(LogWide.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The first open is the test's OpenEdit, switched to View by the built-in View action before Close (review of al-runner
    // PR 10673, 2026-12-11): the earlier open was not an untouched OpenView, so main's one read.
    [Test]
    procedure Update_OpenEditViewAction_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.View().Invoke();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The same on the field host: the field is not computed at the open, main's one read.
    [Test]
    procedure Field_OpenEditViewAction_Reopen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenEdit();
        H.View().Invoke();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}
