// The tests whose open runs through the second read of al-runner issue 10668 (open item 2, from 10656), in a test codeunit of
// their own. Every open here is one corpus PR 2157 measures (an OpenView of the host closed by Close, with at most a part Next,
// a part filter or field reads in it, in log mode FirstRow or OneRow), so each open after the first of its page in the
// codeunit reads the part twice (al-vm part_find_again_at_open.rs). The log codeunit keeps the entries of that read
// (SingleInstance) and carries the assumption for every later test of the codeunit.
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

    // The cell's shape (corpus PR 2072 HostUpdatesPart_OpenView_PartFirstRow): the page's first open in the codeunit reads
    // once (main's), the reopen twice.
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

    // The variable's first open after the opens of the tests before (corpus PR 2157, each cell's 'first'): two reads.
    [Test]
    procedure Update_WarmFirstOpen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The same on the field host: the field runs, two reads.
    [Test]
    procedure Field_WarmFirstOpen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // A third open of the variable: two reads, as every open after measured ones.
    [Test]
    procedure Update_ThirdOpen_ReadsTwice()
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
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The same on the field host.
    [Test]
    procedure Field_ThirdOpen_ReadsTwice()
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

    // The reopen after a part Next (corpus PR 2157 _FirstOpenPartNext_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenPartNext_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part filter (corpus PR 2157 _FirstOpenPartFilter_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenPartFilter_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a read of HostNo (corpus PR 2157 _FirstOpenHostRead_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenHostRead_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The first open in log mode OneRow reads its one row twice, and the reopen in mode FirstRow reads twice (corpus PR 2157
    // _FirstOpenOneRow_Reopen).
    [Test]
    procedure Update_FirstOpenOneRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::OneRow);
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=0;N:-1=0;F:=>=Yes;R:R1;N:1=0;N:-1=0;');
        H.Close();
        Log.SetMode(Mode::FirstRow);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part Next (corpus PR 2157 _FirstOpenPartNext_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenPartNext_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part filter (corpus PR 2157 _FirstOpenPartFilter_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenPartFilter_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a read of HostNo (corpus PR 2157 _FirstOpenHostRead_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenHostRead_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The first open in log mode OneRow reads its one row twice, and the reopen in mode FirstRow reads twice (corpus PR 2157
    // _FirstOpenOneRow_Reopen).
    [Test]
    procedure Field_FirstOpenOneRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::OneRow);
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=0;N:-1=0;F:=>=Yes;R:R1;N:1=0;N:-1=0;');
        H.Close();
        Log.SetMode(Mode::FirstRow);
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // A read of PartUpdate in the first open gives the value computed at the open, with no new run, and the reopen reads
    // twice (corpus PR 2157 HostFieldUpdatesPart_FirstOpenFieldRead_Reopen).
    [Test]
    procedure Field_FirstOpenFieldRead_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The field cell's open, then one read of the field: U, with no new run of its source, the part on R1 (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FieldReadOnce). Main runs the source at the read.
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
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The same with two reads of the field (corpus PR 2157 HostFieldUpdatesPart_Reopen_FieldReadTwice).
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
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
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
}
