// Neighbors of the two shapes `xrec-one-per-operation` serves (al-vm records/xrec_operation.rs): (1) RecordRef.GetTable of a
// Variant holding the xRec of a table extension's Insert(true)/Delete(true) trigger, (2) a table procedure in the statement
// right after a Rename statement of the test method. Expected values: the served shapes as corpus PR 1864 measures them
// (XRecWholeTests.al Row_Fresh_InsertTrue, Row_Fresh_DeleteTrue, Row_Get_Rename, Row_Mutate_TableProcInRename); every other
// shape asserts main's result.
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

    // Neighbor: the xRec kept in a Variant and read after the Insert ended -> main.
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

    // Served shape (2): the table procedure in the statement right after the Rename.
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

    // Neighbor: a second call after the served one -> main's blank xRec.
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
        Check('P.X x=A/N;P.X x=/');
    end;

    // Neighbor: a field assignment between -> main's blank xRec.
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
        Check('P.X x=/');
    end;

    // Neighbor: a record method between -> main's blank xRec.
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
        Check('P.X x=/');
    end;

    // Neighbor: the procedure in an if statement after the Rename -> main's blank xRec.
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
        Check('P.X x=/');
    end;

    // Neighbor: the Rename in a then branch, the procedure in the else branch of the next round -> main's blank xRec.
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
        Check('P.X x=/');
    end;

    // Neighbor: the Rename and the call in a procedure without the Test attribute -> main's blank xRec.
    [Test]
    procedure Rename_InHelper_ThenProc()
    begin
        Start();
        Seed('A');
        RenameThenRead();
        Check('P.X x=/');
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
}
