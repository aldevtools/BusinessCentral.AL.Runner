// A stale write in the test after a None test raises through the page runner, whatever the None test did (standalone runs on
// a local BC; corpus PR 3233, StaleNoneBodyPermissionTests.al). Every N_ method is a None test, the method after it the cell.
codeunit 50138 "SWN Body Writer"
{
    trigger OnRun()
    var
        Row: Record "SWN Seeded";
    begin
        Row.PK := 'RUN';
        Row.Insert();
    end;
}

codeunit 50139 "SWN Body Steps"
{
    procedure Seed()
    var
        Row: Record "SWN Seeded";
    begin
        if Row.Get('A') then
            exit;
        Row.PK := 'A';
        Row.Insert();
        Commit();
    end;

    procedure StaleDelete()
    var
        B: Record "SWN Seeded";
    begin
        B.Get('A');
        OtherWrite();
        asserterror B.Delete();
        ExpectRecordChanged();
    end;

    procedure StaleRename()
    var
        B: Record "SWN Seeded";
    begin
        B.Get('A');
        OtherWrite();
        asserterror B.Rename('A2');
        ExpectRecordChanged();
    end;

    local procedure OtherWrite()
    var
        A: Record "SWN Seeded";
    begin
        A.Get('A');
        A.N += 1;
        A.Modify();
    end;

    local procedure ExpectRecordChanged()
    begin
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;
}

codeunit 50140 "SWN Body Disabled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Boundary: Codeunit "SWN Boundary";
        Steps: Codeunit "SWN Body Steps";

    [Test]
    procedure M00_Seed()
    begin
        Steps.Seed();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N01_Read()
    var
        Row: Record "SWN Seeded";
    begin
        Row.Get('A');
    end;

    [Test]
    procedure S01_AfterRead_Changed()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N02_Read()
    var
        Row: Record "SWN Seeded";
    begin
        Row.Get('A');
    end;

    [Test]
    procedure S02_AfterRead_DeleteChanged()
    begin
        Steps.StaleDelete();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N04_CodeunitRunThatWrites()
    begin
        Codeunit.Run(Codeunit::"SWN Body Writer");
    end;

    [Test]
    procedure S04_AfterRun_Changed()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N05_CommitOnly()
    begin
        Commit();
    end;

    [Test]
    procedure S05_AfterCommit_Changed()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N06_RefusedModify()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    procedure S06_AfterRefusedModify_Raised()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N07_RefusedInsert()
    var
        Row: Record "SWN Seeded";
    begin
        Row.PK := 'I';
        asserterror Row.Insert();
    end;

    [Test]
    procedure S07_AfterRefusedInsert_Raised()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N08_RefusedModifyAll()
    var
        Row: Record "SWN Seeded";
    begin
        Row.SetRange(PK, 'A');
        asserterror Row.ModifyAll(N, 5);
    end;

    [Test]
    procedure S08_AfterRefusedModifyAll_Raised()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N09_RefusedDeleteAll()
    var
        Row: Record "SWN Seeded";
    begin
        Row.SetRange(PK, 'NONE');
        asserterror Row.DeleteAll();
    end;

    [Test]
    procedure S09_AfterRefusedDeleteAll_Raised()
    begin
        Boundary.StaleChanged();
    end;

    // BC raises DB:BWTMissing in this body; the runner does not (al-runner issue 12897).
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N10_LockTableGet()
    var
        Row: Record "SWN Seeded";
    begin
        Row.LockTable();
        Row.Get('A');
    end;

    [Test]
    procedure S10_AfterLockTable_Raised()
    begin
        Boundary.StaleChanged();
    end;

    // Not measured: the answer is main's.
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N11_FindSetForUpdate()
    var
        Row: Record "SWN Seeded";
    begin
        Row.FindSet(true);
    end;

    [Test]
    procedure S11_AfterFindSetForUpdate_Raised()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N12_CommitThenRefusedInsert()
    var
        Row: Record "SWN Seeded";
    begin
        Commit();
        Row.PK := 'J';
        asserterror Row.Insert();
    end;

    [Test]
    procedure S12_AfterCommitThenRefused_Raised()
    begin
        Boundary.StaleChanged();
    end;

    // The note of a None test ends with the test after it, and a later None test starts its own.
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N13_RefusedModify()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    procedure P13_TestBetween()
    begin
    end;

    [Test]
    procedure S13_AfterTestBetween_Changed()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N14_RefusedModify()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N14_ThenEmptyNone()
    begin
    end;

    [Test]
    procedure S14_AfterEmptyNone_Changed()
    begin
        Boundary.StaleChanged();
    end;

    // The Rename cells stand last: main does not run them.
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N15_Read()
    var
        Row: Record "SWN Seeded";
    begin
        Row.Get('A');
    end;

    [Test]
    procedure S15_AfterRead_RenameChanged()
    begin
        Steps.StaleRename();
    end;
}

codeunit 50143 "SWN Body Rename Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Boundary: Codeunit "SWN Boundary";
        Steps: Codeunit "SWN Body Steps";

    [Test]
    procedure M00_Seed()
    begin
        Steps.Seed();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N16_RefusedModify()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    procedure S16_AfterRefusedModify_RenameRaised()
    begin
        Steps.StaleRename();
    end;
}

codeunit 50141 "SWN Body NonR Tests"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    var
        Boundary: Codeunit "SWN Boundary";
        Steps: Codeunit "SWN Body Steps";

    [Test]
    procedure M00_Seed()
    begin
        Steps.Seed();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N01_Read()
    var
        Row: Record "SWN Seeded";
    begin
        Row.Get('A');
    end;

    [Test]
    procedure S01_NonRAfterRead_Changed()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N02_RefusedModify()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    procedure S02_NonRAfterRefused_Changed()
    begin
        Boundary.StaleChanged();
    end;

    // Not measured: a method with its own TestPermissions keeps main's answer after a refused write.
    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N03_RefusedModify()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure S03_OwnPermissions_Raised()
    begin
        Boundary.StaleChanged();
    end;
}

codeunit 50142 "SWN Body Inherit Tests"
{
    Subtype = Test;
    TestPermissions = InheritFromTestCodeunit;

    var
        Boundary: Codeunit "SWN Boundary";
        Steps: Codeunit "SWN Body Steps";

    [Test]
    procedure M00_Seed()
    begin
        Steps.Seed();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N01_Read()
    var
        Row: Record "SWN Seeded";
    begin
        Row.Get('A');
    end;

    [Test]
    procedure S01_InheritAfterRead_Changed()
    begin
        Boundary.StaleChanged();
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure N02_RefusedModify()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    procedure S02_InheritAfterRefused_Changed()
    begin
        Boundary.StaleChanged();
    end;
}
