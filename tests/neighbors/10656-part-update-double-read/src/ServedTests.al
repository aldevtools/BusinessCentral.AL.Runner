// The tests whose open runs through the second read of al-runner issue 10668 (open item 2, from 10656), in a test codeunit of
// their own. Every open here is one corpus PR 2157 measures (an OpenView of the host closed by Close, with only the calls and the
// writes of the test its cells make in it, in log mode FirstRow or OneRow), so each open after the first of its page in the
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

    // The reopen after the part's Last in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartLast_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPartLast_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Last();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after the part's Next, then Previous in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartNextPrevious_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPartNextPrevious_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Previous();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after three part Next, the third answering No in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartNextNo_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPartNextNo_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        if H.Lines.Next() then
            Error('moved');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Visible of the part in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartVisible_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPartVisible_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Visible();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Editable of the part in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartEditable_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPartEditable_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Editable();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the test after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TestModifyAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenTestModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the test after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TestDeleteAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenTestDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify through a RecordRef after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_RecRefModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert into the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableInsert_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPageTableInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after an Insert into a table with an AutoIncrement key after a read in the first open: two reads
    // (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncInsert_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenAutoIncInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Auto.Init();
        Auto.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert into a table with a FlowField after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldInsert_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFlowFieldInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstInsert_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFirstInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFirstModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        Other.Get('X');
        Other.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstDelete_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFirstDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        Other.Get('X');
        Other.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstModifyAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFirstModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after the part's Last, then Previous in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartLastPrevious_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPartLastPrevious_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Last();
        H.Lines.Previous();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two part Next, then Previous in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartTwoNextPrevious_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPartTwoNextPrevious_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        H.Lines.Previous();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a SetValue of HostNo to the value it holds in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_HostSetValue_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenHostSetValue_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.SetValue('H');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the key-only table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_OtherDeleteAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenOtherDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        KeyOnly: Record "NB10656 Other Key";
    begin
        Initialize(Mode::FirstRow);
        KeyOnly.DeleteAll();
        KeyOnly.Init();
        KeyOnly."No." := 'X';
        KeyOnly.Insert();
        H.OpenView();
        H.HostNo.Value();
        KeyOnly.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a RecordRef Modify of the key-only table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_OtherRecRefModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenOtherRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        KeyOnly: Record "NB10656 Other Key";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        KeyOnly.DeleteAll();
        KeyOnly.Init();
        KeyOnly."No." := 'X';
        KeyOnly.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other Key");
        RecRef.FindFirst();
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert into the two-field table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideInsert_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'Y';
        Other.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the two-field table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Name := 'Z';
        Other.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the two-field table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDelete_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPageTableModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.Get('X');
        Row.Name := 'Z';
        Row.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a Delete of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableDelete_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPageTableDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.Get('X');
        Row.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a ModifyAll of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableModifyAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPageTableModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a DeleteAll of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableDeleteAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPageTableDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a RecordRef Modify of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableRecRefModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPageTableRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Row: Record "NB10656 Row";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Row");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a Modify of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenAutoIncModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.FindFirst();
        Auto.Name := 'Z';
        Auto.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncDelete_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenAutoIncDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.FindFirst();
        Auto.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncModifyAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenAutoIncModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncDeleteAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenAutoIncDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a RecordRef Modify of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncRecRefModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenAutoIncRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Auto: Record "NB10656 Other AutoInc";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other AutoInc");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFlowFieldModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.Get('X');
        Flow.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldDelete_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFlowFieldDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.Get('X');
        Flow.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldDeleteAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFlowFieldDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a RecordRef Modify of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldRecRefModify_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenFlowFieldRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Flow: Record "NB10656 Other Flow";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other Flow");
        RecRef.FindFirst();
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on no row after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllNoRow_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideModifyAllNoRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on two rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllTwoRows_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideModifyAllTwoRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on ten rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllTenRows_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideModifyAllTenRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        for I := 0 to 9 do begin
            Other.Init();
            Other."No." := 'X' + Format(I);
            Other.Insert();
        end;
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on one row of two through a filter, after a read in the first
    // open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllFiltered_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideModifyAllFiltered_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.SetRange("No.", 'X');
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on no row after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllNoRow_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideDeleteAllNoRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on two rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllTwoRows_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideDeleteAllTwoRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on ten rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllTenRows_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideDeleteAllTenRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        for I := 0 to 9 do begin
            Other.Init();
            Other."No." := 'X' + Format(I);
            Other.Insert();
        end;
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on one row of two through a filter, after a read in the first
    // open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllFiltered_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideDeleteAllFiltered_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.SetRange("No.", 'X');
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after the part's Last in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartLast_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPartLast_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Last();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after the part's Next, then Previous in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartNextPrevious_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPartNextPrevious_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Previous();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after three part Next, the third answering No in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartNextNo_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPartNextNo_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        if H.Lines.Next() then
            Error('moved');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Visible of the part in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartVisible_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPartVisible_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Visible();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Editable of the part in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartEditable_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPartEditable_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Editable();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the test after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TestModifyAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenTestModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the test after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TestDeleteAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenTestDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify through a RecordRef after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_RecRefModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert into the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableInsert_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPageTableInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after an Insert into a table with an AutoIncrement key after a read in the first open: two reads
    // (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncInsert_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenAutoIncInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Auto.Init();
        Auto.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert into a table with a FlowField after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldInsert_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFlowFieldInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstInsert_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFirstInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFirstModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        Other.Get('X');
        Other.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstDelete_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFirstDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        Other.Get('X');
        Other.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the test before any other call in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FirstModifyAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFirstModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after the part's Last, then Previous in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartLastPrevious_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPartLastPrevious_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Last();
        H.Lines.Previous();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two part Next, then Previous in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartTwoNextPrevious_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPartTwoNextPrevious_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        H.Lines.Previous();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a SetValue of HostNo to the value it holds in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_HostSetValue_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenHostSetValue_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.SetValue('H');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the key-only table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_OtherDeleteAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenOtherDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        KeyOnly: Record "NB10656 Other Key";
    begin
        Initialize(Mode::FirstRow);
        KeyOnly.DeleteAll();
        KeyOnly.Init();
        KeyOnly."No." := 'X';
        KeyOnly.Insert();
        H.OpenView();
        H.HostNo.Value();
        KeyOnly.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a RecordRef Modify of the key-only table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_OtherRecRefModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenOtherRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        KeyOnly: Record "NB10656 Other Key";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        KeyOnly.DeleteAll();
        KeyOnly.Init();
        KeyOnly."No." := 'X';
        KeyOnly.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other Key");
        RecRef.FindFirst();
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert into the two-field table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideInsert_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'Y';
        Other.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the two-field table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Name := 'Z';
        Other.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the two-field table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDelete_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPageTableModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.Get('X');
        Row.Name := 'Z';
        Row.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a Delete of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableDelete_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPageTableDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.Get('X');
        Row.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a ModifyAll of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableModifyAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPageTableModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a DeleteAll of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableDeleteAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPageTableDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a RecordRef Modify of the page's table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PageTableRecRefModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenPageTableRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Row");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        Row.DeleteAll();
    end;

    // The reopen after a Modify of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenAutoIncModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.FindFirst();
        Auto.Name := 'Z';
        Auto.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncDelete_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenAutoIncDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.FindFirst();
        Auto.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncModifyAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenAutoIncModifyAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncDeleteAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenAutoIncDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a RecordRef Modify of the AutoIncrement table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_AutoIncRecRefModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenAutoIncRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other AutoInc");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFlowFieldModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.Get('X');
        Flow.Modify();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldDelete_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFlowFieldDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.Get('X');
        Flow.Delete();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldDeleteAll_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFlowFieldDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a RecordRef Modify of the FlowField table after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FlowFieldRecRefModify_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenFlowFieldRecRefModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other Flow");
        RecRef.FindFirst();
        RecRef.Modify();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on no row after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllNoRow_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideModifyAllNoRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on two rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllTwoRows_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideModifyAllTwoRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on ten rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllTenRows_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideModifyAllTenRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        for I := 0 to 9 do begin
            Other.Init();
            Other."No." := 'X' + Format(I);
            Other.Insert();
        end;
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a ModifyAll of the two-field table on one row of two through a filter, after a read in the first
    // open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideModifyAllFiltered_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideModifyAllFiltered_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.SetRange("No.", 'X');
        Other.ModifyAll(Name, 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on no row after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllNoRow_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideDeleteAllNoRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on two rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllTwoRows_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideDeleteAllTwoRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on ten rows after a read in the first open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllTenRows_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideDeleteAllTenRows_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        for I := 0 to 9 do begin
            Other.Init();
            Other."No." := 'X' + Format(I);
            Other.Insert();
        end;
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a DeleteAll of the two-field table on one row of two through a filter, after a read in the first
    // open: two reads (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_WideDeleteAllFiltered_FieldRead, its again).
    [Test]
    procedure Field_FirstOpenWideDeleteAllFiltered_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.SetRange("No.", 'X');
        Other.DeleteAll();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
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

    // The reopen after a part filter that leaves no row (corpus PR 2157 _FirstOpenPartFilterNoRow_Reopen) in the first
    // open: two reads.
    [Test]
    procedure Update_FirstOpenPartFilterNoRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part filter on Name (corpus PR 2157 _FirstOpenPartFilterName_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenPartFilterName_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter(Name, 'bravo');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two part Next (corpus PR 2157 _FirstOpenPartTwoNext_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenPartTwoNext_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part filter, then Next (corpus PR 2157 _FirstOpenPartFilterNext_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenPartFilterNext_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Lines.Next();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part Next, then a filter (corpus PR 2157 _FirstOpenPartNextFilter_Reopen) in the first open:
    // two reads.
    [Test]
    procedure Update_FirstOpenPartNextFilter_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two part filters (corpus PR 2157 _FirstOpenPartTwoFilters_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenPartTwoFilters_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R1..R2');
        H.Lines.Filter.SetFilter(Name, 'bravo');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after AssertEquals on HostNo and NoCtl (corpus PR 2157 HostUpdatesPart_FirstOpenAssertEquals_Reopen, and
    // each field cell's again) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenAssertEquals_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.AssertEquals('H');
        H.Lines.NoCtl.AssertEquals('R1');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after forty reads (corpus PR 2157 HostUpdatesPart_FirstOpenFortyReads_Reopen, and each field cell's
    // again) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenFortyReads_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        for I := 1 to 20 do
            if H.HostNo.Value() + H.Lines.NoCtl.Value() <> 'HR1' then
                Error('reads');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert of the test into a table of its own between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTestInsert_Reopen, and HostFieldUpdatesPart_Reopen_TestInsert_FieldRead's again) in the
    // first open: two reads.
    [Test]
    procedure Update_FirstOpenTestInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.Lines.NoCtl.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Visible of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenVisible_Reopen, and
    // HostFieldUpdatesPart_Reopen_Visible_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenVisible_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Visible();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Editable of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenEditable_Reopen, and
    // HostFieldUpdatesPart_Reopen_Editable_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenEditable_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Editable();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Enabled of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenEnabled_Reopen, and
    // HostFieldUpdatesPart_Reopen_Enabled_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenEnabled_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Enabled();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Caption of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenCaption_Reopen, and
    // HostFieldUpdatesPart_Reopen_Caption_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenCaption_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Caption();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a failed AssertEquals on HostNo (corpus PR 2157
    // HostUpdatesPart_FirstOpenFailedAssertEquals_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenFailedAssertEquals_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        asserterror H.HostNo.AssertEquals('X');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the test between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTestModify_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenTestModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Modify();
        H.Lines.NoCtl.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the test between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTestDelete_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenTestDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Delete();
        H.Lines.NoCtl.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two Inserts of the test between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTwoInserts_Reopen) in the first open: two reads.
    [Test]
    procedure Update_FirstOpenTwoInserts_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.Lines.NoCtl.Value();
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

    // The reopen after a part filter that leaves no row (corpus PR 2157 _FirstOpenPartFilterNoRow_Reopen) in the first
    // open: two reads.
    [Test]
    procedure Field_FirstOpenPartFilterNoRow_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'Z');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part filter on Name (corpus PR 2157 _FirstOpenPartFilterName_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenPartFilterName_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter(Name, 'bravo');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two part Next (corpus PR 2157 _FirstOpenPartTwoNext_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenPartTwoNext_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part filter, then Next (corpus PR 2157 _FirstOpenPartFilterNext_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenPartFilterNext_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Lines.Next();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a part Next, then a filter (corpus PR 2157 _FirstOpenPartNextFilter_Reopen) in the first open:
    // two reads.
    [Test]
    procedure Field_FirstOpenPartNextFilter_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Next();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two part filters (corpus PR 2157 _FirstOpenPartTwoFilters_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenPartTwoFilters_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R1..R2');
        H.Lines.Filter.SetFilter(Name, 'bravo');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after AssertEquals on HostNo and NoCtl (corpus PR 2157 HostUpdatesPart_FirstOpenAssertEquals_Reopen, and
    // each field cell's again) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenAssertEquals_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.AssertEquals('H');
        H.Lines.NoCtl.AssertEquals('R1');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after forty reads (corpus PR 2157 HostUpdatesPart_FirstOpenFortyReads_Reopen, and each field cell's
    // again) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenFortyReads_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        for I := 1 to 20 do
            if H.HostNo.Value() + H.Lines.NoCtl.Value() <> 'HR1' then
                Error('reads');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after an Insert of the test into a table of its own between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTestInsert_Reopen, and HostFieldUpdatesPart_Reopen_TestInsert_FieldRead's again) in the
    // first open: two reads.
    [Test]
    procedure Field_FirstOpenTestInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.Lines.NoCtl.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Visible of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenVisible_Reopen, and
    // HostFieldUpdatesPart_Reopen_Visible_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenVisible_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Visible();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Editable of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenEditable_Reopen, and
    // HostFieldUpdatesPart_Reopen_Editable_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenEditable_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Editable();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Enabled of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenEnabled_Reopen, and
    // HostFieldUpdatesPart_Reopen_Enabled_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenEnabled_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Enabled();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after Caption of HostNo (corpus PR 2157 HostUpdatesPart_FirstOpenCaption_Reopen, and
    // HostFieldUpdatesPart_Reopen_Caption_FieldRead's again) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenCaption_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.HostNo.Caption();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a failed AssertEquals on HostNo (corpus PR 2157
    // HostUpdatesPart_FirstOpenFailedAssertEquals_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenFailedAssertEquals_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        asserterror H.HostNo.AssertEquals('X');
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Modify of the test between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTestModify_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenTestModify_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Modify();
        H.Lines.NoCtl.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after a Delete of the test between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTestDelete_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenTestDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Delete();
        H.Lines.NoCtl.Value();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // The reopen after two Inserts of the test between two reads (corpus PR 2157
    // HostUpdatesPart_FirstOpenTwoInserts_Reopen) in the first open: two reads.
    [Test]
    procedure Field_FirstOpenTwoInserts_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        H.Lines.NoCtl.Value();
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

    // The field cell's open, then AssertEquals on the field as the first call: U, with no new run of its source (corpus
    // PR 2157 HostFieldUpdatesPart_Reopen_FieldAssertEquals).
    [Test]
    procedure Field_AssertEqualsPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.PartUpdate.AssertEquals('U');
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // AssertEquals on the part's field, then a read of the field (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartAssertEquals_FieldRead).
    [Test]
    procedure Field_PartAssertEquals_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.NoCtl.AssertEquals('R1');
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // Forty reads of the host's and the part's fields, then a read of the field: more calls than the page keeps in order
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FortyReads_FieldRead).
    [Test]
    procedure Field_FortyReads_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        for I := 1 to 20 do
            if H.HostNo.Value() + H.Lines.NoCtl.Value() <> 'HR1' then
                Error('reads');
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // An Insert of the test into a table of its own between two reads, then a read of the field (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TestInsert_FieldRead).
    [Test]
    procedure Field_TestInsert_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        H.OpenView();
        Log.Clear();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: Visible, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_Visible_FieldRead).
    [Test]
    procedure Field_Visible_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Visible();
        H.PartUpdate.Visible();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: Editable, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_Editable_FieldRead).
    [Test]
    procedure Field_Editable_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Editable();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: Enabled, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_Enabled_FieldRead).
    [Test]
    procedure Field_Enabled_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Enabled();
        H.PartUpdate.Enabled();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: Caption, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_Caption_FieldRead).
    [Test]
    procedure Field_Caption_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.Caption();
        H.PartUpdate.Caption();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: FailedAssertEquals, then a read of the field gives U with no new run of its source
    // (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_FailedAssertEquals_FieldRead).
    [Test]
    procedure Field_FailedAssertEquals_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        asserterror H.PartUpdate.AssertEquals('X');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: PartFilter, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartFilter_FieldRead).
    [Test]
    procedure Field_PartFilter_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R2' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: PartNext, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartNext_FieldRead).
    [Test]
    procedure Field_PartNext_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Next();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R2' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: TestModify, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TestModify_FieldRead).
    [Test]
    procedure Field_TestModify_ReadPartUpdate()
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
        Other.Get('X');
        Other.Modify();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: TestDelete, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TestDelete_FieldRead).
    [Test]
    procedure Field_TestDelete_ReadPartUpdate()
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
        Other.Get('X');
        Other.Delete();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: TwoInserts, then a read of the field gives U with no new run of its source (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_TwoInserts_FieldRead).
    [Test]
    procedure Field_TwoInserts_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Other."No." := 'Y';
        Other.Insert();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: the part's Last, then a read of the field gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartLast_FieldRead).
    [Test]
    procedure Field_PartLast_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Last();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R3' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: the part's Next, then Previous, then a read of the field gives U with no new run of
    // its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartNextPrevious_FieldRead).
    [Test]
    procedure Field_PartNextPrevious_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Next();
        H.Lines.Previous();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: three part Next, the third answering No, then a read of the field gives U with no new
    // run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartNextNo_FieldRead).
    [Test]
    procedure Field_PartNextNo_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        if H.Lines.Next() then
            Error('moved');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R3' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: Visible of the part, then a read of the field gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartVisible_FieldRead).
    [Test]
    procedure Field_PartVisible_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Visible();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: Editable of the part, then a read of the field gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartEditable_FieldRead).
    [Test]
    procedure Field_PartEditable_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Editable();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a ModifyAll of the test after a read, then a read of the field gives U with no new
    // run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_TestModifyAll_FieldRead).
    [Test]
    procedure Field_TestModifyAll_ReadPartUpdate()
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
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the test after a read, then a read of the field gives U with no new
    // run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_TestDeleteAll_FieldRead).
    [Test]
    procedure Field_TestDeleteAll_ReadPartUpdate()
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
        Other.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Modify through a RecordRef after a read, then a read of the field gives U with no
    // new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_RecRefModify_FieldRead).
    [Test]
    procedure Field_RecRefModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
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
        RecRef.Open(Database::"NB10656 Other");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: an Insert into the page's table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PageTableInsert_FieldRead).
    [Test]
    procedure Field_PageTableInsert_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Row.DeleteAll();
    end;

    // After the field cell's open: an Insert into a table with an AutoIncrement key after a read, then a read of the
    // field gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_AutoIncInsert_FieldRead).
    [Test]
    procedure Field_AutoIncInsert_ReadPartUpdate()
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
        Auto.Insert();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: an Insert into a table with a FlowField after a read, then a read of the field gives
    // U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FlowFieldInsert_FieldRead).
    [Test]
    procedure Field_FlowFieldInsert_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Flow.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: an Insert of the test before any other call, then a read of the field gives U with no
    // new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FirstInsert_FieldRead).
    [Test]
    procedure Field_FirstInsert_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        H.OpenView();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Modify of the test before any other call, then a read of the field gives U with no
    // new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FirstModify_FieldRead).
    [Test]
    procedure Field_FirstModify_ReadPartUpdate()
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
        Other.Get('X');
        Other.Modify();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Delete of the test before any other call, then a read of the field gives U with no
    // new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FirstDelete_FieldRead).
    [Test]
    procedure Field_FirstDelete_ReadPartUpdate()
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
        Other.Get('X');
        Other.Delete();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a ModifyAll of the test before any other call, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FirstModifyAll_FieldRead).
    [Test]
    procedure Field_FirstModifyAll_ReadPartUpdate()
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
        Other.ModifyAll(Name, 'Z');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: the part's Last, then Previous, then a read of the field gives U with no new run of
    // its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartLastPrevious_FieldRead).
    [Test]
    procedure Field_PartLastPrevious_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Last();
        H.Lines.Previous();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R2' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: two part Next, then Previous, then a read of the field gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartTwoNextPrevious_FieldRead).
    [Test]
    procedure Field_PartTwoNextPrevious_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.Lines.Next();
        H.Lines.Next();
        H.Lines.Previous();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R2' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a SetValue of HostNo to the value it holds, then a read of the field gives U with no
    // new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_HostSetValue_FieldRead).
    [Test]
    procedure Field_HostSetValue_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        H.HostNo.SetValue('H');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the key-only table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_OtherDeleteAll_FieldRead).
    [Test]
    procedure Field_OtherDeleteAll_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        KeyOnly: Record "NB10656 Other Key";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        KeyOnly.DeleteAll();
        KeyOnly.Init();
        KeyOnly."No." := 'X';
        KeyOnly.Insert();
        H.OpenView();
        H.HostNo.Value();
        KeyOnly.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a RecordRef Modify of the key-only table after a read, then a read of the field gives
    // U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_OtherRecRefModify_FieldRead).
    [Test]
    procedure Field_OtherRecRefModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        KeyOnly: Record "NB10656 Other Key";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        KeyOnly.DeleteAll();
        KeyOnly.Init();
        KeyOnly."No." := 'X';
        KeyOnly.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other Key");
        RecRef.FindFirst();
        RecRef.Modify();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: an Insert into the two-field table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideInsert_FieldRead).
    [Test]
    procedure Field_WideInsert_ReadPartUpdate()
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
        Other.Init();
        Other."No." := 'Y';
        Other.Insert();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Modify of the two-field table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideModify_FieldRead).
    [Test]
    procedure Field_WideModify_ReadPartUpdate()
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
        Other.Get('X');
        Other.Name := 'Z';
        Other.Modify();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Delete of the two-field table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideDelete_FieldRead).
    [Test]
    procedure Field_WideDelete_ReadPartUpdate()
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
        Other.Get('X');
        Other.Delete();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Modify of the page's table after a read, then a read of the field gives U with no
    // new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PageTableModify_FieldRead).
    [Test]
    procedure Field_PageTableModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.Get('X');
        Row.Name := 'Z';
        Row.Modify();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Row.DeleteAll();
    end;

    // After the field cell's open: a Delete of the page's table after a read, then a read of the field gives U with no
    // new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PageTableDelete_FieldRead).
    [Test]
    procedure Field_PageTableDelete_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.Get('X');
        Row.Delete();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Row.DeleteAll();
    end;

    // After the field cell's open: a ModifyAll of the page's table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PageTableModifyAll_FieldRead).
    [Test]
    procedure Field_PageTableModifyAll_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.ModifyAll(Name, 'Z');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Row.DeleteAll();
    end;

    // After the field cell's open: a DeleteAll of the page's table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PageTableDeleteAll_FieldRead).
    [Test]
    procedure Field_PageTableDeleteAll_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        Row.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Row.DeleteAll();
    end;

    // After the field cell's open: a RecordRef Modify of the page's table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_PageTableRecRefModify_FieldRead).
    [Test]
    procedure Field_PageTableRecRefModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Row: Record "NB10656 Row";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'X';
        Row.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Row");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Row.DeleteAll();
    end;

    // After the field cell's open: a Modify of the AutoIncrement table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_AutoIncModify_FieldRead).
    [Test]
    procedure Field_AutoIncModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.FindFirst();
        Auto.Name := 'Z';
        Auto.Modify();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Delete of the AutoIncrement table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_AutoIncDelete_FieldRead).
    [Test]
    procedure Field_AutoIncDelete_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.FindFirst();
        Auto.Delete();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a ModifyAll of the AutoIncrement table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_AutoIncModifyAll_FieldRead).
    [Test]
    procedure Field_AutoIncModifyAll_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.ModifyAll(Name, 'Z');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the AutoIncrement table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_AutoIncDeleteAll_FieldRead).
    [Test]
    procedure Field_AutoIncDeleteAll_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        Auto.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a RecordRef Modify of the AutoIncrement table after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_AutoIncRecRefModify_FieldRead).
    [Test]
    procedure Field_AutoIncRecRefModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Auto: Record "NB10656 Other AutoInc";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Auto.DeleteAll();
        Auto.Init();
        Auto.Name := 'A';
        Auto.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other AutoInc");
        RecRef.FindFirst();
        RecRef.Field(2).Value := 'Z';
        RecRef.Modify();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Modify of the FlowField table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FlowFieldModify_FieldRead).
    [Test]
    procedure Field_FlowFieldModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.Get('X');
        Flow.Modify();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a Delete of the FlowField table after a read, then a read of the field gives U with
    // no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FlowFieldDelete_FieldRead).
    [Test]
    procedure Field_FlowFieldDelete_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.Get('X');
        Flow.Delete();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the FlowField table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FlowFieldDeleteAll_FieldRead).
    [Test]
    procedure Field_FlowFieldDeleteAll_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        Flow.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a RecordRef Modify of the FlowField table after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_FlowFieldRecRefModify_FieldRead).
    [Test]
    procedure Field_FlowFieldRecRefModify_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Flow: Record "NB10656 Other Flow";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Flow.DeleteAll();
        Flow.Init();
        Flow."No." := 'X';
        Flow.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other Flow");
        RecRef.FindFirst();
        RecRef.Modify();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a ModifyAll of the two-field table on no row after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideModifyAllNoRow_FieldRead).
    [Test]
    procedure Field_WideModifyAllNoRow_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a ModifyAll of the two-field table on two rows after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideModifyAllTwoRows_FieldRead).
    [Test]
    procedure Field_WideModifyAllTwoRows_ReadPartUpdate()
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
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a ModifyAll of the two-field table on ten rows after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideModifyAllTenRows_FieldRead).
    [Test]
    procedure Field_WideModifyAllTenRows_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        for I := 0 to 9 do begin
            Other.Init();
            Other."No." := 'X' + Format(I);
            Other.Insert();
        end;
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a ModifyAll of the two-field table on one row of two through a filter, after a read,
    // then a read of the field gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideModifyAllFiltered_FieldRead).
    [Test]
    procedure Field_WideModifyAllFiltered_ReadPartUpdate()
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
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.SetRange("No.", 'X');
        Other.ModifyAll(Name, 'Z');
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the two-field table on no row after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideDeleteAllNoRow_FieldRead).
    [Test]
    procedure Field_WideDeleteAllNoRow_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the two-field table on two rows after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideDeleteAllTwoRows_FieldRead).
    [Test]
    procedure Field_WideDeleteAllTwoRows_ReadPartUpdate()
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
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the two-field table on ten rows after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideDeleteAllTenRows_FieldRead).
    [Test]
    procedure Field_WideDeleteAllTenRows_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        I: Integer;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        Other.DeleteAll();
        for I := 0 to 9 do begin
            Other.Init();
            Other."No." := 'X' + Format(I);
            Other.Insert();
        end;
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // After the field cell's open: a DeleteAll of the two-field table on one row of two through a filter, after a read,
    // then a read of the field gives U with no new run of its source
    // (corpus PR 2157 HostFieldUpdatesPart_Reopen_WideDeleteAllFiltered_FieldRead).
    [Test]
    procedure Field_WideDeleteAllFiltered_ReadPartUpdate()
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
        Other."No." := 'Y';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.SetRange("No.", 'X');
        Other.DeleteAll();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The part's Last, then Previous, after the field cell's open: the steps read nothing in the log, with no
    // Log.Clear() before the check (corpus PR 2157 HostFieldUpdatesPart_Reopen_PartLastPrevious_FieldRead, step).
    [Test]
    procedure Field_PartLastPrevious_StepLog()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.Last();
        H.Lines.Previous();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R2' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // Two part Next, then Previous: the steps read nothing in the log (corpus PR 2157
    // HostFieldUpdatesPart_Reopen_PartTwoNextPrevious_FieldRead, step).
    [Test]
    procedure Field_PartTwoNextPrevious_StepLog()
    var
        H: TestPage "NB10656 Host Field";
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        Log.Clear();
        H.Lines.Next();
        H.Lines.Next();
        H.Lines.Previous();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R2' then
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

    // After the field cell's open: an Insert(true) of the two-field table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_WideInsertRunTrigger_FieldRead).
    [Test]
    procedure Field_WideInsertRunTrigger_ReadPartUpdate()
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
        Other.Init();
        Other."No." := 'Y';
        Other.Insert(true);
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after an Insert(true) of the two-field table after a read in the first open: two reads (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_WideInsertRunTrigger_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideInsertRunTrigger_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Init();
        Other."No." := 'Y';
        Other.Insert(true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: a Modify(true) of the two-field table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_WideModifyRunTrigger_FieldRead).
    [Test]
    procedure Field_WideModifyRunTrigger_ReadPartUpdate()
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
        Other.Get('X');
        Other.Name := 'Z';
        Other.Modify(true);
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after a Modify(true) of the two-field table after a read in the first open: two reads (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_WideModifyRunTrigger_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideModifyRunTrigger_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Name := 'Z';
        Other.Modify(true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: a Delete(true) of the two-field table after a read, then a read of the field gives U
    // with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_WideDeleteRunTrigger_FieldRead).
    [Test]
    procedure Field_WideDeleteRunTrigger_ReadPartUpdate()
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
        Other.Get('X');
        Other.Delete(true);
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after a Delete(true) of the two-field table after a read in the first open: two reads (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_WideDeleteRunTrigger_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideDeleteRunTrigger_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.Get('X');
        Other.Delete(true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: a ModifyAll(Name, 'Z', true) of the two-field table after a read, then a read of the
    // field gives U with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_WideModifyAllRunTrigger_FieldRead).
    [Test]
    procedure Field_WideModifyAllRunTrigger_ReadPartUpdate()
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
        Other.ModifyAll(Name, 'Z', true);
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after a ModifyAll(Name, 'Z', true) of the two-field table after a read in the first open: two reads
    // (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_WideModifyAllRunTrigger_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideModifyAllRunTrigger_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.ModifyAll(Name, 'Z', true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: a DeleteAll(true) of the two-field table after a read, then a read of the field gives
    // U with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_WideDeleteAllRunTrigger_FieldRead).
    [Test]
    procedure Field_WideDeleteAllRunTrigger_ReadPartUpdate()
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
        Other.DeleteAll(true);
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after a DeleteAll(true) of the two-field table after a read in the first open: two reads (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_WideDeleteAllRunTrigger_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenWideDeleteAllRunTrigger_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        Other.DeleteAll(true);
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: a RecordRef Insert of the two-field table after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_RecRefInsert_FieldRead).
    [Test]
    procedure Field_RecRefInsert_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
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
        RecRef.Open(Database::"NB10656 Other");
        RecRef.Init();
        RecRef.Field(1).Value := 'Y';
        RecRef.Insert();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after a RecordRef Insert of the two-field table after a read in the first open: two reads (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_RecRefInsert_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenRecRefInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other");
        RecRef.Init();
        RecRef.Field(1).Value := 'Y';
        RecRef.Insert();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: a RecordRef Delete of the two-field table after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_RecRefDelete_FieldRead).
    [Test]
    procedure Field_RecRefDelete_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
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
        RecRef.Open(Database::"NB10656 Other");
        RecRef.FindFirst();
        RecRef.Delete();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after a RecordRef Delete of the two-field table after a read in the first open: two reads (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_RecRefDelete_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenRecRefDelete_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other");
        RecRef.FindFirst();
        RecRef.Delete();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: a RecordRef DeleteAll of the two-field table after a read, then a read of the field
    // gives U with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_RecRefDeleteAll_FieldRead).
    [Test]
    procedure Field_RecRefDeleteAll_ReadPartUpdate()
    var
        H: TestPage "NB10656 Host Field";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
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
        RecRef.Open(Database::"NB10656 Other");
        RecRef.DeleteAll();
        RecRef.Close();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after a RecordRef DeleteAll of the two-field table after a read in the first open: two reads (corpus PR 2191
    // HostFieldUpdatesPart_Reopen_RecRefDeleteAll_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenRecRefDeleteAll_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Other: Record "NB10656 Other";
        RecRef: RecordRef;
    begin
        Initialize(Mode::FirstRow);
        Other.DeleteAll();
        Other.Init();
        Other."No." := 'X';
        Other.Insert();
        H.OpenView();
        H.HostNo.Value();
        RecRef.Open(Database::"NB10656 Other");
        RecRef.DeleteAll();
        RecRef.Close();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // After the field cell's open: an Insert into the table whose Name is NotBlank after a read, then a read of the
    // field gives U with no new run of its source
    // (corpus PR 2191 HostFieldUpdatesPart_Reopen_PropsInsert_FieldRead).
    [Test]
    procedure Field_PropsInsert_ReadPartUpdate()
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
        Props.Insert();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
    end;

    // The reopen after an Insert into the table whose Name is NotBlank after a read in the first open: two reads (corpus
    // PR 2191
    // HostFieldUpdatesPart_Reopen_PropsInsert_FieldRead, its again).
    [Test]
    procedure Update_FirstOpenPropsInsert_Reopen_ReadsTwice()
    var
        H: TestPage "NB10656 Host Update";
        Props: Record "NB10656 Other Props";
    begin
        Initialize(Mode::FirstRow);
        Props.DeleteAll();
        H.OpenView();
        H.HostNo.Value();
        Props.Init();
        Props."No." := 'Y';
        Props.Name := 'N';
        Props.Insert();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;

    // Review round 7 of al-runner PR 10673 (HIGH 5): after the field cell's open, a SetValue of HostNo to the value it
    // holds returns with no error, HostNo reads H, the field reads U with an empty log, the part stays on R1, and the next
    // open reads the part twice (corpus PR 2157 HostFieldUpdatesPart_Reopen_HostSetValue_FieldRead).
    [Test]
    procedure Field_SetValueSame_SetterHostReadReopen()
    var
        H: TestPage "NB10656 Host Field";
        SetOk: Boolean;
        SetError: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        SetOk := TrySetHostNo(H, 'H');
        SetError := GetLastErrorText();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.HostNo.Value() <> 'H' then
            Error('host %1', H.HostNo.Value());
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        // The setter's outcome last, so the read and the reopen above run whatever it was.
        if not SetOk then
            Error('setter %1', SetError);
    end;

    // The same with a value longer than the field (corpus PR 2157 HostFieldUpdatesPart_Reopen_HostSetValueTooLong_FieldRead:
    // on BC the SetValue returns with no error and HostNo stays H). The runner fails the SetValue (al-runner issue 10754,
    // main's setter): the read and the reopen are served, and the test fails at its last line until 10754 is fixed.
    [Test]
    procedure Field_SetValueTooLong_SetterHostReadReopen()
    var
        H: TestPage "NB10656 Host Field";
        SetOk: Boolean;
        SetError: Text;
    begin
        Initialize(Mode::FirstRow);
        H.OpenView();
        H.Close();
        H.OpenView();
        SetOk := TrySetHostNo(H, 'ABCDEFGHIJK');
        SetError := GetLastErrorText();
        Log.Clear();
        if H.PartUpdate.Value() <> 'U' then
            Error('field %1', H.PartUpdate.Value());
        Check(Log.Dump(), '');
        if H.HostNo.Value() <> 'H' then
            Error('host %1', H.HostNo.Value());
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('part row %1', H.Lines.NoCtl.Value());
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
        // The setter's outcome last, so the read and the reopen above run whatever it was.
        if not SetOk then
            Error('setter %1', SetError);
    end;

    [TryFunction]
    local procedure TrySetHostNo(var H: TestPage "NB10656 Host Field"; Value: Text)
    begin
        H.HostNo.SetValue(Value);
    end;
}
