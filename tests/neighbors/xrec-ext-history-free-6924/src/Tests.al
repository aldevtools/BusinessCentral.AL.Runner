// Neighbor shapes of runner issue 6924, xRec in a table extension's insert and delete triggers: one fact changed per test.
// The rows `Waldo*`, `History_*`, `Frame_*` and `Nested_*` are the statements the corpus measures (PR 1949, PR 1910, PR 2047,
// XRecMsTablesTests.al:1291-1359); each asserts that every trigger saw xRec equal to Rec at the call, inline and by value.
// The rows `Keep_*` are statements nothing measures: they keep main's result.
codeunit 52320 "NXH Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA NXH Log";
        Lib: Codeunit "XA NXH Lib";
        Hook: Codeunit "XA NXH Hook";

    local procedure Start()
    var
        L: Record "XA NXH Line";
        O: Record "XA NXH Other";
        P: Record "XA NXH Parent";
    begin
        L.DeleteAll(false);
        O.DeleteAll(false);
        P.DeleteAll(false);
        Log.Reset();
    end;

    local procedure NewLine(var L: Record "XA NXH Line"; No: Integer; Description: Text)
    begin
        L.Init();
        L."Entry No." := No;
        L.Description := CopyStr(Description, 1, MaxStrLen(L.Description));
    end;

    // A stored row 1 and a copy of it in S, then the log emptied.
    local procedure StoredRow(var S: Record "XA NXH Line")
    var
        L: Record "XA NXH Line";
    begin
        Start();
        NewLine(L, 1, 'D1');
        L.Insert(false);
        S.Get(1);
        S.Description := 'SRC';
    end;

    // The shapes that keep main's result and pass on both sides come first: a test after a refused one is flagged
    // `ran-after-refused-step` on main, which would be a difference that has nothing to do with the shape.

    [Test]
    procedure Keep_ModifyTrue_FromParentTrigger()
    var
        P: Record "XA NXH Parent";
    begin
        Start();
        P.Init();
        P."Entry No." := 1;
        P.Kind := 'HIM';
        P.Insert(true);
        Log.AssertSame(1);
    end;

    [Test]
    procedure Keep_ModifyTrue_AfterWholeWrite()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        L := S;
        L.Modify(true);
        Log.AssertSame(1);
    end;

    [Test]
    procedure Keep_Rename_AfterWholeWrite()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        L := S;
        L.Rename(2);
        Log.AssertSame(1);
    end;

    [Test]
    procedure Keep_InsertFalse_AfterWholeWrite()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        L := S;
        NewLine(L, 2, 'D2');
        L.Insert(false);
        Log.AssertSame(0);
    end;

    [Test]
    procedure Keep_DeleteFalse_AfterWholeWrite()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        L := S;
        L.Delete(false);
        Log.AssertSame(0);
    end;

    // Waldo's first shape: CreateSalesLine twice on one variable.
    [Test]
    procedure Waldo1_CreateLineTwice_OneVariable()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        Lib.CreateLine(L, 1, 'D1');
        Lib.CreateLine(L, 2, 'D2');
        Log.AssertSame(4);
    end;

    [Test]
    procedure Waldo1_CreateLineTwice_ThenDelete()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        Lib.CreateLine(L, 1, 'D1');
        Lib.CreateLine(L, 2, 'D2');
        L.Delete(true);
        Log.AssertSame(5);
    end;

    // Waldo's second shape: a trigger of one table inserts a row of a table whose extension reads xRec.
    [Test]
    procedure Waldo2_ParentOnInsert_InsertsOther()
    var
        P: Record "XA NXH Parent";
    begin
        Start();
        P.Init();
        P."Entry No." := 1;
        P.Kind := 'HI';
        P.Insert(true);
        Log.AssertSame(1);
    end;

    [Test]
    procedure Waldo2_ParentOnInsert_InsertsLineOfSameTable()
    var
        P: Record "XA NXH Parent";
    begin
        Start();
        P.Init();
        P."Entry No." := 1;
        P.Kind := 'HIL';
        P.Insert(true);
        Log.AssertSame(2);
    end;

    [Test]
    procedure History_AssignInTest_ThenInitInsert()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        L := S;
        NewLine(L, 2, 'D2');
        L.Insert(true);
        Log.AssertSame(2);
    end;

    [Test]
    procedure History_WriteBackOfVarArgument_ThenInsert()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        Lib.WriteBack(L, S);
        NewLine(L, 2, 'D2');
        L.Insert(true);
        Log.AssertSame(2);
    end;

    [Test]
    procedure History_TransferFieldsInTest_ThenInsert()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        L.TransferFields(S);
        NewLine(L, 2, 'D2');
        L.Insert(true);
        Log.AssertSame(2);
    end;

    [Test]
    procedure History_AssignThenDelete()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        L := S;
        L.Delete(true);
        Log.AssertSame(1);
    end;

    [Test]
    procedure History_TemporaryTarget_AfterWholeWrite()
    var
        T: Record "XA NXH Line" temporary;
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        T := S;
        NewLine(T, 2, 'D2');
        T.Insert(true);
        Log.AssertSame(2);
    end;

    [Test]
    procedure Frame_ParentOnValidate()
    var
        P: Record "XA NXH Parent";
    begin
        Start();
        P.Init();
        P."Entry No." := 1;
        P.Validate(Kind, 'OV');
        Log.AssertSame(1);
    end;

    [Test]
    procedure Frame_ProcedureOfParentOnValidate()
    var
        P: Record "XA NXH Parent";
    begin
        Start();
        P.Init();
        P."Entry No." := 1;
        P.Validate(Kind, 'OVC');
        Log.AssertSame(1);
    end;

    [Test]
    procedure Frame_ParentOnModify()
    var
        P: Record "XA NXH Parent";
    begin
        Start();
        P.Init();
        P."Entry No." := 1;
        P.Kind := 'HM';
        P.Insert(false);
        P.Modify(true);
        Log.AssertSame(1);
    end;

    [Test]
    procedure Frame_LineOfSameTable_ParentOnValidate()
    var
        P: Record "XA NXH Parent";
    begin
        Start();
        P.Init();
        P."Entry No." := 1;
        P.Validate(Kind, 'OVL');
        Log.AssertSame(2);
    end;

    [Test]
    procedure Frame_IntegrationEventSubscriber()
    var
        Events: Codeunit "XA NXH Events";
    begin
        Start();
        Events.Raise();
        Log.AssertSame(1);
    end;

    [Test]
    [HandlerFunctions('ConfirmInserts')]
    procedure Frame_ConfirmHandler()
    begin
        Start();
        if Confirm('insert?') then;
        Log.AssertSame(1);
    end;

    [ConfirmHandler]
    procedure ConfirmInserts(Question: Text[1024]; var Reply: Boolean)
    begin
        Hook.InsertOtherDirect(500);
        Reply := true;
    end;

    // The shapes below keep main's refusal.

    [Test]
    procedure Keep_DeleteAllRows_AfterWholeWrite()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
        L2: Record "XA NXH Line";
    begin
        StoredRow(S);
        NewLine(L2, 2, 'D2');
        L2.Insert(false);
        L := S;
        L.SetRange("Entry No.", 1, 2);
        L.DeleteAll(true);
        Log.AssertSame(2);
    end;

    [Test]
    procedure Keep_TryFunction()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        NewLine(L, 1, 'D1');
        if TryInsert(L) then;
        Log.AssertSame(2);
    end;

    [TryFunction]
    local procedure TryInsert(var L: Record "XA NXH Line")
    begin
        L.Insert(true);
    end;

    [Test]
    procedure Keep_CopyIntoRecord()
    var
        L: Record "XA NXH Line";
        L2: Record "XA NXH Line";
    begin
        Start();
        NewLine(L, 1, 'D1');
        L2.Copy(L);
        L2.Insert(true);
        Log.AssertSame(2);
    end;

    [Test]
    procedure LoadFields_NeverFetched_Insert()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        L.SetLoadFields(Description);
        NewLine(L, 1, 'D1');
        L.Insert(true);
        Log.AssertSame(2);
    end;

    // The statement runs on the handle an insert already runs on (Rec of OnAfterInsert, handed by var).
    [Test]
    procedure Keep_HandleWithRunningCall()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        NewLine(L, 1, 'SELFDEL');
        L.Insert(true);
        Log.AssertSame(3);
    end;

    [Test]
    procedure Keep_RecordRef()
    var
        RecRef: RecordRef;
    begin
        Start();
        RecRef.Open(Database::"XA NXH Other");
        RecRef.Init();
        RecRef.Field(1).Value := 1;
        RecRef.Insert(true);
        Log.AssertSame(1);
    end;

    // The extension's OnInsert inserts another row of its own table through a local variable (no cell: the inner call and the outer call after it): keeps main's refusal.
    [Test]
    procedure Nested_SameTableInExtensionOnInsert()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        NewLine(L, 1, 'NEST');
        L.Insert(true);
        Log.AssertSame(4);
    end;

    // The nested Insert(true) of the tests below runs inside a trigger of the table whose own statement no call admits (a
    // load list, a Copy into the record, a non-key filter, a whole write before Modify or Rename, a row of a DeleteAll, a
    // field's OnValidate): each keeps main's refusal. The outer statement reads no xRec (Description 'Q...').
    [Test]
    procedure Nested_OuterInsertAfterSetLoadFields()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        L.SetLoadFields(Description);
        NewLine(L, 1, 'QNEST');
        L.Insert(true);
        Log.AssertSame(Log.Count());
    end;

    [Test]
    procedure Nested_OuterInsertAfterCopyIntoRecord()
    var
        L: Record "XA NXH Line";
        L2: Record "XA NXH Line";
    begin
        Start();
        NewLine(L, 1, 'QNEST');
        L2.Copy(L);
        L2.Insert(true);
        Log.AssertSame(Log.Count());
    end;

    [Test]
    procedure Nested_OuterInsertAfterNonKeyFilter()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        L.SetFilter(Description, '<>X');
        NewLine(L, 1, 'QNEST');
        L.Insert(true);
        Log.AssertSame(Log.Count());
    end;

    [Test]
    procedure Nested_OuterModifyAfterWholeWrite()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        S.Description := 'QNESTM';
        L := S;
        L.Modify(true);
        Log.AssertSame(Log.Count());
    end;

    [Test]
    procedure Nested_OuterRenameAfterWholeWrite()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        S.Description := 'QNESTR';
        L := S;
        L.Rename(5);
        Log.AssertSame(Log.Count());
    end;

    [Test]
    procedure Nested_OuterDeleteAfterCopyIntoRecord()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        S.Description := 'QNESTD';
        L.Copy(S);
        L.Delete(true);
        Log.AssertSame(Log.Count());
    end;

    [Test]
    procedure Nested_OuterDeleteAllRow()
    var
        L: Record "XA NXH Line";
        S: Record "XA NXH Line";
    begin
        StoredRow(S);
        S.Description := 'QNESTD';
        S.Modify(false);
        L.DeleteAll(true);
        Log.AssertSame(Log.Count());
    end;

    [Test]
    procedure Nested_OuterFieldOnValidate()
    var
        L: Record "XA NXH Line";
    begin
        Start();
        NewLine(L, 1, 'D1');
        L.Validate(Nest, 'X');
        Log.AssertSame(Log.Count());
    end;
}
