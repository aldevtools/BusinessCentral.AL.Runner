codeunit 50110 "NB TT Commit"
{
    Subtype = Test;

    // The codeunit's first test method: the test runner's transaction may be open.
    [Test]
    procedure First_CommitAtTheStart()
    var
        Check: Codeunit "NB TT Check";
    begin
        Commit();
        Check.TypeIs('UpdateNoLocks');
    end;

    [Test]
    procedure Snapshot_FindFirst()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if Row.FindFirst() then;
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_NoCall()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_FindFirst()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Browse);
        if Row.FindFirst() then;
        Commit();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_NoCall()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Browse);
        Commit();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Report_FindFirst()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Report);
        if Row.FindFirst() then;
        Commit();
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure Report_NoCall()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Report);
        Commit();
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_TwoCommits()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if Row.FindFirst() then;
        Commit();
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_Insert()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 1;
        Row.Insert();
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_NoCall()
    var
        Check: Codeunit "NB TT Check";
    begin
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_FindFirst()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        if Row.FindFirst() then;
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_LockTable()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row.LockTable();
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_Get()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if Row.Get(5) then;
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    // A procedure of another codeunit, called by the test.
    [Test]
    procedure Snapshot_Procedure()
    var
        Check: Codeunit "NB TT Check";
        Committer: Codeunit "NB TT Committer";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        Committer.CommitNow();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_TryFunction()
    var
        Check: Codeunit "NB TT Check";
        Committer: Codeunit "NB TT Committer";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        Committer.TryCommit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_CodeunitRun()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        Codeunit.Run(Codeunit::"NB TT Committer");
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_FieldTrigger()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Validate("Commit Now", true);
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_CommitInReport()
    var
        CommitReport: Report "NB TT Commit Report";
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        CommitReport.Run();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_InsertThenGet()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 20;
        Row.Insert();
        Row.Get(20);
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_ReadThenInsert()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        if Row.FindFirst() then;
        Row."Entry No." := 21;
        Row.Insert();
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_InsertThenModify()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 22;
        Row.Insert();
        Row."Other No." := 1;
        Row.Modify();
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_Query()
    var
        Check: Codeunit "NB TT Check";
        RowQuery: Query "NB TT Rows";
    begin
        RowQuery.Open();
        if RowQuery.Read() then;
        RowQuery.Close();
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_Query()
    var
        Check: Codeunit "NB TT Check";
        RowQuery: Query "NB TT Rows";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        RowQuery.Open();
        if RowQuery.Read() then;
        RowQuery.Close();
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_StorageRead()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if IsolatedStorage.Contains('NB') then;
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_SequenceExists()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if NumberSequence.Exists('NB') then;
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_Rollback()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        asserterror Error('trapped');
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_EmptyCodeunitRun()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        Codeunit.Run(Codeunit::"NB TT Empty");
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_InAssertError()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        asserterror begin
            Commit();
            Error('trapped');
        end;
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_PageOpen()
    var
        Check: Codeunit "NB TT Check";
        RowList: TestPage "NB TT Row List";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        RowList.OpenView();
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
        RowList.Close();
    end;

    [Test]
    procedure Snapshot_PageNext()
    var
        Check: Codeunit "NB TT Check";
        RowList: TestPage "NB TT Row List";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        RowList.OpenView();
        if RowList.Next() then;
        RowList.Close();
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_XmlPort()
    var
        Check: Codeunit "NB TT Check";
        RowExport: XmlPort "NB TT Row Export";
        TempContent: Record "NB TT Content" temporary;
        OutStr: OutStream;
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        TempContent.Content.CreateOutStream(OutStr);
        RowExport.SetDestination(OutStr);
        RowExport.Export();
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_InsertThenGetCondition()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 101;
        Row.Insert();
        if Row.Get(1) then;
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_InsertThenFindSetNext()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 102;
        Row.Insert();
        if Row.FindSet() then
            repeat
            until Row.Next() = 0;
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_InsertThenCount()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 103;
        Row.Insert();
        if Row.Count() = 0 then;
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_InsertThenIsEmpty()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 104;
        Row.Insert();
        if Row.IsEmpty() then;
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure NoLocks_TwoInserts()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 105;
        Row.Insert();
        Row."Entry No." := 106;
        Row.Insert();
        Commit();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_FindFirstStatement()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row.SetRange("Entry No.", 101);
        CurrentTransactionType(TransactionType::Snapshot);
        Row.FindFirst();
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_FindSetNext()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if Row.FindSet() then
            repeat
            until Row.Next() = 0;
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_Count()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if Row.Count() = 0 then;
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_IsEmpty()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        if Row.IsEmpty() then;
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_Get()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Browse);
        if Row.Get(1) then;
        Commit();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_FindFirstStatement()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row.SetRange("Entry No.", 101);
        CurrentTransactionType(TransactionType::Browse);
        Row.FindFirst();
        Commit();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_FindSetNext()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Browse);
        if Row.FindSet() then
            repeat
            until Row.Next() = 0;
        Commit();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_Count()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Browse);
        if Row.Count() = 0 then;
        Commit();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_IsEmpty()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Browse);
        if Row.IsEmpty() then;
        Commit();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Report_Get()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Report);
        if Row.Get(1) then;
        Commit();
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure Report_FindFirstStatement()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row.SetRange("Entry No.", 101);
        CurrentTransactionType(TransactionType::Report);
        Row.FindFirst();
        Commit();
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure Report_FindSetNext()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Report);
        if Row.FindSet() then
            repeat
            until Row.Next() = 0;
        Commit();
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure Report_Count()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Report);
        if Row.Count() = 0 then;
        Commit();
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure Report_IsEmpty()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Report);
        if Row.IsEmpty() then;
        Commit();
        Check.TypeIs('Report');
        Check.SetBack();
    end;
}

codeunit 50111 "NB TT Next"
{
    Subtype = Test;

    [Test]
    procedure First()
    begin
        Commit();
    end;

    [Test]
    procedure Update_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;

    [Test]
    procedure Update_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Snapshot);
    end;

    [Test]
    procedure Snapshot_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure Browse_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Browse);
    end;

    [Test]
    procedure Browse_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure Report_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Report);
    end;

    [Test]
    procedure Report_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure BrowseRead_a_Sets()
    var
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Browse);
        if Row.FindFirst() then;
    end;

    [Test]
    procedure BrowseRead_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure SnapshotCommit_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        Commit();
    end;

    [Test]
    procedure SnapshotCommit_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateRead_a_Sets()
    var
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Update);
        if Row.FindFirst() then;
    end;

    [Test]
    procedure UpdateRead_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateInsert_a_Sets()
    var
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Update);
        Row."Entry No." := 2;
        Row.Insert();
    end;

    [Test]
    procedure UpdateInsert_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateLock_a_Sets()
    var
        Row: Record "NB TT Row";
    begin
        CurrentTransactionType(TransactionType::Update);
        Row.LockTable();
    end;

    [Test]
    procedure UpdateLock_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateAfterReport_a_Sets()
    var
        PlainReport: Report "NB TT Plain Report";
    begin
        CurrentTransactionType(TransactionType::Update);
        PlainReport.Run();
    end;

    [Test]
    procedure UpdateAfterReport_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure UpdateUnderAutoRollback_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;

    [Test]
    procedure UpdateUnderAutoRollback_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateNextIsAutoRollback_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure UpdateNextIsAutoRollback_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
    end;

    [Test]
    procedure UpdateNextIsAutoRollback_c_SetsBack()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.SetBack();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_a_Sets()
    begin
        CurrentTransactionType(TransactionType::Update);
    end;

    [Test]
    procedure None_b_NextStarts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('UpdateNoLocks');
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_c_NextOfNoneStarts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
    end;

    [Test]
    procedure None_d_SetsBrowse()
    begin
        CurrentTransactionType(TransactionType::Browse);
    end;

    // Not the Browse of the test before.
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_e_NextOfNoneStarts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
    end;

    // The Browse is gone too.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure None_f_AutoRollbackStarts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('UpdateNoLocks');
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_g_SetsBack()
    begin
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    procedure None_h_NextStarts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('UpdateNoLocks');
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure None_i_NextOfNoneStarts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('UpdateNoLocks');
    end;

    [Test]
    procedure UpdateRollback_a_Sets()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Update);
        asserterror Error('trapped');
    end;

    [Test]
    procedure UpdateRollback_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateEmptyCodeunitRun_a_Sets()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Update);
        Codeunit.Run(Codeunit::"NB TT Empty");
    end;

    [Test]
    procedure UpdateEmptyCodeunitRun_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateInCodeunitRun_a_Sets()
    var
        Check: Codeunit "NB TT Check";
    begin
        Codeunit.Run(Codeunit::"NB TT Setter");
    end;

    [Test]
    procedure UpdateInCodeunitRun_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateInTryFunction_a_Sets()
    var
        Check: Codeunit "NB TT Check";
        Setter: Codeunit "NB TT Setter";
    begin
        Setter.TrySet();
    end;

    [Test]
    procedure UpdateInTryFunction_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateTwoTests_a_Sets()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Update);
    end;

    [Test]
    procedure UpdateTwoTests_b_Empty()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs(Format(CurrentTransactionType()));
    end;

    [Test]
    procedure UpdateTwoTests_c_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateCommit_a_Sets()
    var
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Update);
        Commit();
    end;

    [Test]
    procedure UpdateCommit_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure BrowsePage_a_Sets()
    var
        Check: Codeunit "NB TT Check";
        RowList: TestPage "NB TT Row List";
    begin
        CurrentTransactionType(TransactionType::Browse);
        RowList.OpenView();
        RowList.Close();
    end;

    [Test]
    procedure BrowsePage_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure BrowseXmlPort_a_Sets()
    var
        Check: Codeunit "NB TT Check";
        RowExport: XmlPort "NB TT Row Export";
        TempContent: Record "NB TT Content" temporary;
        OutStr: OutStream;
    begin
        CurrentTransactionType(TransactionType::Browse);
        TempContent.Content.CreateOutStream(OutStr);
        RowExport.SetDestination(OutStr);
        RowExport.Export();
    end;

    [Test]
    procedure BrowseXmlPort_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;
}

codeunit 50112 "NB TT F ErrorStatement"
{
    Subtype = Test;

    [Test]
    procedure ErrorStatement()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Error('trapped');
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50113 "NB TT F InsertError"
{
    Subtype = Test;

    [Test]
    procedure InsertError()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        asserterror begin
            Row."Entry No." := 3;
            Row.Insert();
            Error('trapped');
        end;
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50125 "NB TT F InsertBeforeError"
{
    Subtype = Test;

    [Test]
    procedure InsertBeforeError()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 4;
        Row.Insert();
        asserterror Error('trapped');
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50114 "NB TT F FieldError"
{
    Subtype = Test;

    [Test]
    procedure FieldError()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        asserterror Row.TestField("Entry No.");
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50115 "NB TT F ErrorWithValue"
{
    Subtype = Test;

    [Test]
    procedure ErrorWithValue()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Error('trapped %1', 1);
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50116 "NB TT F AutoRollback"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AutoRollback()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Error('trapped');
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50117 "NB TT F ModelNone"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure ModelNone()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Error('trapped');
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50118 "NB TT F TwoErrors"
{
    Subtype = Test;

    // The last rollback is the one of the cells, the first is not.
    [Test]
    procedure TwoErrors()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        asserterror Row.TestField("Entry No.");
        asserterror Error('trapped');
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50119 "NB TT AutoRollback"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_NoCall()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_InsertInBlock()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        asserterror begin
            Row."Entry No." := 4;
            Row.Insert();
            Commit();
        end;
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_InsertInBlockThenProcedure()
    var
        Check: Codeunit "NB TT Check";
        Committer: Codeunit "NB TT Committer";
        Row: Record "NB TT Row";
    begin
        asserterror begin
            Row."Entry No." := 4;
            Row.Insert();
            Committer.CommitNow();
        end;
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_GuardedVariableRun()
    var
        Check: Codeunit "NB TT Check";
        Committer: Codeunit "NB TT Committer";
    begin
        if Committer.Run() then;
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_GuardedCodeunitRun()
    var
        Check: Codeunit "NB TT Check";
    begin
        if Codeunit.Run(Codeunit::"NB TT Committer") then;
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_Insert()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 4;
        Row.Insert();
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_FindFirst()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        if Row.FindFirst() then;
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_LockTable()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Row.LockTable();
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_Procedure()
    var
        Check: Codeunit "NB TT Check";
        Committer: Codeunit "NB TT Committer";
    begin
        asserterror Committer.CommitNow();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_CodeunitRun()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Codeunit.Run(Codeunit::"NB TT Committer");
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_FieldTrigger()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        asserterror Row.Validate("Commit Now", true);
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_Report()
    var
        CommitReport: Report "NB TT Commit Report";
        Check: Codeunit "NB TT Check";
    begin
        asserterror CommitReport.Run();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('CommitInMessage')]
    procedure Commit_MessageHandler()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Message('now');
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    [HandlerFunctions('CommitInConfirm')]
    procedure Commit_ConfirmHandler()
    var
        Answer: Boolean;
        Check: Codeunit "NB TT Check";
    begin
        asserterror Answer := Confirm('now');
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [HandlerFunctions('ErrorInMessage')]
    procedure OtherError_MessageHandler()
    var
        Check: Codeunit "NB TT Check";
    begin
        asserterror Message('now');
        Check.CodeIs('TestWrapped:Dialog');
    end;

    [MessageHandler]
    procedure CommitInMessage(Message: Text[1024])
    begin
        Commit();
    end;

    [MessageHandler]
    procedure ErrorInMessage(Message: Text[1024])
    begin
        Error('raised');
    end;

    [ConfirmHandler]
    procedure CommitInConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        Commit();
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_ReadThenInsert()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        if Row.FindFirst() then;
        Row."Entry No." := 30;
        Row.Insert();
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_Query()
    var
        Check: Codeunit "NB TT Check";
        RowQuery: Query "NB TT Rows";
    begin
        RowQuery.Open();
        if RowQuery.Read() then;
        RowQuery.Close();
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_PageInsert()
    var
        Check: Codeunit "NB TT Check";
        RowList: TestPage "NB TT Row List";
    begin
        RowList.OpenNew();
        RowList."Entry No.".SetValue(41);
        RowList.Close();
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Commit_XmlPort()
    var
        Check: Codeunit "NB TT Check";
        RowExport: XmlPort "NB TT Row Export";
        TempContent: Record "NB TT Content" temporary;
        OutStr: OutStream;
    begin
        TempContent.Content.CreateOutStream(OutStr);
        RowExport.SetDestination(OutStr);
        RowExport.Export();
        asserterror Commit();
        Check.CodeIs('TestExplicitCommitNotAllowed');
    end;
}

codeunit 50120 "NB TT Update Report"
{
    Subtype = Test;

    // The first write of the table in the session.
    [Test]
    procedure First()
    var
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 100;
        Row.Insert();
        Commit();
    end;

    [Test]
    procedure Update_NoCall()
    var
        UpdateReport: Report "NB TT Update Report";
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        UpdateReport.SetMarker(101);
        UpdateReport.Run();
        asserterror Error('trapped');
        if Row.Get(101) <> false then
            Error('marker');
        Check.SetBack();
    end;

    [Test]
    procedure Update_PageOpen()
    var
        UpdateReport: Report "NB TT Update Report";
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
        RowList: TestPage "NB TT Row List";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        RowList.OpenView();
        RowList.Close();
        UpdateReport.SetMarker(103);
        UpdateReport.Run();
        asserterror Error('trapped');
        if Row.Get(103) <> false then
            Error('marker');
        Check.SetBack();
    end;

    [Test]
    procedure Update_Insert()
    var
        UpdateReport: Report "NB TT Update Report";
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Row."Entry No." := 200;
        Row.Insert();
        UpdateReport.SetMarker(102);
        UpdateReport.Run();
        asserterror Error('trapped');
        if Row.Get(102) <> false then
            Error('marker');
        Check.SetBack();
    end;

    [Test]
    procedure Update_TriggerWrites()
    var
        UpdateReport: Report "NB TT Update Report";
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Row."Entry No." := 201;
        Row."Other No." := 202;
        Row.Insert(true);
        UpdateReport.SetMarker(103);
        UpdateReport.Run();
        asserterror Error('trapped');
        if Row.Get(103) <> false then
            Error('marker');
        Check.SetBack();
    end;

    [Test]
    procedure Update_RecordRefFindFirst()
    var
        UpdateReport: Report "NB TT Update Report";
        RowRef: RecordRef;
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        RowRef.Open(Database::"NB TT Row");
        if RowRef.FindFirst() then;
        UpdateReport.SetMarker(104);
        UpdateReport.Run();
        asserterror Error('trapped');
        if Row.Get(104) <> false then
            Error('marker');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_NoCall()
    var
        UpdateReport: Report "NB TT Update Report";
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        UpdateReport.SetMarker(105);
        UpdateReport.Run();
        asserterror Error('trapped');
        if Row.Get(105) <> true then
            Error('marker');
        Check.SetBack();
    end;

    [Test]
    procedure Snapshot_InAssertError()
    var
        UpdateReport: Report "NB TT Update Report";
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        UpdateReport.SetMarker(106);
        asserterror begin
            UpdateReport.Run();
            Error('trapped');
        end;
        if Row.Get(106) <> true then
            Error('marker');
        Check.SetBack();
    end;

    [Test]
    procedure Update_InAssertError()
    var
        UpdateReport: Report "NB TT Update Report";
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        UpdateReport.SetMarker(107);
        asserterror begin
            UpdateReport.Run();
            Error('trapped');
        end;
        if Row.Get(107) <> false then
            Error('marker');
        Check.SetBack();
    end;
}

codeunit 50122 "NB TT F ReadInsertError"
{
    Subtype = Test;

    [Test]
    procedure ReadInsertError()
    var
        Check: Codeunit "NB TT Check";
        Row: Record "NB TT Row";
    begin
        if Row.FindFirst() then;
        Row."Entry No." := 31;
        Row.Insert();
        asserterror Error('trapped');
        CurrentTransactionType(TransactionType::Update);
        Check.TypeIs('Update');
    end;
}

codeunit 50124 "NB TT First Report"
{
    Subtype = Test;

    [Test]
    procedure FirstReport_a_Commit()
    begin
        Commit();
    end;

    [Test]
    procedure Snapshot_ReportThenCommit()
    var
        PlainReport: Report "NB TT Plain Report";
        Check: Codeunit "NB TT Check";
    begin
        CurrentTransactionType(TransactionType::Snapshot);
        PlainReport.Run();
        Commit();
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;
}

// Last: its refused steps flag what runs after them in the codeunit.
codeunit 50123 "NB TT Plain Report"
{
    Subtype = Test;

    [Test]
    procedure FirstReport()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        PlainReport.Run();
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure LaterReport_AfterARead()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if Row.FindFirst() then;
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure LaterReport_AtUpdateNoLocks()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure LaterReport_TypeNotRead()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        PlainReport.Run();
        Check.SetBack();
    end;

    [Test]
    procedure LaterReport()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;
}

// What the earlier run did and where it ran does not matter: the later one sets UpdateNoLocks.
codeunit 50126 "NB TT Earlier Report"
{
    Subtype = Test;

    [Test]
    procedure TestStart_a_Earlier()
    var
        Row: Record "NB TT Row";
        EarlierReport: Report "NB TT Start Report";
    begin
        EarlierReport.Run();
    end;

    [Test]
    procedure TestStart_b_Later()
    var
        Check: Codeunit "NB TT Check";
        LaterReport: Report "NB TT Start Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        LaterReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure AfterRead_a_Earlier()
    var
        Row: Record "NB TT Row";
        EarlierReport: Report "NB TT After Read Report";
    begin
        Commit();
        if Row.FindFirst() then;
        EarlierReport.Run();
    end;

    [Test]
    procedure AfterRead_b_Later()
    var
        Check: Codeunit "NB TT Check";
        LaterReport: Report "NB TT After Read Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        LaterReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure Reads_a_Earlier()
    var
        Row: Record "NB TT Row";
        EarlierReport: Report "NB TT Reading Report";
    begin
        Commit();
        EarlierReport.Run();
    end;

    [Test]
    procedure Reads_b_Later()
    var
        Check: Codeunit "NB TT Check";
        LaterReport: Report "NB TT Reading Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        LaterReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure StorageWrite_a_Earlier()
    var
        EarlierReport: Report "NB TT Storage Write Report";
    begin
        Commit();
        EarlierReport.Run();
    end;

    [Test]
    procedure StorageWrite_b_Later()
    var
        Check: Codeunit "NB TT Check";
        LaterReport: Report "NB TT Storage Write Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        LaterReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure StorageRead_a_Earlier()
    var
        EarlierReport: Report "NB TT Storage Read Report";
    begin
        Commit();
        EarlierReport.Run();
    end;

    [Test]
    procedure StorageRead_b_Later()
    var
        Check: Codeunit "NB TT Check";
        LaterReport: Report "NB TT Storage Read Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        LaterReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure Sequence_a_Earlier()
    var
        EarlierReport: Report "NB TT Sequence Report";
    begin
        Commit();
        EarlierReport.Run();
    end;

    [Test]
    procedure Sequence_b_Later()
    var
        Check: Codeunit "NB TT Check";
        LaterReport: Report "NB TT Sequence Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        LaterReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;
}

// What starts the later report, and what ran before it in its transaction.
codeunit 50128 "NB TT Report Start"
{
    Subtype = Test;

    [Test]
    procedure First()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure AtSnapshot()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure AtBrowse()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure AtReport()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Report);
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure ByExecute()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Report.Execute(Report::"NB TT Plain Report", '');
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure ByAssertError()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        asserterror
        begin
            PlainReport.Run();
            Error('trapped');
        end;
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure ByCodeunitRun()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Codeunit.Run(Codeunit::"NB TT Runs Report");
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure ByGuardedCodeunitRun()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if Codeunit.Run(Codeunit::"NB TT Runs Report") then;
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure UnderAutoRollback()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        CurrentTransactionType(TransactionType::Update);
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure UnderNone()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        CurrentTransactionType(TransactionType::Update);
        PlainReport.Run();
        Check.TypeIs('Update');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    procedure AfterInsert()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Row."Entry No." := 95;
        Row.Insert();
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure AfterLockTable()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Row.LockTable();
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure AfterStorage()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if IsolatedStorage.Contains('NBTT') then;
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure AfterSequence()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if NumberSequence.Exists('NBTT') then;
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure AfterCompanyName()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if CompanyName() = '' then;
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure AfterSessionId()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if SessionId() = 0 then;
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure AfterRollback()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        asserterror Error('trapped');
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure AfterReadAtBrowse()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        if Row.FindFirst() then;
        PlainReport.Run();
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure ByIsolatedSubscriber()
    var
        Check: Codeunit "NB TT Check";
        Isolated: Codeunit "NB TT Isolated";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Isolated.OnRunReport();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    // No cell measures this: the assertion records main's answer.
    [Test]
    procedure AfterIsolatedEvent()
    var
        Check: Codeunit "NB TT Check";
        Isolated: Codeunit "NB TT Isolated";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Isolated.OnNothing();
        PlainReport.Run();
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure AfterSequenceInsert()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        NumberSequence.Insert('NBTTInsert');
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;

    [Test]
    procedure AfterStorageThenRollback()
    var
        Check: Codeunit "NB TT Check";
        PlainReport: Report "NB TT Plain Report";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        if IsolatedStorage.Contains('NBTT') then;
        asserterror Error('trapped');
        PlainReport.Run();
        Check.TypeIs('UpdateNoLocks');
        Check.SetBack();
    end;
}

// What the test before did: the statements of corpus:"TxU Type Next Test" and the ones around them.
codeunit 50127 "NB TT Next Cells"
{
    Subtype = Test;

    [Test]
    procedure CellUpdate_a_Leaves()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
    end;

    [Test]
    procedure CellUpdate_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure CellSnapshot_a_Leaves()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
    end;

    [Test]
    procedure CellSnapshot_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure CellBrowse_a_Leaves()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
    end;

    [Test]
    procedure CellBrowse_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure CellReport_a_Leaves()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Report);
    end;

    [Test]
    procedure CellReport_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure CellBrowseRead_a_Leaves()
    var
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        if Row.FindFirst() then;
    end;

    [Test]
    procedure CellBrowseRead_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure CellSnapshotReadCommit_a_Leaves()
    var
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        if Row.FindFirst() then;
        Commit();
    end;

    [Test]
    procedure CellSnapshotReadCommit_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure SnapshotCommitNoRead_a_Leaves()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Commit();
    end;

    [Test]
    procedure SnapshotCommitNoRead_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure BrowseReadCommit_a_Leaves()
    var
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        if Row.FindFirst() then;
        Commit();
    end;

    [Test]
    procedure BrowseReadCommit_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure ReportReadCommit_a_Leaves()
    var
        Row: Record "NB TT Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Report);
        if Row.FindFirst() then;
        Commit();
    end;

    [Test]
    procedure ReportReadCommit_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Report');
        Check.SetBack();
    end;

    [Test]
    procedure UpdateCommit_a_Leaves()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Commit();
    end;

    [Test]
    procedure UpdateCommit_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;

    [Test]
    procedure InsertCommitSet_a_Leaves()
    var
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 91;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Browse);
    end;

    [Test]
    procedure InsertCommitSet_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure TwoSets_a_Leaves()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        CurrentTransactionType(TransactionType::Browse);
    end;

    [Test]
    procedure TwoSets_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure SetAfterRead_a_Leaves()
    var
        Row: Record "NB TT Row";
    begin
        Commit();
        if Row.FindFirst() then;
        Commit();
        CurrentTransactionType(TransactionType::Browse);
    end;

    [Test]
    procedure SetAfterRead_b_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Browse');
        Check.SetBack();
    end;

    [Test]
    procedure CarriedCommit_a_Sets()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
    end;

    [Test]
    procedure CarriedCommit_b_Commits()
    begin
        Commit();
    end;

    [Test]
    procedure CarriedCommit_c_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Snapshot');
        Check.SetBack();
    end;

    [Test]
    procedure CarriedUpdateInsertCommit_a_Sets()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
    end;

    [Test]
    procedure CarriedUpdateInsertCommit_b_Commits()
    var
        Row: Record "NB TT Row";
    begin
        Row."Entry No." := 92;
        Row.Insert();
        Commit();
    end;

    [Test]
    procedure CarriedUpdateInsertCommit_c_Starts()
    var
        Check: Codeunit "NB TT Check";
    begin
        Check.TypeIs('Update');
        Check.SetBack();
    end;
}
