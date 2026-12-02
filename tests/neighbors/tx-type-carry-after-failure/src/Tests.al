table 97640 "TxC Row"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// The type a test method that failed after a set (after a Commit) leaves to the next test method. The corpus pins the
// carry only after a test that passed (TxTypeNextTestMethod.al:22-145); after a failure it is the queued probe of
// transaction-type-carries-to-next-test (main marks it as well).
codeunit 97641 "TxC Carry Tests"
{
    Subtype = Test;
    TestIsolation = Disabled;

    [Test]
    procedure A1_PassedSetsBrowse()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
    end;

    [Test]
    procedure A2_ReadsBrowseAfterPassedTest()
    begin
        if Format(CurrentTransactionType()) <> 'Browse' then
            Error('Type %1', CurrentTransactionType());
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    procedure B3_BrowseSetThenFails()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        Error('The test fails after the set.');
    end;

    [Test]
    procedure B4_ReadsBrowseAfterFailedTest()
    begin
        if Format(CurrentTransactionType()) <> 'Browse' then
            Error('Type %1', CurrentTransactionType());
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    procedure B5_SnapshotSetThenFails()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Error('The test fails after the set.');
    end;

    [Test]
    procedure B6_ReadsSnapshotAfterFailedTest()
    begin
        if Format(CurrentTransactionType()) <> 'Snapshot' then
            Error('Type %1', CurrentTransactionType());
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    procedure B7_ReportSetThenFails()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Error('The test fails after the set.');
    end;

    [Test]
    procedure B8_ReadsReportAfterFailedTest()
    begin
        if Format(CurrentTransactionType()) <> 'Report' then
            Error('Type %1', CurrentTransactionType());
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    procedure B9_UpdateSetThenFails()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Error('The test fails after the set.');
    end;

    [Test]
    procedure B10_ReadsUpdateAfterFailedTest()
    begin
        if Format(CurrentTransactionType()) <> 'Update' then
            Error('Type %1', CurrentTransactionType());
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [Test]
    procedure C11_UpdateSetThenFails()
    begin
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Error('The test fails after the set.');
    end;

    [Test]
    procedure C12_WritesAtUpdateAfterFailedTest()
    var
        Row: Record "TxC Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row."No." := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Commit();
    end;
}
