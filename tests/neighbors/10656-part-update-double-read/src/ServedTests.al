// The tests whose open runs through the second read of al-runner issue 10668 (open item 2, from 10656), in a test codeunit of
// their own: the log codeunit keeps the entries of that read (SingleInstance) and carries the assumption for every later test
// of the codeunit (al-vm part_find_again_at_open.rs), so the tests of Tests.al, which keep main's path, run apart from them.
codeunit 70684 "NB10656 Served Tests"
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

    // The cell's shape (corpus PR 2072 HostUpdatesPart_OpenView_PartFirstRow): two reads.
    [Test]
    procedure Update_OpenView_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The cell's shape (corpus PR 2072 HostFieldUpdatesPart_OpenView_PartFirstRow): the field runs, two reads.
    [Test]
    procedure Field_OpenView_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the cell's open: the part's Next and the host's close run as after an open read.
    [Test]
    procedure Update_PartNextAfterSecondRead()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Next();
        if H.Lines.NoCtl.Value() <> 'R2' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // A third open of the variable (the cells measure the second): main's one read.
    [Test]
    procedure Update_ThirdOpen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The same on the field host: on the third open the field is not computed at the open, main's one read.
    [Test]
    procedure Field_ThirdOpen_ReadsOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The cell's open; the next test reads the log it leaves.
    [Test]
    procedure Update_RetainedLog_Open()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        H.Close();
    end;

    // Reads the log the test before left, with no open of its own: it holds the second read, so the read carries the entry; and
    // again after Log.Clear().
    [Test]
    procedure Update_RetainedLog_ReadBeforeAndAfterClear()
    begin
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        Log.Clear();
        if Log.Dump() <> '' then
            Error('log after Clear %1', Log.Dump());
    end;

    // The two tests below are refused on the head: last in the codeunit, so no test after them runs after a refused step.
    // The field cell's open, then one read of the field: no case measures whether BC shows the value computed at the open or
    // runs the source again, so the head refuses the read. Main runs the source at the read.
    [Test]
    procedure Field_ReadPartUpdateOnce()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), 'P:Update;');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The same with two reads of the field.
    [Test]
    procedure Field_ReadPartUpdateTwice()
    var
        H: TestPage "NB10656 Host Field";
        First: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        First := H.PartUpdate.Value();
        if (First <> 'U') or (H.PartUpdate.Value() <> 'U') then
            Error('field %1', First);
        Check(Log.Dump(), 'P:Update;P:Update;');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;
}
