codeunit 52410 "NNL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NNL Log";
        Setup: Codeunit "NNL Setup";

    local procedure Start(Where: Text; Act: Integer)
    var
        Row: Record "NNL Row";
    begin
        Row.DeleteAll(false);
        Row.K := 'OLD2';
        Row.V := 'stored2';
        Row.Insert(false);
        Row.K := 'OLD3';
        Row.V := 'stored3';
        Row.Insert(false);
        Log.Reset();
        Setup.Arm(Where, Act);
    end;

    local procedure InsertNew()
    var
        Row: Record "NNL Row";
    begin
        Row.Init();
        Row.K := 'NEW';
        Row.V := 'buf';
        Row.Insert(true);
    end;

    // Served: the nested statement of the cells of corpus PR 2358, on a local variable; outer Rec and xRec stay.
    [Test]
    procedure Nested_LocalVariable_InsertTrue()
    begin
        Start('EI', 1);
        InsertNew();
        Log.Has('E.OnInsert R=IN/inner X=IN/inner');
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Nested_LocalVariable_InsertFalse()
    begin
        Start('EI', 2);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Nested_LocalVariable_DeleteTrueOfOtherRow()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 3);
        Row.Get('OLD2');
        Row.Delete(true);
        Log.Has('E.OnDelete after R=OLD2/stored2 X=OLD2/stored2');
    end;

    [Test]
    procedure Nested_OneProcedureDeeper()
    begin
        Start('EI', 4);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Nested_WholeWriteIntoLocalVariable()
    begin
        Start('EI', 12);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    // Served since the var-transfer cells of corpus PR 2358: a record handed on by value holds Rec's copy (rules 1 and 4).
    [Test]
    procedure Nested_ByValueParameter()
    begin
        Start('EI', 5);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    // Not served: the statement runs on the record the call runs on (handed by var), or is not an Insert or Delete statement.
    [Test]
    procedure Keep_Nested_OnRecHandedByVar()
    begin
        Start('EAI', 0);
        InsertNew();
        Log.Has('E.OnAfterInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Nested_ModifyTrue()
    begin
        Start('EI', 6);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Nested_Rename()
    begin
        Start('EI', 10);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Nested_CodeunitRun()
    begin
        Start('EI', 7);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Nested_TryFunction()
    begin
        Start('EI', 8);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Nested_TemporaryVariable()
    begin
        Start('EI', 9);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Nested_AfterCopyIntoVariable()
    begin
        Start('EI', 11);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    // The statement stands in the trigger itself, not in a procedure the trigger called.
    [Test]
    procedure Keep_Nested_DirectInTrigger()
    begin
        Start('EBI', 0);
        InsertNew();
        Log.Has('E.OnBeforeInsert R=NEW/buf X=NEW/buf');
    end;

    // Served: SetLoadFields on a record nothing was fetched into (cells Ins_LoadA_Init, Ins_LoadA_NoInit, Ins_LoadA_KeyOnly).
    [Test]
    procedure LoadFields_NeverFetched_Init_InsertTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('', 0);
        Row.SetLoadFields(V);
        Row.Init();
        Row.K := 'NEW';
        Row.V := 'buf';
        Row.Insert(true);
        Log.Has('E.OnInsert R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure LoadFields_NeverFetched_KeyOnly_InsertTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('', 0);
        Row.SetLoadFields(V);
        Row.Init();
        Row.K := 'NEW';
        Row.Insert(true);
        Log.Has('E.OnInsert R=NEW/ X=NEW/');
    end;

    // Not served: a row was fetched under the load list (the JIT load of an unloaded field is not reproduced).
    [Test]
    procedure Keep_LoadFields_GetThenDelete()
    var
        Row: Record "NNL Row";
    begin
        Start('', 0);
        Row.SetLoadFields(K);
        Row.Get('OLD2');
        Row.Delete(true);
        Log.Has('E.OnDelete R=OLD2/stored2 X=OLD2/stored2');
    end;

    [Test]
    procedure Keep_LoadFields_GetNewKeyThenInsert()
    var
        Row: Record "NNL Row";
    begin
        Start('', 0);
        Row.SetLoadFields(K);
        Row.Get('OLD2');
        Row.K := 'NEW';
        Row.Insert(true);
        Log.Has('E.OnInsert R=NEW/stored2 X=NEW/stored2');
    end;

    // An outer statement that no call admits (a Copy into the record, a non-key filter, a whole write before Modify(true), a
    // field's OnValidate) runs the nested statement of the cells in a trigger of the table: main's answer, refused.
    [Test]
    procedure Keep_Nested_OuterInsertAfterCopyIntoRecord()
    var
        Row: Record "NNL Row";
        Row2: Record "NNL Row";
    begin
        Start('EI', 1);
        Setup.ArmQuiet('NEW');
        Row.Init();
        Row.K := 'NEW';
        Row2.Copy(Row);
        Row2.Insert(true);
        Log.Has('E.OnInsert after R=IN/inner X=IN/inner');
    end;

    [Test]
    procedure Keep_Nested_OuterInsertAfterNonKeyFilter()
    var
        Row: Record "NNL Row";
    begin
        Start('EI', 1);
        Setup.ArmQuiet('NEW');
        Row.SetFilter(V, '<>X');
        Row.Init();
        Row.K := 'NEW';
        Row.Insert(true);
        Log.Has('E.OnInsert after R=IN/inner X=IN/inner');
    end;

    // A whole write into the outer record before its Modify(true): the nested statement's xRec does not read it (history-free).
    [Test]
    procedure Keep_Nested_OuterModifyAfterWholeWrite()
    var
        Row: Record "NNL Row";
        Src: Record "NNL Row";
    begin
        Start('EM', 1);
        Src.Get('OLD2');
        Row := Src;
        Setup.ArmQuiet('OLD2');
        Row.V := 'mod';
        Row.Modify(true);
        Log.Has('E.OnInsert after R=IN/inner X=IN/inner');
    end;

    [Test]
    procedure Keep_Nested_OuterFieldOnValidate()
    var
        Row: Record "NNL Row";
    begin
        Start('FV', 1);
        Row.Init();
        Row.K := 'NEW';
        Row.Validate(W, 'x');
        Log.Has('E.OnInsert after R=IN/inner X=IN/inner');
    end;

    // A statement in a subscriber of an outer operation. Main refuses all of them (a subscriber frame is no table trigger); the
    // outer operation that no call admits (a non-key filter, a whole write) runs no measured cell, so it keeps that answer.
    [Test]
    procedure Keep_Subscriber_OuterInsertNotAdmitted_BeforeInsertEvent()
    var
        Row: Record "NNL Row";
    begin
        Start('SBI', 1);
        Setup.ArmQuiet('NEW');
        Row.SetFilter(V, '<>X');
        Row.Init();
        Row.K := 'NEW';
        Row.Insert(true);
        Log.Has('E.OnInsert after R=IN/inner X=IN/inner');
    end;

    [Test]
    procedure Keep_Subscriber_OuterInsertNotAdmitted_AfterInsertEvent()
    var
        Row: Record "NNL Row";
    begin
        Start('SAI', 1);
        Setup.ArmQuiet('NEW');
        Row.SetFilter(V, '<>X');
        Row.Init();
        Row.K := 'NEW';
        Row.Insert(true);
        Log.Has('E.OnInsert after R=IN/inner X=IN/inner');
    end;

    [Test]
    procedure Keep_Subscriber_OuterInsertAdmitted_BeforeInsertEvent()
    begin
        Start('SBI', 1);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Subscriber_OuterInsertAdmitted_AfterInsertEvent()
    begin
        Start('SAI', 1);
        InsertNew();
        Log.Has('E.OnInsert after R=NEW/buf X=NEW/buf');
    end;

    [Test]
    procedure Keep_Subscriber_OuterModifyNotAdmitted()
    var
        Row: Record "NNL Row";
        Src: Record "NNL Row";
    begin
        Start('SBM', 1);
        Src.Get('OLD2');
        Row := Src;
        Setup.ArmQuiet('OLD2');
        Row.V := 'mod';
        Row.Modify(true);
        Log.Has('E.OnModify R=OLD2/mod X=OLD2/stored2');
    end;

    [Test]
    procedure Keep_Subscriber_OuterRename()
    var
        Row: Record "NNL Row";
    begin
        Start('SBR', 1);
        Row.Get('OLD2');
        Row.Rename('REN');
        Log.Has('E.OnModify R=REN/stored2 X=OLD2/stored2');
    end;

    // Cells ED_L1V_DelSame and EM_L1V_DelSame: the nested Delete of the row the outer Delete works on, outer Delete raises DB:RecordNotFound.
    [Test]
    procedure Nested_SameRowDeleteInOnDelete()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 13);
        Row.Get('OLD2');
        asserterror Row.Delete(true);
        if ErrorCode() <> 'DB:RecordNotFound' then
            Error('expected DB:RecordNotFound, got %1', ErrorCode());
    end;

    [Test]
    procedure Nested_SameRowDeleteInOnAfterInsert()
    begin
        Start('EAI2', 13);
        InsertNew();
        Log.Has('E.OnAfterInsert after R=NEW/buf X=NEW/buf');
    end;

    // The trigger moves Rec's buffer to another key, then a nested statement deletes the row the Delete works on. No cell moves the key
    // in the trigger itself: the outcome is not asserted, only compared with main.
    [Test]
    procedure Nested_SameRow_TriggerMovedRec()
    var
        Row: Record "NNL Row";
    begin
        Start('EDMOVE', 0);
        Row.Get('OLD2');
        asserterror Row.Delete(true);
    end;

    // A local record handed on by var, then Insert(true) in that procedure: cells EI_L1V_InsOther, served.
    [Test]
    procedure Nested_LocalHandedOnByVar_InsertTrue()
    begin
        Start('EI', 14);
        InsertNew();
    end;

    // Served: Delete(true) after SetLoadFields on a record nothing was fetched into (cell Del_LoadA_KeyOnly).
    [Test]
    procedure LoadFields_NeverFetched_KeyOnly_DeleteTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('', 0);
        Row.SetLoadFields(V);
        Row.Init();
        Row.K := 'OLD2';
        Row.Delete(true);
        Log.Has('E.OnDelete R=OLD2/ X=OLD2/');
    end;

    // Served: a temporary target after a whole write; xRec equals Rec in the extension's trigger (cells XWT TMP_Assign_*).
    [Test]
    procedure Temporary_WholeWrite_InsertTrue()
    var
        Row: Record "NNL Row" temporary;
        Src: Record "NNL Row";
    begin
        Start('', 0);
        Src.Get('OLD2');
        Row := Src;
        Row.K := 'NEW';
        Row.Insert(true);
        Log.Has('E.OnInsert R=NEW/stored2 X=NEW/stored2');
    end;

    local procedure ErrorCode(): Text
    begin
        exit(GetLastErrorCode());
    end;

    // Round 5, HIGH 1: AutoIncrement key, the trigger moves Rec, a codeunit deletes the row the Insert works on. No cell measures an
    // AutoIncrement table: compared with main only.
    [Test]
    procedure Keep_Nested_AutoIncrement_SameRowAfterMove()
    var
        Auto: Record "NNL Auto";
    begin
        Start('', 0);
        Auto.Init();
        Auto.V := 'a';
        Auto.Insert(true);
    end;

    // Round 5, HIGH 2: an element of a local array, and an element of an array handed on by var, no cell runs an array element.
    [Test]
    procedure Keep_Nested_LocalArrayElement_InsertTrue()
    begin
        Start('EI', 15);
        InsertNew();
    end;

    [Test]
    procedure Keep_Nested_VarArrayParameter_InsertTrue()
    begin
        Start('EI', 16);
        InsertNew();
    end;

    // Rec itself handed on by var, then Insert(true) on it (cells *_R1V_Ins*): main's answer.
    [Test]
    procedure Keep_Nested_RecByVar_InsertTrue()
    begin
        Start('EAI3', 0);
        InsertNew();
    end;

    // The outer operation is the row of a ModifyAll, not a single statement: main's answer.
    [Test]
    procedure Keep_Nested_OuterModifyAll_InsertTrue()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 1);
        Row.ModifyAll(V, 'm', true);
    end;

    // Cells EM_L1V_InsSame: Insert(true) of the row the Modify works on, from a codeunit the OnModify calls, on a local record.
    // The pending duplicate-key error is raised at the write of the Modify: DB:RecordExists, the row is not written.
    [Test]
    procedure Nested_LocalVariable_InsertOfOuterRow_ModifyOuter()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 17);
        Row.Get('OLD2');
        Row.V := 'x';
        asserterror Row.Modify(true);
        if ErrorCode() <> 'DB:RecordExists' then
            Error('expected DB:RecordExists, got %1', ErrorCode());
    end;

    // Cells EM_L1V_ModSame and ED_L1V_ModSame: another variable modified the row during the statement, so the outer Modify and
    // Delete raise DB:RecordChanged. Cells ER_L1V_ModSame (Rename) fail on main and head: main's answer, not asserted.
    [Test]
    procedure Nested_LocalVariable_ModifyOfOuterRow_ModifyOuter()
    var
        Row: Record "NNL Row";
    begin
        Start('EM', 18);
        Row.Get('OLD2');
        Row.V := 'x';
        asserterror Row.Modify(true);
        if ErrorCode() <> 'DB:RecordChanged' then
            Error('expected DB:RecordChanged, got %1', ErrorCode());
    end;

    [Test]
    procedure Nested_LocalVariable_ModifyOfOuterRow_DeleteOuter()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 18);
        Row.Get('OLD2');
        asserterror Row.Delete(true);
        if ErrorCode() <> 'DB:RecordChanged' then
            Error('expected DB:RecordChanged, got %1', ErrorCode());
    end;

    [Test]
    procedure Keep_Nested_LocalVariable_ModifyOfOuterRow_RenameOuter()
    var
        Row: Record "NNL Row";
    begin
        Start('ER', 6);
        Row.Get('OLD2');
        Row.Rename('REN');
    end;

    // Plain statements: nothing is armed, so no statement runs inside the extension's triggers.
    // Pinned, TestRecordStaleBufferWrite.al:274: a stale Modify after another variable's Modify in the same transaction is accepted.
    [Test]
    procedure Plain_StaleModify_SameTransaction_Accepted()
    var
        Row: Record "NNL Row";
        Other: Record "NNL Row";
    begin
        Start('', 0);
        Row.Get('OLD2');
        Other.Get('OLD2');
        Other.V := 'o';
        Other.Modify(false);
        Row.V := 'r';
        Row.Modify(false);
        Other.Get('OLD2');
        if Other.V <> 'r' then
            Error('last writer wins: expected r, got %1', Other.V);
    end;

    // Not measured on a plain statement (cells-10933-plain-writes.md, 1): a duplicate-key Insert pending in the insert queue, then
    // a Modify of another row. Y7407 header: the pending error raises at the next access of the table.
    [Test]
    procedure Plain_PendingDuplicateInsert_ThenModify()
    var
        Row: Record "NNL Row";
        Other: Record "NNL Row";
        i: Integer;
    begin
        Start('', 0);
        Row.Get('OLD2');
        Commit();
        for i := 1 to 5 do begin
            Other.Init();
            Other.K := 'P' + Format(i);
            Other.Insert(false);
        end;
        Other.Init();
        Other.K := 'P1';
        Other.Insert(false);
        Row.V := 'x';
        asserterror Row.Modify(false);
        if ErrorCode() <> 'DB:RecordExists' then
            Error('expected DB:RecordExists, got %1', ErrorCode());
    end;

    // Plain Insert(false, true) of a record whose key and SystemId both exist: main's answer, the SystemId's error (not measured;
    // the key's error comes only for a SystemId that a trigger put into the record, assumption insert-key-error-before-system-id).
    [Test]
    procedure Plain_InsertWithKeyAndSystemIdExisting()
    var
        Row: Record "NNL Row";
        Dup: Record "NNL Row";
    begin
        Start('', 0);
        Row.Get('OLD2');
        Dup := Row;
        asserterror Dup.Insert(false, true);
        if ErrorCode() <> 'DB:RecordExists' then
            Error('expected DB:RecordExists, got %1', ErrorCode());
        if GetLastErrorText() = '' then
            Error('no error text');
    end;

    // Cells ED_L1V_InsSame and ER_L1V_InsSame: the same, from the extension's OnDelete and OnRename, with a Delete(true) and a Rename.
    [Test]
    procedure Nested_LocalVariable_InsertOfOuterRow_DeleteOuter()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 17);
        Row.Get('OLD2');
        asserterror Row.Delete(true);
        if ErrorCode() <> 'DB:RecordExists' then
            Error('expected DB:RecordExists, got %1', ErrorCode());
    end;

    [Test]
    procedure Nested_LocalVariable_InsertOfOuterRow_RenameOuter()
    var
        Row: Record "NNL Row";
    begin
        Start('ER', 17);
        Row.Get('OLD2');
        asserterror Row.Rename('REN');
        if ErrorCode() <> 'DB:RecordExists' then
            Error('expected DB:RecordExists, got %1', ErrorCode());
    end;
}
