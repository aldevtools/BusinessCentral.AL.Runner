// Neighbors of the two shapes `xrec-one-per-operation` serves (al-vm records/xrec_operation.rs): (1) RecordRef.GetTable of a
// Variant holding the xRec of a table extension's Insert(true)/Delete(true) trigger, also kept and read later, (2) a table
// procedure called on a record variable after its Rename in the test method. Expected values: the served shapes as corpus PRs
// 1864 (XRecWholeTests.al) and 1876 (XRecGapsTests.al) measure them; every other shape asserts main's result.
codeunit 51903 "NXA Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NXA Log";

    local procedure Start()
    var
        R: Record "NXA Row";
    begin
        R.DeleteAll(false);
        Log.Reset();
    end;

    local procedure Seed(CodeValue: Code[10])
    var
        R: Record "NXA Row";
    begin
        R.Code := CodeValue;
        R.Name := 'N';
        R.Insert(false);
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Text() <> Expected then
            Error('got %1, expected %2', Log.Text(), Expected);
    end;

    // Served shape (1): Insert(true), no filters.
    [Test]
    procedure GetTable_InsertTrue()
    var
        R: Record "NXA Row";
    begin
        Start();
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Check('E.BI n=51900 x=A/N');
    end;

    // Served shape (1): Delete(true), no filters.
    [Test]
    procedure GetTable_DeleteTrue()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        Log.Reset();
        R.Delete(true);
        Check('E.BD n=51900 x=A/N');
    end;

    // Served shape (1): a SetRange with both ends in filter group 0 before the Insert.
    [Test]
    procedure GetTable_InsertTrue_SetRange()
    var
        R: Record "NXA Row";
    begin
        Start();
        R.SetRange(Code, 'A', 'Z');
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Check('E.BI n=51900 x=A/N');
    end;

    // Neighbor: a filter form 1864 does not measure -> main.
    [Test]
    procedure GetTable_InsertTrue_SetFilterNotEqual()
    var
        R: Record "NXA Row";
    begin
        Start();
        R.SetFilter(Code, '<>X');
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Check('E.BI n=51900 x=A/N');
    end;

    // Neighbor: descending order -> main.
    [Test]
    procedure GetTable_InsertTrue_Descending()
    var
        R: Record "NXA Row";
    begin
        Start();
        R.Ascending(false);
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Check('E.BI n=51900 x=A/N');
    end;

    // Neighbor: Modify(true) (no insert or delete trigger) -> main.
    [Test]
    procedure GetTable_ModifyTrue()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Name := 'M';
        Log.Reset();
        R.Modify(true);
        Check('E.BM n=51900 x=A/M');
    end;

    // New refusal: a RecordRef method 1864 does not run on the served RecordRef.
    [Test]
    procedure GetTable_InsertTrue_GetFilters()
    var
        R: Record "NXA Row";
    begin
        Start();
        Log.SetMode('filters');
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Check('E.BI f=');
    end;

    // Served shape (1): the xRec kept in a Variant and read after the Insert ended (corpus PR 1876 Kept_Insert_AtEBI, END).
    [Test]
    procedure GetTable_AfterInsertEnded()
    var
        R: Record "NXA Row";
    begin
        Start();
        Log.SetMode('keep');
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Log.AddKept('K');
        Check('K n=51900 x=A/N');
    end;

    // Served shape (2): the table procedure after the Rename.
    [Test]
    procedure Rename_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Served shape (2): a table procedure of OnRename assigned xRec (1864 Row_Mutate_TableProcInRename).
    [Test]
    procedure Rename_TriggerProcMutates_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        Log.SetMode('mutate');
        R.Rename('K9');
        R.ReadX();
        Check('P.X x=A/PM');
    end;

    // Served shape (2): a second call keeps the Rename's xRec (corpus PR 1876 RenameWrite_Row_NoWrite).
    [Test]
    procedure Rename_ThenProcTwice()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.ReadX();
        R.ReadX();
        Check('P.X x=A/N;P.X x=A/N');
    end;

    // Served shape (2): a field assignment between (corpus PR 1876 RenameRest_FieldAssignment).
    [Test]
    procedure Rename_FieldAssign_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.Name := 'Z';
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Served shape (2): Find between (corpus PR 1876 RenameRest_FindSame).
    [Test]
    procedure Rename_Find_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.Find('=');
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Served shape (2): the procedure in an if statement after the Rename (corpus PR 1876 RenameRest_IfBranch).
    [Test]
    procedure Rename_ThenIfProc()
    var
        R: Record "NXA Row";
        Go: Boolean;
    begin
        Start();
        Seed('A');
        R.Get('A');
        Go := true;
        R.Rename('K9');
        if Go then
            R.ReadX();
        Check('P.X x=A/N');
    end;

    // Served shape (2): the Rename in a then branch, the procedure in the else branch of the next round: a later statement of
    // the same call (corpus PR 1876 RenameRest_OtherStatement, RenameRest_IfBranch).
    [Test]
    procedure Rename_LoopThenElse()
    var
        R: Record "NXA Row";
        I: Integer;
    begin
        Start();
        Seed('A');
        R.Get('A');
        for I := 1 to 2 do
            if I = 1 then
                R.Rename('K9')
            else
                R.ReadX();
        Check('P.X x=A/N');
    end;

    // The Rename and the call in a procedure without the Test attribute: the variable keeps the Rename's xRec (corpus PR 1876
    // RenameMore_Row_RenameInLocalProc).
    [Test]
    procedure Rename_InHelper_ThenProc()
    begin
        Start();
        Seed('A');
        RenameThenRead();
        Check('P.X x=A/N');
    end;

    local procedure RenameThenRead()
    var
        R: Record "NXA Row";
    begin
        R.Get('A');
        R.Rename('K9');
        R.ReadX();
    end;

    // Neighbor: the next statement calls the procedure on another variable -> main's blank xRec.
    [Test]
    procedure Rename_ThenOtherVarProc()
    var
        R: Record "NXA Row";
        O: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Seed('B');
        R.Get('A');
        O.Get('B');
        R.Rename('K9');
        O.ReadX();
        Check('P.X x=/');
    end;

    // Served shape (1): an xRec kept at Insert(true) of A, read in Insert(true) of B (corpus PR 1876 Kept_Insert_ThenInsertTrue).
    [Test]
    procedure Kept_FromInsertA_ReadInInsertB()
    var
        R: Record "NXA Row";
    begin
        Start();
        Log.SetMode('keep');
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Log.SetMode('');
        Log.Reset();
        R.Code := 'B';
        R.Name := 'M';
        R.Insert(true);
        Log.AddKept('K');
        Check('E.BI n=51900 x=B/M;K n=51900 x=A/N');
    end;

    // Served shape (1): an xRec kept at Insert(true), read after a Delete(true) of another row (corpus PR 1876
    // Kept_Insert_ThenDeleteTrue).
    [Test]
    procedure Kept_ReadAfterLaterDelete()
    var
        R: Record "NXA Row";
        O: Record "NXA Row";
    begin
        Start();
        Seed('B');
        Log.SetMode('keep');
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Log.SetMode('');
        O.Get('B');
        O.Delete(true);
        Log.Reset();
        Log.AddKept('K');
        Check('K n=51900 x=A/N');
    end;

    // Served shape (2): the table's own OnRename writes xRec directly (corpus PR 1876 RenameWrite_Row_TriggerDirect).
    [Test]
    procedure Rename_TriggerWritesXRec_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        Log.SetMode('direct');
        R.Rename('K9');
        R.ReadX();
        Check('P.X x=A/TD');
    end;

    // Served shape (2): a table with no OnRename, no extension and no subscriber (corpus PR 1876
    // RenameLayout_Row_TrigNo_ExtNo_SubsNo).
    [Test]
    procedure Rename_PlainTable_ThenProc()
    var
        P: Record "NXA Plain";
    begin
        Start();
        P.DeleteAll(false);
        P.Code := 'A';
        P.Name := 'N';
        P.Insert(false);
        P.Rename('K9');
        P.ReadX();
        Check('P.X x=A/N');
    end;

    // Served shape (2): Modify(true) between (corpus PR 1876 RenameRest_Triggers_ModifyTrue).
    [Test]
    procedure Rename_ModifyTrue_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.Name := 'Z';
        R.Modify(true);
        Log.Reset();
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Served shape (2): Clear between (corpus PR 1876 RenameRest_ClearRec).
    [Test]
    procedure Rename_Clear_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        Clear(R);
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Reset between: the variable keeps the Rename's xRec (corpus PR 1876 RenameMore_Row_Reset).
    [Test]
    procedure Rename_Reset_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.Reset();
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Another record assigned into the variable: it keeps the Rename's xRec (corpus PR 1876 RenameMore_Row_AssignFromOther).
    [Test]
    procedure Rename_AssignInto_ThenProc()
    var
        R: Record "NXA Row";
        O: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Seed('B');
        R.Get('A');
        O.Get('B');
        R.Rename('K9');
        R := O;
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Copy from another record into the variable: it keeps the Rename's xRec (corpus PR 1876 RenameMore_Row_CopyFromOther).
    [Test]
    procedure Rename_CopyInto_ThenProc()
    var
        R: Record "NXA Row";
        O: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Seed('B');
        R.Get('A');
        O.Get('B');
        R.Rename('K9');
        R.Copy(O);
        R.ReadX();
        Check('P.X x=A/N');
    end;

    // Main's blank xRec, as BC: the record assigned to another variable; that variable's call (corpus PR 1876
    // RenameRest_AssignToOther).
    [Test]
    procedure Rename_AssignToOther_ThenProc()
    var
        R: Record "NXA Row";
        O: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        O := R;
        O.ReadX();
        Check('P.X x=/');
    end;

    // A served call writes its xRec; the call after it reads the write (corpus PR 1876 RenameMore_Row_ProcWritesXRec).
    [Test]
    procedure Rename_ProcWritesXRec_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.MutX();
        R.ReadX();
        Check('P.X x=A/PM');
    end;

    // The renamed record passed by var to a helper that calls the procedure: the callee reads the Rename's xRec (corpus PR 1876
    // RenameMore_Row_LocalProcByVar).
    [Test]
    procedure Rename_ThenHelperCallsProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        CallReadX(R);
        Check('P.X x=A/N');
    end;

    local procedure CallReadX(var R: Record "NXA Row")
    begin
        R.ReadX();
    end;

    // Neighbor: a served call sets a filter on its xRec (not measured) -> the later call gets main's blank xRec.
    [Test]
    procedure Rename_ProcFiltersXRec_ThenProc()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        R.Get('A');
        R.Rename('K9');
        R.FiltX();
        R.ReadX();
        Check('P.X x=/');
    end;

    // Neighbor: two renamed variables: each keeps its own Rename's xRec (one slot per variable).
    [Test]
    procedure Rename_TwoVariables_EachProc()
    var
        R: Record "NXA Row";
        O: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Seed('B');
        R.Get('A');
        O.Get('B');
        R.Rename('K9');
        O.Rename('K8');
        R.ReadX();
        O.ReadX();
        Check('P.X x=A/N;P.X x=B/N');
    end;

    // Neighbor: RecordRef.Rename (not a Rename of the record variable) -> main's blank xRec on the variable that took it.
    [Test]
    procedure Rename_RecordRef_ThenSetTableProc()
    var
        R: Record "NXA Row";
        RR: RecordRef;
    begin
        Start();
        Seed('A');
        R.Get('A');
        RR.GetTable(R);
        RR.Rename('K9');
        RR.SetTable(R);
        R.ReadX();
        Check('P.X x=/');
    end;

    // The tests below set the session's DeleteAll(true) flag (xrec_operation.rs): they run last.

    // Neighbor: the rows of DeleteAll(true) (1864 has no DeleteAll(true) cell) -> main.
    [Test]
    procedure GetTable_DeleteAllTrue()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Seed('B');
        R.DeleteAll(true);
        Check('E.BD n=51900 x=A/N;E.BD n=51900 x=B/N');
    end;

    // Neighbor: the rows of DeleteAll(true) under a SetRange -> main.
    [Test]
    procedure GetTable_DeleteAllTrue_SetRange()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Seed('B');
        R.SetRange(Code, 'A', 'B');
        R.DeleteAll(true);
        Check('E.BD n=51900 x=A/N;E.BD n=51900 x=B/N');
    end;

    // Refused (new mark): an xRec kept at a DeleteAll(true) row, read after the DeleteAll; neither 1864 nor 1876 has a
    // DeleteAll(true) cell -> main's refusal.
    [Test]
    procedure Kept_DeleteAllRow_ReadAfter()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Log.SetMode('keep');
        R.DeleteAll(true);
        Log.AddKept('K');
        Check('K n=51900 x=A/N');
    end;

    // Refused (reader of the new mark): after a DeleteAll(true) row's served xRec, an Insert(true)'s GetTable -> main's refusal.
    [Test]
    procedure GetTable_InsertTrue_AfterDeleteAllTrue()
    var
        R: Record "NXA Row";
    begin
        Start();
        Seed('A');
        Log.SetMode('keep');
        R.DeleteAll(true);
        Log.SetMode('');
        Log.Reset();
        R.Code := 'B';
        R.Name := 'N';
        R.Insert(true);
        Check('E.BI n=51900 x=B/N');
    end;

    // Refused (reader of the new mark, next test): the DeleteAll(true) flag holds for the rest of the session, so an
    // Insert(true)'s GetTable in a later test of the codeunit keeps main's refusal. The DeleteAll tests run last for that.
    [Test]
    procedure GetTable_InsertTrue_NextTestAfterDeleteAll()
    var
        R: Record "NXA Row";
    begin
        Start();
        R.Code := 'A';
        R.Name := 'N';
        R.Insert(true);
        Check('E.BI n=51900 x=A/N');
    end;
}
