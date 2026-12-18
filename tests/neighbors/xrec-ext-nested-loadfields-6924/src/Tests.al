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

    // The record is a by-value parameter that holds Rec's copy: no cell, so main's answer (refused).
    [Test]
    procedure Keep_Nested_ByValueParameter()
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

    // The nested statement works on the row of the running operation: main's answer, refused.
    [Test]
    procedure Keep_Nested_SameRowDeleteInOnDelete()
    var
        Row: Record "NNL Row";
    begin
        Start('ED', 13);
        Row.Get('OLD2');
        Row.Delete(true);
        Log.Has('E.OnDelete after R=OLD2/stored2 X=OLD2/stored2');
    end;

    [Test]
    procedure Keep_Nested_SameRowDeleteInOnAfterInsert()
    begin
        Start('EAI2', 13);
        InsertNew();
        Log.Has('E.OnAfterInsert after R=NEW/buf X=NEW/buf');
    end;

    // The trigger moves Rec's buffer to another key, then a nested statement deletes the row the Delete works on: the row of the
    // operation is the one it began on, so main's answer.
    [Test]
    procedure Keep_Nested_SameRow_TriggerMovedRec()
    var
        Row: Record "NNL Row";
    begin
        Start('EDMOVE', 0);
        Row.Get('OLD2');
        Row.Delete(true);
    end;

    // A local record handed on by var, then Insert(true) in that procedure: the var transfer has no cell, main's answer.
    [Test]
    procedure Keep_Nested_LocalHandedOnByVar_InsertTrue()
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
}
