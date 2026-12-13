codeunit 56756 "XCM Tests"
{
    Subtype = Test;

    var
        H: Codeunit "XCM Help";
        Log: Codeunit "XCM Log";

    local procedure Check(var R: Record "XCM Row")
    begin
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
    end;

    // C:260 Insert, Commit.
    [Test]
    procedure Served_InsertThenCommit()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        Check(R);
        H.Served();
    end;

    // C:325 Insert, Commit, Get of the same row.
    [Test]
    procedure Served_InsertCommitThenGet()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        R.Get('A');
        Check(R);
        H.Served();
    end;

    // C:393 Insert, Commit, another variable modifies the row; the variable is stale.
    [Test]
    procedure Served_InsertCommitThenOtherVariableModifies()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        C.Get('A');
        C.Name := 'n8';
        C.Modify();
        Check(R);
        H.Served();
    end;

    // C:473 another variable inserted a row and committed, the variable reads it with Get.
    [Test]
    procedure Served_CommittedRowOfOtherThenGet()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'A');
        Commit();
        R.Get('A');
        Check(R);
        H.Served();
    end;

    // C:544 Insert, Modify.
    [Test]
    procedure Served_InsertThenModify()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Name := 'm1';
        R.Modify();
        Check(R);
        H.Served();
    end;

    // C:612 Insert, Modify(true).
    [Test]
    procedure Served_InsertThenModifyTrue()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Name := 'm1';
        R.Modify(true);
        Check(R);
        H.Served();
    end;

    // C:680 Insert, Modify, Commit.
    [Test]
    procedure Served_InsertModifyThenCommit()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Name := 'm1';
        R.Modify();
        Commit();
        Check(R);
        H.Served();
    end;

    // C:751 Insert, Commit, Modify.
    [Test]
    procedure Served_InsertCommitThenModify()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        R.Name := 'm1';
        R.Modify();
        Check(R);
        H.Served();
    end;

    // C:822 another variable inserted a row (not committed), the variable reads it with Get and modifies it.
    [Test]
    procedure Served_GetOfRowOfOtherThenModify()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'A');
        R.Get('A');
        R.Name := 'm1';
        R.Modify();
        Check(R);
        H.Served();
    end;

    // C:896 a temporary record: Insert, Modify.
    [Test]
    procedure Served_TemporaryInsertThenModify()
    var
        T: Record "XCM Row" temporary;
    begin
        H.Put(T, 'A');
        T.Name := 'm1';
        T.Modify();
        Check(T);
        H.Served();
    end;

    // C:961 a temporary record: Insert, Commit.
    [Test]
    procedure Served_TemporaryInsertThenCommit()
    var
        T: Record "XCM Row" temporary;
    begin
        H.Clean();
        H.Put(T, 'A');
        Commit();
        Check(T);
        H.Served();
    end;

    // Two Commit statements after the Insert: one measured.
    [Test]
    procedure Refused_TwoCommits()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        Commit();
        Check(R);
        H.Refused();
    end;

    // Two Modifies of the variable: one measured.
    [Test]
    procedure Refused_TwoOwnModifies()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Name := 'm1';
        R.Modify();
        R.Name := 'm2';
        R.Modify();
        Check(R);
        H.Refused();
    end;

    // Insert, Modify, Commit, Modify: no cell.
    [Test]
    procedure Refused_ModifyCommitThenModify()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Name := 'm1';
        R.Modify();
        Commit();
        R.Name := 'm2';
        R.Modify();
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, Get, Modify: the Modify is measured after the Commit without a Get only.
    [Test]
    procedure Refused_CommitGetThenModify()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        R.Get('A');
        R.Name := 'm1';
        R.Modify();
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, another variable modifies, Commit again.
    [Test]
    procedure Refused_CommitOtherModifiesThenCommit()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        C.Get('A');
        C.Name := 'n8';
        C.Modify();
        Commit();
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, another variable modifies another row: no cell.
    [Test]
    procedure Refused_CommitOtherModifiesAnotherRow()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'C');
        Commit();
        H.Put(R, 'A');
        Commit();
        C.Name := 'n8';
        C.Modify();
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, another variable modifies the row twice: one write measured.
    [Test]
    procedure Refused_CommitOtherModifiesTwice()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        C.Get('A');
        C.Name := 'n8';
        C.Modify();
        C.Name := 'n7';
        C.Modify();
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, another variable inserts a row of the table: no cell.
    [Test]
    procedure Refused_CommitOtherInsertsRow()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        H.Put(C, 'C');
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, another variable deletes the row: no cell.
    [Test]
    procedure Refused_CommitOtherDeletesRow()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        C.Get('A');
        C.Delete();
        Check(R);
        H.Refused();
    end;

    // Insert, Modify, another variable modifies the row: no cell.
    [Test]
    procedure Refused_OwnModifyThenOtherModify()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Name := 'm1';
        R.Modify();
        C.Get('A');
        C.Name := 'n8';
        C.Modify();
        Check(R);
        H.Refused();
    end;

    // A rollback (asserterror) ended the transaction, not a Commit statement.
    [Test]
    procedure Refused_InsertThenRollback()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        Commit();
        H.Put(R, 'A');
        asserterror Error('x');
        Check(R);
        H.Refused();
    end;

    // Insert, then a Modify of the row through a RecordRef.
    [Test]
    procedure Refused_ModifyThroughRecordRef()
    var
        R: Record "XCM Row";
        Ref: RecordRef;
    begin
        H.Clean();
        H.Put(R, 'A');
        Ref.GetTable(R);
        Ref.Field(2).Value := 'm1';
        Ref.Modify();
        Check(R);
        H.Refused();
    end;

    // The OnModify trigger of the Modify(true) inserts a row of another table: a second write.
    [Test]
    procedure Refused_ModifyTriggerWritesOtherTable()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Name := 'm1';
        Log.Reset('modify-writes-other');
        R.Modify(true);
        Check(R);
        H.Refused();
    end;

    // The OnModify trigger of the Modify(true) of a temporary record inserts a row through a copy that shares its table: a second write.
    [Test]
    procedure Refused_TemporaryModifyTriggerWritesThroughSharedCopy()
    var
        T: Record "XCM Row" temporary;
    begin
        H.Put(T, 'A');
        T.Name := 'm1';
        Log.Reset('modify-writes-twin');
        T.Modify(true);
        Check(T);
        H.Refused();
    end;

    // Another variable inserted a row and committed: the variable reads it with Get and modifies it (the Modify is measured after a Get of an uncommitted row only).
    [Test]
    procedure Refused_CommittedRowThenGetThenModify()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'A');
        Commit();
        R.Get('A');
        R.Name := 'm1';
        R.Modify();
        Check(R);
        H.Refused();
    end;

    // A row committed, another variable modifies it, the variable reads it: the Get is measured with nothing written since the Commit.
    [Test]
    procedure Refused_GetAfterOtherModifiedCommittedRow()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'A');
        Commit();
        C.Name := 'n8';
        C.Modify();
        R.Get('A');
        Check(R);
        H.Refused();
    end;

    // A row committed, a second Commit, then the Get: the last Commit ended a transaction that wrote nothing.
    [Test]
    procedure Refused_GetAfterTwoCommits()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'A');
        Commit();
        Commit();
        R.Get('A');
        Check(R);
        H.Refused();
    end;

    // A temporary record: Insert, Commit, Modify: no cell.
    [Test]
    procedure Refused_TemporaryInsertCommitThenModify()
    var
        T: Record "XCM Row" temporary;
    begin
        H.Clean();
        H.Put(T, 'A');
        Commit();
        T.Name := 'm1';
        T.Modify();
        Check(T);
        H.Refused();
    end;

    // A temporary record: Insert, Modify, Commit: no cell.
    [Test]
    procedure Refused_TemporaryInsertModifyThenCommit()
    var
        T: Record "XCM Row" temporary;
    begin
        H.Clean();
        H.Put(T, 'A');
        T.Name := 'm1';
        T.Modify();
        Commit();
        Check(T);
        H.Refused();
    end;

    // A temporary record: two Modifies.
    [Test]
    procedure Refused_TemporaryTwoModifies()
    var
        T: Record "XCM Row" temporary;
    begin
        H.Put(T, 'A');
        T.Name := 'm1';
        T.Modify();
        T.Name := 'm2';
        T.Modify();
        Check(T);
        H.Refused();
    end;

    // The table held a row of another variable at the Insert (a state of corpus PR 2170), then a Commit: no cell.
    [Test]
    procedure Refused_RowOfOtherVariableThenInsertCommit()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'C');
        H.Put(R, 'A');
        Commit();
        Check(R);
        H.Refused();
    end;

    // The same, then a Modify: no cell.
    [Test]
    procedure Refused_RowOfOtherVariableThenInsertModify()
    var
        R: Record "XCM Row";
        C: Record "XCM Row";
    begin
        H.Clean();
        H.Put(C, 'C');
        H.Put(R, 'A');
        R.Name := 'm1';
        R.Modify();
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, the key of the variable set to another row: the history is the first row's.
    [Test]
    procedure Refused_CommitThenKeyRefilled()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        R."Code" := 'B';
        Check(R);
        H.Refused();
    end;

    // Insert, Commit, the Validate on a copy of the variable: a copy carries no history.
    [Test]
    procedure Refused_CommitThenCopyOfVariable()
    var
        R: Record "XCM Row";
        Copy: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        Copy := R;
        Check(Copy);
        H.Refused();
    end;

    // Insert, Commit, Validate(Field) after an assignment: the cells validate with a value.
    [Test]
    procedure Refused_CommitThenOneArgumentValidate()
    var
        R: Record "XCM Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        R.Name := 'mid';
        R."Ext Plain" := 'e1';
        Log.Reset('');
        R.Validate("Ext Plain");
        H.Refused();
    end;

}
