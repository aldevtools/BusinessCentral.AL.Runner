// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/database/database-currenttransactiontype-method
// Scope: in-scope
// local object: the session's transaction type once a database call has started the transaction, and a write at a type that
//   does not write
// Fixtures used: shared Assert (60021), ALT Parent (60004), ALT Child (60005); own table 97210 and test codeunit 97211
// Probe (al-runner issues 8707, 8708 and 8709; review of al-runner pull request 8607): what CurrentTransactionType(X) does once the transaction has started, by the
//   type it has and the call that started it, and what a write does at a type that does not write. Each cell commits, sets
//   the type before any database call (that takes effect), runs the call, then sets the type again or writes.
//   * After a write at UpdateNoLocks a set to Update or Snapshot raises DB:CannotChangeTransactionType, and a set to
//     UpdateNoLocks, Browse or Report has no effect (TxS01 to TxS05). After a write at Update no set has an effect (TxS06 to
//     TxS10). A set to the type the transaction has has no effect after a read as well (TxS11 to TxS15).
//   * Snapshot, Browse and Report do not write: Insert, Modify, Delete, DeleteAll (also of no row) and ModifyAll raise
//     DB:TransActionIsReadOnly, the type stays, and the row is unchanged (TxS16 to TxS30, TxS34). The error is trapped and
//     rolled back, and a set after it takes effect (TxS31 to TxS33). A temporary record writes (TxS35).
//   * The kind of the call does not matter (al-runner issue 9621, review of al-runner pull request 11440). After one write of any other
//     kind (Modify, Delete, DeleteAll, ModifyAll, both also of no row, Rename, Truncate, an Insert after a Get or as a condition, a write
//     through a RecordRef or in another company, IsolatedStorage.Set and Delete), a LockTable or a FindSet(true) a set has the effect
//     it has after an Insert (TxS36 to TxS69, TxS102 to TxS105). After one read of any other kind (Get, GetBySystemId, Find, FindLast,
//     FindSet, Next, Count, CountApprox, IsEmpty, CalcFields, CalcSums, a RecordRef, another company, IsolatedStorage.Get) a set to the
//     same type raises nothing and leaves the type (TxS70 to TxS86). These cells do not show whether the read started the transaction.
//   * Rename, Truncate, a DeleteAll and a ModifyAll of no row, an Insert as a condition, a write through a RecordRef or in another
//     company, IsolatedStorage.Set and Delete, LockTable and FindSet(true) raise DB:TransActionIsReadOnly at Snapshot, Browse and Report
//     too, and leave the rows and the isolated storage as they were (TxS87 to TxS101, TxS106 to TxS108).
//   Skipped: a set to another type after a read. Whether the read has started the transaction depends on whether the server
//   answered it from its data cache: on one container the same read and set raised in one run and took effect in the next.
//   Measured on a local BC 29.1 OnPrem w1 container (35/35 green, twice); BC 27.5, 28.5 and 29.0 are left to CI.
//   TxS36 to TxS108 measured on a local BC 28.5 sandbox w1 container; BC 27.5 and 29.0 are left to CI.
// BC versions: 27, 28, 29
table 97210 "TxS Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Touched; Boolean) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 97211 "TxS Set After Call"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        CannotChangeTxt: Label 'The transaction type cannot be changed after a transaction has started.\\A transaction starts when the first database operation, such as FIND, NEXT, INSERT, DELETE, MODIFY, SUM, or COUNT, is run.\\The error occurred because the transaction type was changed from %1 to %2.', Locked = true;
        ReadOnlyTxt: Label 'Write operations in the database (INSERT, DELETE, and MODIFY) are not allowed for the selected transaction type.', Locked = true;
        KindRow: Record "TxS Row";
        OtherCompanyRow: Record "TxS Row";
        KindRef: RecordRef;

    [Test]
    procedure TxS01_NoLocksWrite_SetUpdateNoLocks_NoEffect()
    begin
        SetAfterCall(TransactionType::UpdateNoLocks, true, TransactionType::UpdateNoLocks, 1, false, 'UpdateNoLocks');
    end;

    [Test]
    procedure TxS02_NoLocksWrite_SetUpdate_Raises()
    begin
        SetAfterCall(TransactionType::UpdateNoLocks, true, TransactionType::Update, 2, true, 'UpdateNoLocks');
    end;

    [Test]
    procedure TxS03_NoLocksWrite_SetSnapshot_Raises()
    begin
        SetAfterCall(TransactionType::UpdateNoLocks, true, TransactionType::Snapshot, 3, true, 'UpdateNoLocks');
    end;

    [Test]
    procedure TxS04_NoLocksWrite_SetBrowse_NoEffect()
    begin
        SetAfterCall(TransactionType::UpdateNoLocks, true, TransactionType::Browse, 4, false, 'UpdateNoLocks');
    end;

    [Test]
    procedure TxS05_NoLocksWrite_SetReport_NoEffect()
    begin
        SetAfterCall(TransactionType::UpdateNoLocks, true, TransactionType::Report, 5, false, 'UpdateNoLocks');
    end;

    [Test]
    procedure TxS06_UpdateWrite_SetUpdateNoLocks_NoEffect()
    begin
        SetAfterCall(TransactionType::Update, true, TransactionType::UpdateNoLocks, 6, false, 'Update');
    end;

    [Test]
    procedure TxS07_UpdateWrite_SetUpdate_NoEffect()
    begin
        SetAfterCall(TransactionType::Update, true, TransactionType::Update, 7, false, 'Update');
    end;

    [Test]
    procedure TxS08_UpdateWrite_SetSnapshot_NoEffect()
    begin
        SetAfterCall(TransactionType::Update, true, TransactionType::Snapshot, 8, false, 'Update');
    end;

    [Test]
    procedure TxS09_UpdateWrite_SetBrowse_NoEffect()
    begin
        SetAfterCall(TransactionType::Update, true, TransactionType::Browse, 9, false, 'Update');
    end;

    [Test]
    procedure TxS10_UpdateWrite_SetReport_NoEffect()
    begin
        SetAfterCall(TransactionType::Update, true, TransactionType::Report, 10, false, 'Update');
    end;

    [Test]
    procedure TxS11_UpdateNoLocksRead_SetUpdateNoLocks_NoEffect()
    begin
        SetAfterCall(TransactionType::UpdateNoLocks, false, TransactionType::UpdateNoLocks, 11, false, 'UpdateNoLocks');
    end;

    [Test]
    procedure TxS12_UpdateRead_SetUpdate_NoEffect()
    begin
        SetAfterCall(TransactionType::Update, false, TransactionType::Update, 12, false, 'Update');
    end;

    [Test]
    procedure TxS13_SnapshotRead_SetSnapshot_NoEffect()
    begin
        SetAfterCall(TransactionType::Snapshot, false, TransactionType::Snapshot, 13, false, 'Snapshot');
    end;

    [Test]
    procedure TxS14_BrowseRead_SetBrowse_NoEffect()
    begin
        SetAfterCall(TransactionType::Browse, false, TransactionType::Browse, 14, false, 'Browse');
    end;

    [Test]
    procedure TxS15_ReportRead_SetReport_NoEffect()
    begin
        SetAfterCall(TransactionType::Report, false, TransactionType::Report, 15, false, 'Report');
    end;

    [Test]
    procedure TxS16_Snapshot_Insert_Raises()
    begin
        WriteAtType(TransactionType::Snapshot, 'Insert', 16);
    end;

    [Test]
    procedure TxS17_Snapshot_Modify_Raises()
    begin
        WriteAtType(TransactionType::Snapshot, 'Modify', 17);
    end;

    [Test]
    procedure TxS18_Snapshot_Delete_Raises()
    begin
        WriteAtType(TransactionType::Snapshot, 'Delete', 18);
    end;

    [Test]
    procedure TxS19_Snapshot_DeleteAll_Raises()
    begin
        WriteAtType(TransactionType::Snapshot, 'DeleteAll', 19);
    end;

    [Test]
    procedure TxS20_Snapshot_ModifyAll_Raises()
    begin
        WriteAtType(TransactionType::Snapshot, 'ModifyAll', 20);
    end;

    [Test]
    procedure TxS21_Browse_Insert_Raises()
    begin
        WriteAtType(TransactionType::Browse, 'Insert', 21);
    end;

    [Test]
    procedure TxS22_Browse_Modify_Raises()
    begin
        WriteAtType(TransactionType::Browse, 'Modify', 22);
    end;

    [Test]
    procedure TxS23_Browse_Delete_Raises()
    begin
        WriteAtType(TransactionType::Browse, 'Delete', 23);
    end;

    [Test]
    procedure TxS24_Browse_DeleteAll_Raises()
    begin
        WriteAtType(TransactionType::Browse, 'DeleteAll', 24);
    end;

    [Test]
    procedure TxS25_Browse_ModifyAll_Raises()
    begin
        WriteAtType(TransactionType::Browse, 'ModifyAll', 25);
    end;

    [Test]
    procedure TxS26_Report_Insert_Raises()
    begin
        WriteAtType(TransactionType::Report, 'Insert', 26);
    end;

    [Test]
    procedure TxS27_Report_Modify_Raises()
    begin
        WriteAtType(TransactionType::Report, 'Modify', 27);
    end;

    [Test]
    procedure TxS28_Report_Delete_Raises()
    begin
        WriteAtType(TransactionType::Report, 'Delete', 28);
    end;

    [Test]
    procedure TxS29_Report_DeleteAll_Raises()
    begin
        WriteAtType(TransactionType::Report, 'DeleteAll', 29);
    end;

    [Test]
    procedure TxS30_Report_ModifyAll_Raises()
    begin
        WriteAtType(TransactionType::Report, 'ModifyAll', 30);
    end;

    [Test]
    procedure TxS31_Snapshot_TrappedWrite_SetUpdate_TakesEffect()
    begin
        SetAfterTrappedWrite(TransactionType::Snapshot, 31);
    end;

    [Test]
    procedure TxS32_Browse_TrappedWrite_SetUpdate_TakesEffect()
    begin
        SetAfterTrappedWrite(TransactionType::Browse, 32);
    end;

    [Test]
    procedure TxS33_Report_TrappedWrite_SetUpdate_TakesEffect()
    begin
        SetAfterTrappedWrite(TransactionType::Report, 33);
    end;

    [Test]
    procedure TxS34_Snapshot_DeleteAllNoRows_Raises()
    begin
        WriteAtType(TransactionType::Snapshot, 'DeleteAllNoRows', 34);
    end;

    [Test]
    procedure TxS35_Browse_TemporaryInsert_Writes()
    begin
        TemporaryInsertAtType(TransactionType::Browse, 35);
    end;

    // Ends the transaction, sets UpdateNoLocks and deletes the rows of the cell, so a cell starts as the one before it left.
    local procedure Reset(EntryNo: Integer)
    var
        TxSRow: Record "TxS Row";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        TxSRow.SetRange("Entry No.", EntryNo, EntryNo + 1);
        TxSRow.DeleteAll();
        Commit();
    end;

    // A Commit, a set to Before, then an Insert (Write) or a FindFirst of a row the cell inserted before the Commit, then a set
    // to Next: whether it raises, and the type after it.
    local procedure SetAfterCall(Before: TransactionType; Write: Boolean; Next: TransactionType; EntryNo: Integer; Raises: Boolean; TypeAfter: Text)
    var
        TxSRow: Record "TxS Row";
    begin
        Reset(EntryNo);
        if not Write then begin
            TxSRow."Entry No." := EntryNo;
            TxSRow.Insert();
            Commit();
        end;
        CurrentTransactionType(Before);
        if Write then begin
            TxSRow."Entry No." := EntryNo;
            TxSRow.Insert();
        end else
            TxSRow.FindFirst();
        Assert.AreEqual(Format(Before), Format(CurrentTransactionType()), 'The type after the database call.');
        if Raises then begin
            Assert.IsFalse(TrySet(Next), 'The set raises.');
            Assert.AreEqual('DB:CannotChangeTransactionType', GetLastErrorCode(), 'The error code of the set.');
            Assert.AreEqual(StrSubstNo(CannotChangeTxt, Format(Before), Format(Next)), GetLastErrorText(), 'The error text of the set.');
        end else
            Assert.IsTrue(TrySet(Next), 'The set does not raise.');
        Assert.AreEqual(TypeAfter, Format(CurrentTransactionType()), 'The type after the set.');
        Reset(EntryNo);
    end;

    // A Commit, a row, a set to Before, then a write of the row: it raises, the type stays, and the row is unchanged.
    local procedure WriteAtType(Before: TransactionType; Op: Text; EntryNo: Integer)
    var
        TxSRow: Record "TxS Row";
    begin
        Reset(EntryNo);
        TxSRow."Entry No." := EntryNo;
        TxSRow.Insert();
        Commit();
        CurrentTransactionType(Before);
        TxSRow.Get(EntryNo);
        asserterror case Op of
            'Insert':
                begin
                    TxSRow."Entry No." := EntryNo + 1;
                    TxSRow.Insert();
                end;
            'Modify':
                begin
                    TxSRow.Touched := true;
                    TxSRow.Modify();
                end;
            'Delete':
                TxSRow.Delete();
            'DeleteAll':
                begin
                    TxSRow.SetRange("Entry No.", EntryNo);
                    TxSRow.DeleteAll();
                end;
            'DeleteAllNoRows':
                begin
                    TxSRow.SetRange("Entry No.", -1);
                    TxSRow.DeleteAll();
                end;
            'ModifyAll':
                begin
                    TxSRow.SetRange("Entry No.", EntryNo);
                    TxSRow.ModifyAll(Touched, true);
                end;
        end;
        Assert.AreEqual('DB:TransActionIsReadOnly', GetLastErrorCode(), 'The error code of the write.');
        Assert.AreEqual(ReadOnlyTxt, GetLastErrorText(), 'The error text of the write.');
        Assert.AreEqual(Format(Before), Format(CurrentTransactionType()), 'The type after the write.');
        TxSRow.Reset();
        TxSRow.SetRange("Entry No.", EntryNo, EntryNo + 1);
        Assert.AreEqual(1, TxSRow.Count(), 'The rows after the write.');
        TxSRow.FindFirst();
        Assert.IsFalse(TxSRow.Touched, 'The row after the write.');
        Reset(EntryNo);
    end;

    // After a write the type refuses, which asserterror traps and rolls back, a set to Update takes effect.
    local procedure SetAfterTrappedWrite(Before: TransactionType; EntryNo: Integer)
    var
        TxSRow: Record "TxS Row";
    begin
        Reset(EntryNo);
        CurrentTransactionType(Before);
        TxSRow."Entry No." := EntryNo;
        asserterror TxSRow.Insert();
        Assert.AreEqual('DB:TransActionIsReadOnly', GetLastErrorCode(), 'The error code of the write.');
        Assert.IsTrue(TrySet(TransactionType::Update), 'The set does not raise.');
        Assert.AreEqual('Update', Format(CurrentTransactionType()), 'The type after the set.');
        Reset(EntryNo);
    end;

    // A temporary record holds no database row: its Insert writes at a type that refuses database writes.
    local procedure TemporaryInsertAtType(Before: TransactionType; EntryNo: Integer)
    var
        TempTxSRow: Record "TxS Row" temporary;
    begin
        Reset(EntryNo);
        CurrentTransactionType(Before);
        TempTxSRow."Entry No." := EntryNo;
        TempTxSRow.Insert();
        Assert.AreEqual(1, TempTxSRow.Count(), 'The temporary rows.');
        Assert.AreEqual(Format(Before), Format(CurrentTransactionType()), 'The type after the temporary Insert.');
        Reset(EntryNo);
    end;

    [TryFunction]
    local procedure TrySet(NewType: TransactionType)
    begin
        CurrentTransactionType(NewType);
    end;

    [Test]
    procedure TxS36_UpdateNoLocksModify_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'Modify');
    end;

    [Test]
    procedure TxS37_UpdateModify_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'Modify');
    end;

    [Test]
    procedure TxS38_UpdateNoLocksDelete_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'Delete');
    end;

    [Test]
    procedure TxS39_UpdateDelete_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'Delete');
    end;

    [Test]
    procedure TxS40_UpdateNoLocksDeleteAll_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'DeleteAll');
    end;

    [Test]
    procedure TxS41_UpdateDeleteAll_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'DeleteAll');
    end;

    [Test]
    procedure TxS42_UpdateNoLocksDeleteAllOfNoRow_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'DeleteAllNoRows');
    end;

    [Test]
    procedure TxS43_UpdateDeleteAllOfNoRow_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'DeleteAllNoRows');
    end;

    [Test]
    procedure TxS44_UpdateNoLocksModifyAll_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'ModifyAll');
    end;

    [Test]
    procedure TxS45_UpdateModifyAll_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'ModifyAll');
    end;

    [Test]
    procedure TxS46_UpdateNoLocksModifyAllOfNoRow_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'ModifyAllNoRows');
    end;

    [Test]
    procedure TxS47_UpdateModifyAllOfNoRow_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'ModifyAllNoRows');
    end;

    [Test]
    procedure TxS48_UpdateNoLocksRename_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'Rename');
    end;

    [Test]
    procedure TxS49_UpdateRename_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'Rename');
    end;

    [Test]
    procedure TxS50_UpdateNoLocksTruncate_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'Truncate');
    end;

    [Test]
    procedure TxS51_UpdateTruncate_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'Truncate');
    end;

    [Test]
    procedure TxS52_UpdateNoLocksGetThenInsert_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'GetInsert');
    end;

    [Test]
    procedure TxS53_UpdateGetThenInsert_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'GetInsert');
    end;

    [Test]
    procedure TxS54_UpdateNoLocksInsertAsCondition_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'InsertIf');
    end;

    [Test]
    procedure TxS55_UpdateInsertAsCondition_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'InsertIf');
    end;

    [Test]
    procedure TxS56_UpdateNoLocksRecordRefInsert_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'RefInsert');
    end;

    [Test]
    procedure TxS57_UpdateRecordRefInsert_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'RefInsert');
    end;

    [Test]
    procedure TxS58_UpdateNoLocksRecordRefModify_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'RefModify');
    end;

    [Test]
    procedure TxS59_UpdateRecordRefModify_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'RefModify');
    end;

    [Test]
    procedure TxS60_UpdateNoLocksRecordRefDelete_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'RefDelete');
    end;

    [Test]
    procedure TxS61_UpdateRecordRefDelete_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'RefDelete');
    end;

    [Test]
    procedure TxS62_UpdateNoLocksRecordRefDeleteAll_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'RefDeleteAll');
    end;

    [Test]
    procedure TxS63_UpdateRecordRefDeleteAll_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'RefDeleteAll');
    end;

    [Test]
    procedure TxS64_UpdateNoLocksOtherCompanyInsert_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'CompanyInsert');
    end;

    [Test]
    procedure TxS65_UpdateOtherCompanyInsert_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'CompanyInsert');
    end;

    [Test]
    procedure TxS66_UpdateNoLocksIsolatedStorageSet_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'StorageSet');
    end;

    [Test]
    procedure TxS67_UpdateIsolatedStorageSet_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'StorageSet');
    end;

    [Test]
    procedure TxS68_UpdateNoLocksIsolatedStorageDelete_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'StorageDelete');
    end;

    [Test]
    procedure TxS69_UpdateIsolatedStorageDelete_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'StorageDelete');
    end;

    [Test]
    procedure TxS70_EachTypeGet_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('Get');
    end;

    [Test]
    procedure TxS71_EachTypeGetMissing_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('GetMissing');
    end;

    [Test]
    procedure TxS72_EachTypeGetBySystemId_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('GetBySystemId');
    end;

    [Test]
    procedure TxS73_EachTypeFind_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('Find');
    end;

    [Test]
    procedure TxS74_EachTypeFindEquals_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('FindEquals');
    end;

    [Test]
    procedure TxS75_EachTypeFindLast_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('FindLast');
    end;

    [Test]
    procedure TxS76_EachTypeFindSet_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('FindSet');
    end;

    [Test]
    procedure TxS77_EachTypeFindSetNext_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('FindSetNext');
    end;

    [Test]
    procedure TxS78_EachTypeCount_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('Count');
    end;

    [Test]
    procedure TxS79_EachTypeCountApprox_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('CountApprox');
    end;

    [Test]
    procedure TxS80_EachTypeIsEmpty_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('IsEmpty');
    end;

    [Test]
    procedure TxS81_EachTypeCalcFields_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('CalcFields');
    end;

    [Test]
    procedure TxS82_EachTypeCalcSums_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('CalcSums');
    end;

    [Test]
    procedure TxS83_EachTypeRecordRefFindFirst_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('RefFindFirst');
    end;

    [Test]
    procedure TxS84_EachTypeRecordRefCount_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('RefCount');
    end;

    [Test]
    procedure TxS85_EachTypeOtherCompanyFindFirst_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('CompanyFindFirst');
    end;

    [Test]
    procedure TxS86_EachTypeIsolatedStorageGet_SetSameType_NoEffect()
    begin
        SetSameTypeAfterRead('StorageGet');
    end;

    [Test]
    procedure TxS87_ReadOnlyTypes_DeleteAllOfNoRow_Raises()
    begin
        CallAtReadOnlyTypes('DeleteAllNoRows');
    end;

    [Test]
    procedure TxS88_ReadOnlyTypes_ModifyAllOfNoRow_Raises()
    begin
        CallAtReadOnlyTypes('ModifyAllNoRows');
    end;

    [Test]
    procedure TxS89_ReadOnlyTypes_Rename_Raises()
    begin
        CallAtReadOnlyTypes('Rename');
    end;

    [Test]
    procedure TxS90_ReadOnlyTypes_Truncate_Raises()
    begin
        CallAtReadOnlyTypes('Truncate');
    end;

    [Test]
    procedure TxS91_ReadOnlyTypes_RecordRefInsert_Raises()
    begin
        CallAtReadOnlyTypes('RefInsert');
    end;

    [Test]
    procedure TxS92_ReadOnlyTypes_RecordRefModify_Raises()
    begin
        CallAtReadOnlyTypes('RefModify');
    end;

    [Test]
    procedure TxS93_ReadOnlyTypes_RecordRefDelete_Raises()
    begin
        CallAtReadOnlyTypes('RefDelete');
    end;

    [Test]
    procedure TxS94_ReadOnlyTypes_OtherCompanyInsert_Raises()
    begin
        CallAtReadOnlyTypes('CompanyInsert');
    end;

    [Test]
    procedure TxS95_ReadOnlyTypes_OtherCompanyModify_Raises()
    begin
        CallAtReadOnlyTypes('CompanyModify');
    end;

    [Test]
    procedure TxS96_ReadOnlyTypes_OtherCompanyDelete_Raises()
    begin
        CallAtReadOnlyTypes('CompanyDelete');
    end;

    [Test]
    procedure TxS97_ReadOnlyTypes_OtherCompanyDeleteAll_Raises()
    begin
        CallAtReadOnlyTypes('CompanyDeleteAll');
    end;

    [Test]
    procedure TxS98_ReadOnlyTypes_OtherCompanyModifyAll_Raises()
    begin
        CallAtReadOnlyTypes('CompanyModifyAll');
    end;

    [Test]
    procedure TxS99_ReadOnlyTypes_IsolatedStorageSet_Raises()
    begin
        CallAtReadOnlyTypes('StorageSet');
    end;

    [Test]
    procedure TxS100_ReadOnlyTypes_LockTable_Raises()
    begin
        CallAtReadOnlyTypes('LockTable');
    end;

    [Test]
    procedure TxS101_ReadOnlyTypes_FindSetForUpdate_Raises()
    begin
        CallAtReadOnlyTypes('FindSetUpdate');
    end;

    [Test]
    procedure TxS102_UpdateNoLocksLockTable_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'LockTable');
    end;

    [Test]
    procedure TxS103_UpdateLockTable_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'LockTable');
    end;

    [Test]
    procedure TxS104_UpdateNoLocksFindSetForUpdate_SetEachType_OnlyUpdateAndSnapshotRaise()
    begin
        SetEachTypeAfterWrite(TransactionType::UpdateNoLocks, 'FindSetUpdate');
    end;

    [Test]
    procedure TxS105_UpdateFindSetForUpdate_SetEachType_NoEffect()
    begin
        SetEachTypeAfterWrite(TransactionType::Update, 'FindSetUpdate');
    end;

    [Test]
    procedure TxS106_ReadOnlyTypes_InsertAsCondition_Raises()
    begin
        CallAtReadOnlyTypes('InsertIf');
    end;

    [Test]
    procedure TxS107_ReadOnlyTypes_RecordRefDeleteAll_Raises()
    begin
        CallAtReadOnlyTypes('RefDeleteAll');
    end;

    [Test]
    procedure TxS108_ReadOnlyTypes_IsolatedStorageDelete_Raises()
    begin
        CallAtReadOnlyTypes('StorageDelete');
    end;

    // At Before, one write of the given kind has started the transaction; then a set to each type: at UpdateNoLocks a set to
    // Update or Snapshot raises, every other set has no effect.
    local procedure SetEachTypeAfterWrite(Before: TransactionType; Op: Text)
    var
        Next: TransactionType;
        Raises: Boolean;
    begin
        foreach Next in AllTypes() do begin
            Prepare(Op);
            CurrentTransactionType(Before);
            RunCall(Op);
            Raises := (Before = TransactionType::UpdateNoLocks) and (Next in [TransactionType::Update, TransactionType::Snapshot]);
            Assert.AreEqual(not Raises, TrySet(Next), StrSubstNo('A set to %1 does not raise.', Next));
            if Raises then begin
                Assert.AreEqual('DB:CannotChangeTransactionType', GetLastErrorCode(), 'The error code of the set.');
                Assert.AreEqual(StrSubstNo(CannotChangeTxt, Format(Before), Format(Next)), GetLastErrorText(), 'The error text of the set.');
            end;
            Assert.AreEqual(Format(Before), Format(CurrentTransactionType()), StrSubstNo('The type after a set to %1.', Next));
        end;
        CleanUp();
    end;

    // One read of the given kind at each type, then a set to the type the transaction has.
    local procedure SetSameTypeAfterRead(Op: Text)
    var
        Same: TransactionType;
    begin
        foreach Same in AllTypes() do begin
            Prepare(Op);
            CurrentTransactionType(Same);
            RunCall(Op);
            Assert.IsTrue(TrySet(Same), StrSubstNo('A set to %1 does not raise.', Same));
            Assert.AreEqual(Format(Same), Format(CurrentTransactionType()), 'The type after the set.');
        end;
        CleanUp();
    end;

    // The call at Snapshot, Browse and Report: it raises, the type stays and the rows are unchanged.
    local procedure CallAtReadOnlyTypes(Op: Text)
    var
        Before: TransactionType;
    begin
        foreach Before in AllTypes() do
            if Before in [TransactionType::Snapshot, TransactionType::Browse, TransactionType::Report] then begin
                Prepare(Op);
                CurrentTransactionType(Before);
                asserterror RunCall(Op);
                Assert.AreEqual('DB:TransActionIsReadOnly', GetLastErrorCode(), StrSubstNo('The error code at %1.', Before));
                Assert.AreEqual(ReadOnlyTxt, GetLastErrorText(), StrSubstNo('The error text at %1.', Before));
                Assert.AreEqual(Format(Before), Format(CurrentTransactionType()), 'The type after the call.');
                KindRow.Reset();
                Assert.AreEqual(1, KindRow.Count(), 'The rows after the call.');
                KindRow.FindFirst();
                Assert.AreEqual(1, KindRow."Entry No.", 'The key after the call.');
                Assert.IsFalse(KindRow.Touched, 'The row after the call.');
                if Op in ['CompanyModify', 'CompanyDelete', 'CompanyDeleteAll', 'CompanyModifyAll'] then begin
                    OtherCompanyRow.Reset();
                    Assert.AreEqual(1, OtherCompanyRow.Count(), 'The rows in the other company after the call.');
                    OtherCompanyRow.FindFirst();
                    Assert.AreEqual(3, OtherCompanyRow."Entry No.", 'The key in the other company after the call.');
                    Assert.IsFalse(OtherCompanyRow.Touched, 'The row in the other company after the call.');
                end;
                if Op = 'CompanyInsert' then
                    Assert.IsTrue(OtherCompanyRow.IsEmpty(), 'No row in the other company after the call.');
                Assert.AreEqual(Op = 'StorageDelete', IsolatedStorage.Contains('TxS', DataScope::Module), 'The isolated storage key after the call.');
            end;
        CleanUp();
    end;

    local procedure AllTypes() Types: List of [TransactionType]
    begin
        Types.Add(TransactionType::UpdateNoLocks);
        Types.Add(TransactionType::Update);
        Types.Add(TransactionType::Snapshot);
        Types.Add(TransactionType::Browse);
        Types.Add(TransactionType::Report);
    end;

    // Entry 1 is the only row, and entry 3 the only one in another company for the calls that need a row there; the isolated storage key exists only for the
    // calls that read or delete it. All committed, so the next set is made before any database call.
    local procedure Prepare(Op: Text)
    var
        Company: Record Company;
    begin
        Clear(OtherCompanyRow);
        if Op.StartsWith('Company') then begin
            Company.SetFilter(Name, '<>%1', CompanyName());
            Company.FindFirst();
            OtherCompanyRow.ChangeCompany(Company.Name);
        end;
        CleanUp();
        Clear(KindRow);
        KindRow."Entry No." := 1;
        KindRow.Insert();
        KindRef.GetTable(KindRow);
        if Op in ['CompanyModify', 'CompanyDelete', 'CompanyDeleteAll', 'CompanyModifyAll', 'CompanyFindFirst'] then begin
            OtherCompanyRow."Entry No." := 3;
            OtherCompanyRow.Insert();
        end;
        if Op in ['StorageGet', 'StorageDelete'] then
            IsolatedStorage.Set('TxS', 'Value', DataScope::Module);
        Commit();
    end;

    // Ends at UpdateNoLocks, as Reset does: the next test method starts with the type this one leaves.
    local procedure CleanUp()
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        KindRow.Reset();
        KindRow.DeleteAll();
        OtherCompanyRow.DeleteAll();
        if IsolatedStorage.Contains('TxS', DataScope::Module) then
            IsolatedStorage.Delete('TxS', DataScope::Module);
        Commit();
    end;

    // The one database call of a cell.
    local procedure RunCall(Op: Text)
    var
        ALTParent: Record "ALT Parent";
        ALTChild: Record "ALT Child";
        Found: Boolean;
        RowCount: Integer;
        StoredValue: Text;
    begin
        case Op of
            'Modify':
                begin
                    KindRow.Touched := true;
                    KindRow.Modify();
                end;
            'Delete':
                KindRow.Delete();
            'DeleteAll':
                KindRow.DeleteAll();
            'DeleteAllNoRows':
                begin
                    KindRow.SetRange("Entry No.", -1);
                    KindRow.DeleteAll();
                end;
            'ModifyAll':
                KindRow.ModifyAll(Touched, true);
            'ModifyAllNoRows':
                begin
                    KindRow.SetRange("Entry No.", -1);
                    KindRow.ModifyAll(Touched, true);
                end;
            'Rename':
                KindRow.Rename(2);
            'Truncate':
                KindRow.Truncate();
            'GetInsert':
                begin
                    KindRow.Get(1);
                    KindRow."Entry No." := 2;
                    KindRow.Insert();
                end;
            'InsertIf':
                begin
                    KindRow."Entry No." := 2;
                    if KindRow.Insert() then;
                end;
            'RefInsert':
                begin
                    KindRef.Field(1).Value := 2;
                    KindRef.Insert();
                end;
            'RefModify':
                begin
                    KindRef.Field(2).Value := true;
                    KindRef.Modify();
                end;
            'RefDelete':
                KindRef.Delete();
            'RefDeleteAll':
                KindRef.DeleteAll();
            'CompanyInsert':
                begin
                    OtherCompanyRow."Entry No." := 2;
                    OtherCompanyRow.Insert();
                end;
            'CompanyModify':
                begin
                    OtherCompanyRow.Touched := true;
                    OtherCompanyRow.Modify();
                end;
            'CompanyDelete':
                OtherCompanyRow.Delete();
            'CompanyDeleteAll':
                OtherCompanyRow.DeleteAll();
            'CompanyModifyAll':
                OtherCompanyRow.ModifyAll(Touched, true);
            'StorageSet':
                IsolatedStorage.Set('TxS', 'Value', DataScope::Module);
            'StorageDelete':
                IsolatedStorage.Delete('TxS', DataScope::Module);
            'LockTable':
                KindRow.LockTable();
            'FindSetUpdate':
                KindRow.FindSet(true);
            'Get':
                KindRow.Get(1);
            'GetMissing':
                begin
                    Found := KindRow.Get(9);
                    Assert.IsFalse(Found, 'Get finds no row.');
                end;
            'GetBySystemId':
                KindRow.GetBySystemId(KindRow.SystemId);
            'Find':
                KindRow.Find('-');
            'FindEquals':
                KindRow.Find();
            'FindLast':
                KindRow.FindLast();
            'FindSet':
                KindRow.FindSet();
            'FindSetNext':
                begin
                    KindRow.FindSet();
                    RowCount := KindRow.Next();
                    Assert.AreEqual(0, RowCount, 'Next finds no other row.');
                end;
            'Count':
                begin
                    RowCount := KindRow.Count();
                    Assert.AreEqual(1, RowCount, 'Count.');
                end;
            'CountApprox':
                RowCount := KindRow.CountApprox();
            'IsEmpty':
                begin
                    Found := not KindRow.IsEmpty();
                    Assert.IsTrue(Found, 'IsEmpty finds the row.');
                end;
            'CalcFields':
                begin
                    ALTParent."Entry No." := 1;
                    ALTParent.CalcFields("Child Amount");
                end;
            'CalcSums':
                ALTChild.CalcSums(Amount);
            'RefFindFirst':
                KindRef.FindFirst();
            'RefCount':
                begin
                    RowCount := KindRef.Count();
                    Assert.AreEqual(1, RowCount, 'Count of the RecordRef.');
                end;
            'CompanyFindFirst':
                OtherCompanyRow.FindFirst();
            'StorageGet':
                IsolatedStorage.Get('TxS', DataScope::Module, StoredValue);
            else
                Error('Unknown call %1.', Op);
        end;
    end;
}
