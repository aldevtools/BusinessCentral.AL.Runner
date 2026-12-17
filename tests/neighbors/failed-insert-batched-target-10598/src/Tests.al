codeunit 50704 "NFB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "NFB Cells";

    local procedure CheckTrigger(Act: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Cells.TriggerAnswer(Act);
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure CheckSixth(Way: Text; Target: Integer; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Cells.SixthRow(Way, Target);
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure CheckWorker(How: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Cells.WorkerSees(How);
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure Check(Sequence: Text; Expected: Text)
    var
        Row: Record "NFB Row";
        Actual: Text;
    begin
        // A test that is refused after its Commit leaves its rows.
        Row.DeleteAll();
        Commit();
        Actual := Cells.Answer(Sequence);
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // The shapes the rule does not decide come first: no refused test runs before them.
    [Test]
    procedure NotFollowed_TargetLast()
    begin
        Check('S/1 T/1 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure NotFollowed_TargetModified()
    begin
        Check('S/1 T/1 T/2 mod:T/1 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure NotFollowed_FifthRow()
    begin
        Check('S/1 S/2 S/3 S/4 T/1 T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure NotFollowed_FindFirstBetween()
    begin
        Check('S/1 T/1 findfirst T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure NotFollowed_TwoLocks()
    begin
        Check('S/1 locktable T/1 locktable findset insert transfer modify', 'written');
    end;

    [Test]
    procedure NotFollowed_SourceByFindFirst()
    begin
        Check('S/1 T/1 readfirst insert transfer modify', 'written');
    end;

    [Test]
    procedure NeverRead_RowAfter()
    begin
        Check('S/1 T/1 T/2 fresh insert modify', 'written');
    end;

    [Test]
    procedure OwnInsertOfTheBatch_RowAfter()
    begin
        Check('owninsert T/1 T/2 movekey insert transfer modify', 'written');
    end;

    [Test]
    procedure Cell_RowAfter()
    begin
        Check('S/1 T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Cell_RowAfter_Committed()
    begin
        Check('S/1 T/1 T/2 commit findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Cell_LockTableFirst()
    begin
        Check('locktable S/1 T/1 T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Cell_LockTableBetween()
    begin
        Check('S/1 T/1 locktable T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Cell_LockTableAfter()
    begin
        Check('S/1 T/1 T/2 locktable findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Cell_CommitThenLockTable()
    begin
        Check('S/1 T/1 T/2 commit locktable findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Cell_LockTableThenCommit()
    begin
        Check('S/1 T/1 locktable T/2 commit findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Cell_TargetLast_Committed()
    begin
        Check('S/1 T/1 commit findset insert transfer modify', 'raised long');
    end;

    [Test]
    procedure Sent_VersionReadBetween()
    begin
        Check('S/1 T/1 readversion T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Rows_InsertTrue()
    begin
        Check('true:S/1 true:T/1 true:T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Rows_RecordRef()
    begin
        Check('ref:S/1 ref:T/1 ref:T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Rows_Eight()
    begin
        Check('S/1 S/2 S/3 S/4 S/5 S/6 T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Before_DeleteAll()
    begin
        Check('Q/1 deleteall S/1 T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Before_DeleteAllOfNothing()
    begin
        Check('deleteall S/1 T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Before_Modify()
    begin
        Check('S/1 mod:S/1 T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_ByFindFirst()
    begin
        Check('S/1 T/1 T/2 findfirst findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_ByVersionRead()
    begin
        Check('S/1 T/1 T/2 readversion findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_FieldRefVersionRead()
    begin
        Check('S/1 T/1 readversionref T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure After_TwoWrites()
    begin
        Check('S/1 S/2 T/1 T/2 mod:S/2 mod:T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_ModifyAllOfOtherRow()
    begin
        Check('S/1 S/2 T/1 T/2 modifyallS findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_ModifyAllOfTarget()
    begin
        Check('S/1 T/1 T/2 modifyallT findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_RenameOfOtherRow()
    begin
        Check('S/1 T/1 T/2 rename:T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_UnchangedModifyOfTarget()
    begin
        Check('S/1 T/1 T/2 same:T/1 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_ThreeCommits()
    begin
        Check('S/1 T/1 T/2 commit commit commit get insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_GuardedRun()
    begin
        Check('S/1 T/1 T/2 commit guardedrun get insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_Rollback()
    begin
        Check('S/1 T/1 T/2 commit Q/1 get rollback insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Lock_AfterRead()
    begin
        Check('S/1 T/1 T/2 findset locktable insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_AfterFailedInsert()
    begin
        Check('S/1 T/1 T/2 findset insert locktable transfer modify', 'written');
    end;

    [Test]
    procedure Lock_FindSetThenCommit()
    begin
        Check('S/1 T/1 T/2 locktable findset commit insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Lock_GetUnderIt()
    begin
        Check('S/1 T/1 T/2 locktable get insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_ModifyAfterRead()
    begin
        Check('S/1 T/1 T/2 locktable findset mod:T/2 insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_ReadThenCommit()
    begin
        Check('S/1 T/1 T/2 locktable get commit insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Lock_Twice()
    begin
        Check('S/1 T/1 T/2 locktable locktable findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_ThreeTimes()
    begin
        Check('S/1 T/1 T/2 locktable locktable locktable findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_BySourceVariable()
    begin
        Check('S/1 T/1 T/2 findset locksource insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_ByBufferVariable()
    begin
        Check('S/1 T/1 T/2 findset lockbuffer insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_OtherTable()
    begin
        Check('S/1 T/1 T/2 lockother findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Lock_OtherTable_Committed()
    begin
        Check('S/1 T/1 T/2 lockother commit get insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Lock_RecordRef()
    begin
        Check('S/1 T/1 T/2 lockref findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Lock_UpdLock()
    begin
        Check('S/1 T/1 T/2 updlock findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Lock_FindSetTrue()
    begin
        Check('S/1 T/1 T/2 findupdate findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_FindFirst()
    begin
        Check('S/1 T/1 T/2 readfirst insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_Next()
    begin
        Check('R/1 S/1 T/1 T/2 readnext insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_SetLoadFields()
    begin
        Check('S/1 T/1 T/2 partial insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_CopyMethod()
    begin
        Check('S/1 T/1 T/2 copymethod insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_NoCopy()
    begin
        Check('S/1 T/1 T/2 nocopy insert transfer modify', 'raised short');
    end;

    // O1 of corpus PR 2331.
    [Test]
    procedure Source_OwnInsertOfEarlierBatch()
    begin
        Check('owninsert isempty T/1 T/2 movekey insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_OwnModify()
    begin
        Check('S/1 T/1 T/2 ownmodify insert transfer modify', 'written');
    end;

    [Test]
    procedure Modify_NoTransferFields()
    begin
        Check('S/1 T/1 T/2 findset insert modify', 'raised short');
    end;

    [Test]
    procedure Modify_TwoFailedInserts()
    begin
        Check('S/1 T/1 T/2 findset insert insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Modify_ResultUsed()
    begin
        Check('S/1 T/1 T/2 findset insert transfer modifyused', 'raised short');
    end;

    [Test]
    procedure Rows_SystemId()
    begin
        Check('S/1 sysid:T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_GetOfNoRow()
    begin
        Check('S/1 T/1 T/2 getmiss findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_ByRecordRefRead()
    begin
        Check('S/1 T/1 T/2 refread findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_WriteOfOtherTable()
    begin
        Check('S/1 T/1 T/2 other findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_Descending()
    begin
        Check('S/1 T/1 T/2 readdescending insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_MarkedOnly()
    begin
        Check('S/1 T/1 T/2 readmarked insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Failure_TransferBefore()
    begin
        Check('S/1 T/1 T/2 findset transfer insert modify', 'raised short');
    end;

    [Test]
    procedure Failure_OtherKeyAfter()
    begin
        Check('S/1 T/1 T/2 T/3 findset insert rekey modify', 'raised short');
    end;

    [Test]
    procedure Failure_WriteAfter()
    begin
        Check('S/1 T/1 T/2 findset insert mod:T/2 transfer modify', 'raised short');
    end;

    [Test]
    procedure Failure_CommitAfter()
    begin
        Check('S/1 T/1 T/2 get insert commit transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_BySystemId()
    begin
        Check('S/1 T/1 T/2 sysidhit findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_UnchangedModifyOfOtherRow()
    begin
        Check('S/1 S/2 T/1 T/2 same:S/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Trigger_WritesNothing()
    begin
        CheckTrigger('nothing', 'raised short');
    end;

    [Test]
    procedure Sent_BySystemId_NoRow()
    begin
        Check('S/1 T/1 T/2 sysidmiss findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_ByRecordRefSystemId()
    begin
        Check('S/1 T/1 T/2 refsysidhit findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_ByRecordRefSystemId_NoRow()
    begin
        Check('S/1 T/1 T/2 refsysidmiss findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_ByIsEmptyOfNoRow()
    begin
        Check('S/1 T/1 T/2 isemptyX findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure OwnInsert_SystemIdTarget()
    begin
        Check('owninsert sysid:T/1 T/2 movekey insert transfer modify', 'written');
    end;

    [Test]
    procedure OwnInsert_SentByRecordRef()
    begin
        Check('owninsert T/1 T/2 refread movekey insert transfer modify', 'written');
    end;

    [Test]
    procedure After_RenameByKeyOnly()
    begin
        Check('S/1 T/3 T/2 renamekey findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Failure_TransferOtherRow()
    begin
        Check('S/1 T/1 T/2 findset insert transferrow modify', 'raised short');
    end;

    [Test]
    procedure Failure_TransferOtherTable()
    begin
        Check('S/1 T/1 T/2 findset insert transfertable modify', 'raised short');
    end;

    [Test]
    procedure Trigger_InsertWritesOtherTable()
    begin
        CheckTrigger('insert other', 'raised short');
    end;

    [Test]
    procedure Trigger_InsertWritesOtherRow()
    begin
        CheckTrigger('insert row', 'raised short');
    end;

    [Test]
    procedure Trigger_ModifyWritesOtherTable()
    begin
        CheckTrigger('modify other', 'raised short');
    end;

    [Test]
    procedure Trigger_ModifyWritesOtherRow()
    begin
        CheckTrigger('modify row', 'raised short');
    end;

    [Test]
    procedure Trigger_ModifyWritesTarget()
    begin
        CheckTrigger('modify target', 'written');
    end;

    // The answers of the next three are G8, G9 and G10 of corpus PR 2327.
    [Test]
    procedure Trigger_ModifyWritesTarget_ReadBeforeAnyWrite()
    begin
        CheckTrigger('committed modify target', 'raised long');
    end;

    [Test]
    procedure Trigger_ModifyWritesTarget_BufferWroteItsRow()
    begin
        CheckTrigger('own modify target', 'written');
    end;

    [Test]
    procedure Trigger_ModifyAllOfTarget()
    begin
        CheckTrigger('modify all', 'raised short');
    end;

    [Test]
    procedure Trigger_ModifyDeletesTarget()
    begin
        CheckTrigger('modify delete', 'no row');
    end;

    // A new row under the target's key is another row, also when it is followed itself: the older rule answers, as for a Modify of it.
    [Test]
    procedure Trigger_ModifyReplacesTarget()
    begin
        CheckTrigger('modify replace', 'written');
    end;

    [Test]
    procedure Trigger_ModifyReplacesTarget_NoLaterRow()
    begin
        CheckTrigger('modify replace alone', 'written');
    end;

    [Test]
    procedure Sent_ByModifyAllOfNoRow()
    begin
        Check('S/1 T/1 T/2 modifyallX findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Sent_ByDeleteAllOfNoRow()
    begin
        Check('S/1 T/1 T/2 deleteallX findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_SetTable()
    begin
        Check('S/1 T/1 T/2 settable insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Source_SetTable_TargetLast()
    begin
        Check('S/1 T/1 settable insert transfer modify', 'written');
    end;

    [Test]
    procedure Source_CopyMethod_TargetLast()
    begin
        Check('S/1 T/1 copymethod insert transfer modify', 'written');
    end;

    [Test]
    procedure Source_GetBySystemId()
    begin
        Check('S/1 T/1 T/2 getsysid insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Failure_WriteOfOtherTableAfter()
    begin
        Check('S/1 T/1 T/2 findset insert other transfer modify', 'raised short');
    end;

    [Test]
    procedure Failure_OfAnotherKeyBefore()
    begin
        Check('S/1 T/1 T/2 findset rekey insert movekeyback insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Lock_OtherTableAfterFailedInsert()
    begin
        Check('S/1 T/1 T/2 findset insert lockother transfer modify', 'raised short');
    end;

    [Test]
    procedure Rows_LastByRecordRef()
    begin
        Check('S/1 T/1 ref:T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure After_ModifyAllThenModify()
    begin
        Check('S/1 T/1 T/2 modifyallT mod:T/1 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure After_RollbackOfTargetModify()
    begin
        Check('S/1 T/1 T/2 findset commit mod:T/1 rollback insert transfer modify', 'raised short');
    end;

    // N1, N4 and P1 of corpus PR 2331.
    [Test]
    procedure Batch_ImportOfSixRows()
    begin
        Check('S/1 commit importsix findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure Batch_ImportedRowIsOneOfFive()
    begin
        Check('S/1 commit S/2 S/3 S/4 importone T/1 T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure Batch_PageRowBetween()
    begin
        Check('S/1 T/1 pagerow T/2 findset insert transfer modify', 'written');
    end;

    // A read of a waiting row's SystemRowVersion leaves what a page background task's worker sees as it is without that read; a Get sends
    // the row.
    [Test]
    procedure Worker_NoSend()
    begin
        CheckWorker('none', 'No');
    end;

    [Test]
    procedure Worker_AfterVersionRead()
    begin
        CheckWorker('version', 'No');
    end;

    [Test]
    procedure Worker_AfterFieldRefVersionRead()
    begin
        CheckWorker('versionref', 'No');
    end;

    [Test]
    procedure Worker_AfterGet()
    begin
        CheckWorker('get', 'Yes');
    end;

    [Test]
    procedure Worker_NoSend_Lock()
    begin
        CheckWorker('none lock', 'No');
    end;

    [Test]
    procedure Worker_AfterVersionRead_Lock()
    begin
        CheckWorker('version lock', 'No');
    end;

    [Test]
    procedure Worker_AfterFieldRefVersionRead_Lock()
    begin
        CheckWorker('versionref lock', 'No');
    end;

    [Test]
    procedure Worker_AfterGet_Lock()
    begin
        CheckWorker('get lock', 'Yes');
    end;

    // An access of the table in another company between T/1 and T/2: a record method or a statement Insert sends the rows that wait
    // here, so T/1 is the last row of its batch; for a GetBySystemId miss and an Insert of another table that is not queued no cell says.
    // A GetBySystemId that finds the row of the other company is not here: the runtime looks the SystemId up in the session company, as on main.
    [Test]
    procedure OtherCompany_None()
    begin
        Check('b:setup S/1 T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure OtherCompany_Get()
    begin
        Check('b:setup S/1 T/1 b:get T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GetMiss()
    begin
        Check('b:setup S/1 T/1 b:getmiss T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GetBySystemIdMiss()
    begin
        Check('b:setup S/1 T/1 b:sysidmiss T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_RecordRefGetBySystemIdMiss()
    begin
        Check('b:setup S/1 T/1 b:refsysidmiss T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GuardedInsertSameTable()
    begin
        Check('b:setup S/1 T/1 b:guardedsame T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_StatementInsertSameTable()
    begin
        Check('b:setup S/1 T/1 b:statementsame T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GuardedInsertOtherTable()
    begin
        Check('b:setup S/1 T/1 b:guardedother T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_StatementInsertOtherTable()
    begin
        Check('b:setup S/1 T/1 b:statementother T/2 findset insert transfer modify', 'written');
    end;

    // Five rows end a batch; a sixth from the after-insert table extension trigger or subscriber of the fifth: no cell says whether it
    // joins that batch.
    [Test]
    procedure Sixth_Sequential_Target4()
    begin
        CheckSixth('seq', 4, 'raised short');
    end;

    [Test]
    procedure Sixth_Sequential_Target5()
    begin
        CheckSixth('seq', 5, 'written');
    end;

    [Test]
    procedure Sixth_Sequential_Target6()
    begin
        CheckSixth('seq', 6, 'written');
    end;

    [Test]
    procedure Sixth_ExtensionTrigger_Target4()
    begin
        CheckSixth('ext', 4, 'written');
    end;

    [Test]
    procedure Sixth_ExtensionTrigger_Target5()
    begin
        CheckSixth('ext', 5, 'written');
    end;

    [Test]
    procedure Sixth_ExtensionTrigger_Target6()
    begin
        CheckSixth('ext', 6, 'written');
    end;

    [Test]
    procedure Sixth_Subscriber_Target4()
    begin
        CheckSixth('sub', 4, 'written');
    end;

    [Test]
    procedure Sixth_Subscriber_Target5()
    begin
        CheckSixth('sub', 5, 'written');
    end;

    [Test]
    procedure Sixth_Subscriber_Target6()
    begin
        CheckSixth('sub', 6, 'written');
    end;

    // The same with the row of NFB B committed before the rows here: no write of the table in another company is open.
    [Test]
    procedure OtherCompany_None_Committed()
    begin
        Check('b:setup commit S/1 T/1 T/2 findset insert transfer modify', 'raised short');
    end;

    [Test]
    procedure OtherCompany_Get_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:get T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GetMiss_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:getmiss T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GetBySystemIdMiss_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:sysidmiss T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_RecordRefGetBySystemIdMiss_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:refsysidmiss T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GuardedInsertSameTable_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:guardedsame T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_StatementInsertSameTable_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:statementsame T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_GuardedInsertOtherTable_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:guardedother T/2 findset insert transfer modify', 'written');
    end;

    [Test]
    procedure OtherCompany_StatementInsertOtherTable_Committed()
    begin
        Check('b:setup commit S/1 T/1 b:statementother T/2 findset insert transfer modify', 'written');
    end;
}
