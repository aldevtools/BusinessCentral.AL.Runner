// Neighbors of the asserterror cells of an Update report run without its request page (al-runner issue 8976; corpus pull
// request 1725, record/TxTypeUpdateReportAssertError.al). Each test has its own codeunit, so a
// refused run leaves nothing to the next test. Each test ends with Commit() and CurrentTransactionType(UpdateNoLocks).
table 50970 "NB TxA Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Touched; Boolean) { }
        field(3; Fail; Boolean) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// A request page, TransactionType = Update; it modifies the rows of its data item and fails a TestField on a row with Fail.
report 50971 "NB TxA Refresh"
{
    ProcessingOnly = true;
    TransactionType = Update;

    dataset
    {
        dataitem(Row; "NB TxA Row")
        {
            RequestFilterFields = "Entry No.";

            trigger OnAfterGetRecord()
            begin
                Touched := true;
                Modify();
                TestField(Fail, false);
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Direction; Direction) { ApplicationArea = All; }
            }
        }
    }

    var
        Direction: Option Forward,Backward;
}

codeunit 50972 "NB TxA Help"
{
    procedure InsertRow(EntryNo: Integer; Fail: Boolean)
    var
        R: Record "NB TxA Row";
    begin
        R."Entry No." := EntryNo;
        R.Fail := Fail;
        R.Insert();
    end;

    procedure Check(EntryNo: Integer; ExpectedError: Text)
    var
        R: Record "NB TxA Row";
    begin
        if GetLastErrorText() <> ExpectedError then
            Error('error: %1', GetLastErrorText());
        if not R.Get(EntryNo) then
            Error('the row committed by the first Commit is gone');
        if R.Touched then
            Error('the report''s Modify survived the trapped error');
        if Format(CurrentTransactionType()) <> 'Update' then
            Error('type: %1', CurrentTransactionType());
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;
}

// The library steps, in the procedure the test calls.
codeunit 50973 "NB TxA Library"
{
    procedure Refresh(var R: Record "NB TxA Row"; ErrorAfterRun: Boolean; Modal: Boolean; ReadFirst: Boolean)
    var
        Tmp: Record "NB TxA Row";
        Rep: Report "NB TxA Refresh";
        Saved: TransactionType;
    begin
        Commit();
        Saved := CurrentTransactionType;
        CurrentTransactionType(TransactionType::Update);
        if ReadFirst then
            Tmp.FindFirst();
        if R.HasFilter then
            Tmp.CopyFilters(R)
        else begin
            R.Get(R."Entry No.");
            Tmp.SetRange("Entry No.", R."Entry No.");
        end;
        Rep.SetTableView(Tmp);
        Rep.UseRequestPage := false;
        if Modal then
            Rep.RunModal()
        else
            Rep.Run();
        if ErrorAfterRun then
            Error('nb error after the run');
        Commit();
        CurrentTransactionType(Saved);
    end;

    // The same steps one procedure deeper.
    procedure RefreshDeeper(var R: Record "NB TxA Row")
    begin
        Refresh(R, false, true, false);
    end;

    // The asserterror in the library, around the steps.
    procedure TrapRefresh(var R: Record "NB TxA Row")
    begin
        asserterror Refresh(R, false, true, false);
    end;

    // The steps inside an asserterror block of the library procedure the test calls.
    procedure TrapBlock(var R: Record "NB TxA Row")
    var
        Rep: Report "NB TxA Refresh";
    begin
        asserterror begin
            Commit();
            CurrentTransactionType(TransactionType::Update);
            Rep.SetTableView(R);
            Rep.UseRequestPage := false;
            Rep.RunModal();
            Error('nb error after the run');
        end;
    end;

    // The Commit and the set, in one call.
    procedure CommitAndSet()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
    end;

    // The run and an error after it, in the next call.
    procedure RunThenError(var R: Record "NB TxA Row")
    var
        Rep: Report "NB TxA Refresh";
    begin
        Rep.SetTableView(R);
        Rep.UseRequestPage := false;
        Rep.RunModal();
        Error('nb error after the run');
    end;
}

codeunit 50974 "NB TxA FilterPath_Repor 0"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterPath_ReportFails()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970000, true);
        R.SetRange("Entry No.", 50970000);
        asserterror Lib.Refresh(R, false, true, false);
        Help.Check(50970000, 'Fail must be equal to ''No''  in NB TxA Row: Entry No.=50970000. Current value is ''Yes''.');
    end;
}

codeunit 50975 "NB TxA FilterPath_Error 1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterPath_ErrorAfterRun()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970001, false);
        R.SetRange("Entry No.", 50970001);
        asserterror Lib.Refresh(R, true, true, false);
        Help.Check(50970001, 'nb error after the run');
    end;
}

codeunit 50976 "NB TxA GetPath_ReportFa 2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetPath_ReportFails()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970002, true);
        R."Entry No." := 50970002;
        asserterror Lib.Refresh(R, false, true, false);
        Help.Check(50970002, 'Fail must be equal to ''No''  in NB TxA Row: Entry No.=50970002. Current value is ''Yes''.');
    end;
}

codeunit 50977 "NB TxA GetPath_ErrorAft 3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GetPath_ErrorAfterRun()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970003, false);
        R."Entry No." := 50970003;
        asserterror Lib.Refresh(R, true, true, false);
        Help.Check(50970003, 'nb error after the run');
    end;
}

codeunit 50978 "NB TxA FilterPath_Run_R 4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterPath_Run_ReportFails()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970004, true);
        R.SetRange("Entry No.", 50970004);
        asserterror Lib.Refresh(R, false, false, false);
        Help.Check(50970004, 'Fail must be equal to ''No''  in NB TxA Row: Entry No.=50970004. Current value is ''Yes''.');
    end;
}

codeunit 50979 "NB TxA FilterPath_FindF 5"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterPath_FindFirstAfterSet_ReportFails()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970005, true);
        R.SetRange("Entry No.", 50970005);
        asserterror Lib.Refresh(R, false, true, true);
        Help.Check(50970005, 'Fail must be equal to ''No''  in NB TxA Row: Entry No.=50970005. Current value is ''Yes''.');
    end;
}

codeunit 50980 "NB TxA FilterPath_OneDe 6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterPath_OneDeeper_ReportFails()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970006, true);
        R.SetRange("Entry No.", 50970006);
        asserterror Lib.RefreshDeeper(R);
        Help.Check(50970006, 'Fail must be equal to ''No''  in NB TxA Row: Entry No.=50970006. Current value is ''Yes''.');
    end;
}

codeunit 50981 "NB TxA FilterPath_Asser 7"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterPath_AssertErrorInLibrary_ReportFails()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970007, true);
        R.SetRange("Entry No.", 50970007);
        Lib.TrapRefresh(R);
        Help.Check(50970007, 'Fail must be equal to ''No''  in NB TxA Row: Entry No.=50970007. Current value is ''Yes''.');
    end;
}

codeunit 50982 "NB TxA CommitSetBeforeA 8"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure RunThenError(var R: Record "NB TxA Row")
    var
        Rep: Report "NB TxA Refresh";
    begin
        Rep.SetTableView(R);
        Rep.UseRequestPage := false;
        Rep.RunModal();
        Error('nb error after the run');
    end;

    [Test]
    procedure CommitSetBeforeAssertError_ErrorAfterRun()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970008, false);
        Commit();
        CurrentTransactionType(TransactionType::Update);
        R.SetRange("Entry No.", 50970008);
        asserterror RunThenError(R);
        Help.Check(50970008, 'nb error after the run');
    end;
}

codeunit 50983 "NB TxA TrapBlockInLibra 9"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TrapBlockInLibrary_ErrorAfterRun()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970009, false);
        R.SetRange("Entry No.", 50970009);
        Lib.TrapBlock(R);
        Help.Check(50970009, 'nb error after the run');
    end;
}

codeunit 50984 "NB TxA SplitCommitAndR 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SplitCommitAndRun_ErrorAfterRun()
    var
        R: Record "NB TxA Row";
        Lib: Codeunit "NB TxA Library";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970010, false);
        R.SetRange("Entry No.", 50970010);
        asserterror begin
            Lib.CommitAndSet();
            Lib.RunThenError(R);
        end;
        Help.Check(50970010, 'nb error after the run');
    end;
}

codeunit 50985 "NB TxA LocalHelperSte 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The library steps in a local procedure of the test codeunit.
    local procedure Steps(var R: Record "NB TxA Row")
    var
        Rep: Report "NB TxA Refresh";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Rep.SetTableView(R);
        Rep.UseRequestPage := false;
        Rep.RunModal();
        Error('nb error after the run');
    end;

    [Test]
    procedure LocalHelperSteps_ErrorAfterRun()
    var
        R: Record "NB TxA Row";
        Help: Codeunit "NB TxA Help";
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Help.InsertRow(50970011, false);
        R.SetRange("Entry No.", 50970011);
        asserterror Steps(R);
        Help.Check(50970011, 'nb error after the run');
    end;
}
