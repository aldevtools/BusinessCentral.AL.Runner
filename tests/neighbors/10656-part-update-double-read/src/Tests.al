// Tests of the neighbor app of al-runner issue 10668 (open item 2, from 10656) whose opens keep main's path: the first open of a
// cell's host in the session, OpenEdit, and hosts whose code differs from the cells'. Each test opens a host of Objects.al and
// checks the log of its open against main's answer (`NB10656 Check`). The tests whose open runs through the second read are in
// ServedTests.al, and the keep-main tests that vary one fact of a measured open in KeepTests.al, one per page and codeunit.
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

    // The page's first open in the session (no cell observes one): main's one read.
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

    // The field host's first open in the session: main's, the field does not run at the open.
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

    // OpenEdit both times, after the measured open of Update_FirstOpen_ReadsOnce: main's one read. Last on its page: every
    // later open of it in the codeunit keeps main's path.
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

    // The field host with OpenEdit both times: main's, the field does not run at the open. Last on its page.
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
}
