codeunit 56706 "NR7 Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NR7 Help";
        Log: Codeunit "NR7 Log";

    local procedure Check(var R: Record "NR7 Row")
    begin
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
    end;

    local procedure Row(var R: Record "NR7 Row"; K: Code[20])
    begin
        R.Init();
        R."Code" := K;
        R.Name := 'n0';
    end;

    // Another variable inserted row C and deleted it, then the variable inserted row A into the empty table (corpus PR 2170 XRecOwnHistoryStates.al:569).
    [Test]
    procedure Served_InsertAfterOtherRowInsertedAndDeleted()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'C');
        C.Insert();
        C.Delete();
        Row(R, 'A');
        R.Insert();
        Check(R);
        H.Served();
    end;

    // The same, the other variable also modified row C before it deleted it: no cell measures a Modify there.
    [Test]
    procedure Refused_InsertAfterOtherRowModifiedAndDeleted()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'C');
        C.Insert();
        C.Name := 'n1';
        C.Modify();
        C.Delete();
        Row(R, 'A');
        R.Insert();
        Check(R);
        H.Refused();
    end;

    // The variable inserted row C, DeleteAll, then Insert of row A (:643).
    [Test]
    procedure Served_DeleteAllWithRowsThenInsert()
    var
        R: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(R, 'C');
        R.Insert();
        R.DeleteAll();
        Row(R, 'A');
        R.Insert();
        Check(R);
        H.Served();
    end;

    // Rows C and D committed by another variable, DeleteAll, then Insert of row A (:714).
    [Test]
    procedure Served_DeleteAllOfCommittedRowsThenInsert()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'C');
        C.Insert();
        Row(C, 'D');
        C.Insert();
        Commit();
        R.DeleteAll();
        Row(R, 'A');
        R.Insert();
        Check(R);
        H.Served();
    end;

    // A temporary Insert, then an Insert into a database table (:856).
    [Test]
    procedure Served_TemporaryInsertThenDatabaseInsert()
    var
        T: Record "NR7 Row" temporary;
        O: Record "NR7 Other";
    begin
        O.DeleteAll();
        Row(T, 'A');
        T.Insert();
        O.Code := 'O';
        O.Insert();
        Check(T);
        H.Served();
    end;

    // A temporary Insert, then a Modify of a row of a database table: the cells write a new row only.
    [Test]
    procedure Refused_TemporaryInsertThenDatabaseModify()
    var
        T: Record "NR7 Row" temporary;
        O: Record "NR7 Other";
    begin
        O.DeleteAll();
        O.Code := 'O';
        O.Insert();
        Commit();
        Row(T, 'A');
        T.Insert();
        O.Name := 'n1';
        O.Modify();
        Check(T);
        H.Refused();
    end;

    // A temporary Insert, then a Delete of a row of a database table.
    [Test]
    procedure Refused_TemporaryInsertThenDatabaseDelete()
    var
        T: Record "NR7 Row" temporary;
        O: Record "NR7 Other";
    begin
        O.DeleteAll();
        O.Code := 'O';
        O.Insert();
        Commit();
        Row(T, 'A');
        T.Insert();
        O.Delete();
        Check(T);
        H.Refused();
    end;

    // A never read variable over an empty table (corpus PR 1870 XRecRouteMatrixFieldKindsCallersStates.al:556).
    [Test]
    procedure Served_FreshOverEmptyTable()
    var
        R: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(R, 'A');
        Check(R);
        H.Served();
    end;

    // A never read variable over a table that holds row C (corpus PR 2170 :1196).
    [Test]
    procedure Served_FreshOverOtherRow()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'C');
        C.Insert();
        Row(R, 'A');
        Check(R);
        H.Served();
    end;

    // A never read variable over a table that holds a row at its key (:1264).
    [Test]
    procedure Served_FreshOverRowAtItsKey()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'A');
        C.Name := 'n9';
        C.Insert();
        Row(R, 'A');
        Check(R);
        H.Served();
    end;

    // The table holds two rows: no cell holds two.
    [Test]
    procedure Refused_FreshOverTwoRows()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'C');
        C.Insert();
        Row(C, 'D');
        C.Insert();
        Row(R, 'A');
        Check(R);
        H.Refused();
    end;

    // The row was committed before the test's transaction wrote to the table: the cells' row is the transaction's own.
    [Test]
    procedure Refused_FreshOverCommittedRow()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'C');
        C.Insert();
        Commit();
        Row(R, 'A');
        Check(R);
        H.Refused();
    end;

    // The row of the table was modified after its Insert: no cell does.
    [Test]
    procedure Refused_FreshOverModifiedRow()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'C');
        C.Insert();
        C.Name := 'n1';
        C.Modify();
        Row(R, 'A');
        Check(R);
        H.Refused();
    end;

    // A never read database variable with only its key assigned, over a row at its key, the base field (no cell: the key-only
    // cells of corpus PR 2196 :447 validate the extension field without trigger).
    [Test]
    procedure Refused_FreshKeyOnlyOverRowBaseField()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'A');
        C.Insert();
        R."Code" := 'A';
        Log.Reset('');
        R.Validate(Plain, 'p1');
        H.Refused();
    end;

    // The same for the extension field with an OnValidate trigger.
    [Test]
    procedure Refused_FreshKeyOnlyOverRowExtTrigField()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'A');
        C.Insert();
        R."Code" := 'A';
        Log.Reset('');
        R.Validate("Ext Trig", 't1');
        H.Refused();
    end;

    local procedure CheckKey(var R: Record "NR7 Row")
    begin
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
    end;

    // A never read database variable with only its key assigned, over an empty table (corpus PR 2196 XRecFreshTableStates.al:253).
    [Test]
    procedure Served_FreshKeyOnlyOverEmptyTable()
    var
        R: Record "NR7 Row";
    begin
        R.DeleteAll();
        R."Code" := 'A';
        CheckKey(R);
        H.ServedKey();
    end;

    // Key only, over a row at its key with other values (:447).
    [Test]
    procedure Served_FreshKeyOnlyOverRowAtItsKey()
    var
        R: Record "NR7 Row";
        C: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(C, 'A');
        C.Insert();
        R."Code" := 'A';
        CheckKey(R);
        H.ServedKey();
    end;

    // The row at its key was inserted by the variable itself passed by value (:497).
    [Test]
    procedure Served_FreshOverRowOfByValueInsert()
    var
        R: Record "NR7 Row";
    begin
        R.DeleteAll();
        H.InsertByValue(R, 'A');
        Row(R, 'A');
        Check(R);
        H.Served();
    end;

    // A temporary variable over an empty table (:589).
    [Test]
    procedure Served_TempFreshOverEmptyTable()
    var
        T: Record "NR7 Row" temporary;
    begin
        Row(T, 'A');
        Check(T);
        H.Served();
    end;

    // A temporary variable, key only (:631).
    [Test]
    procedure Served_TempFreshKeyOnly()
    var
        T: Record "NR7 Row" temporary;
    begin
        T."Code" := 'A';
        CheckKey(T);
        H.ServedKey();
    end;

    // Another temporary variable of the table holds a row at the key (:673).
    [Test]
    procedure Served_TempFreshOtherTempVariableHoldsRow()
    var
        T: Record "NR7 Row" temporary;
        C: Record "NR7 Row" temporary;
    begin
        Row(C, 'A');
        C.Name := 'n9';
        C.Insert();
        Row(T, 'A');
        Check(T);
        H.Served();
    end;

    // The database table holds a row at the key (:769).
    [Test]
    procedure Served_TempFreshDatabaseHoldsRow()
    var
        T: Record "NR7 Row" temporary;
        C: Record "NR7 Row";
    begin
        C.DeleteAll();
        Row(C, 'A');
        C.Name := 'n9';
        C.Insert();
        Row(T, 'A');
        Check(T);
        H.Served();
    end;

    // The variable passed by value to a procedure that inserts a row at its key (:869).
    [Test]
    procedure Served_TempFreshByValueInsert()
    var
        T: Record "NR7 Row" temporary;
        D: Record "NR7 Row";
    begin
        D.DeleteAll();
        H.InsertByValue(T, 'A');
        Row(T, 'A');
        Check(T);
        H.Served();
    end;

    // The same, key only (:913).
    [Test]
    procedure Served_TempFreshByValueInsertKeyOnly()
    var
        T: Record "NR7 Row" temporary;
        D: Record "NR7 Row";
    begin
        D.DeleteAll();
        H.InsertByValue(T, 'A');
        T."Code" := 'A';
        CheckKey(T);
        H.ServedKey();
    end;

    // The field of the extension with an OnValidate trigger (:609).
    [Test]
    procedure Served_TempFreshExtTrigField()
    var
        T: Record "NR7 Row" temporary;
    begin
        Row(T, 'A');
        T.Name := 'mid';
        Log.Reset('');
        T.Validate("Ext Trig", 't1');
        H.Served();
    end;

    // The same variable inserted row C and was re-filled with key A (:957).
    [Test]
    procedure Served_TempSameVariableInsertedOtherRow()
    var
        T: Record "NR7 Row" temporary;
    begin
        Row(T, 'C');
        T.Insert();
        Row(T, 'A');
        Check(T);
        H.Served();
    end;

    // The same, re-filled with its key alone: the buffer keeps the values of row C (:1003).
    [Test]
    procedure Served_TempSameVariableInsertedOtherRowKeyOnly()
    var
        T: Record "NR7 Row" temporary;
    begin
        Row(T, 'C');
        T.Insert();
        T."Code" := 'A';
        CheckKey(T);
        H.ServedRefilledKey();
    end;

    // The same with a database variable: no cell measures it.
    [Test]
    procedure Refused_DatabaseSameVariableInsertedOtherRow()
    var
        R: Record "NR7 Row";
    begin
        R.DeleteAll();
        Row(R, 'C');
        R.Insert();
        Row(R, 'A');
        Check(R);
        H.Refused();
    end;

    // A base field of a temporary never-read variable: the cells validate the extension fields only.
    [Test]
    procedure Refused_TempFreshBaseField()
    var
        T: Record "NR7 Row" temporary;
    begin
        Row(T, 'A');
        T.Name := 'mid';
        Log.Reset('');
        T.Validate(Plain, 'p1');
        H.Refused();
    end;

    // The temporary variable inserted row C, modified it and was re-filled with key A: the cells do not modify.
    [Test]
    procedure Refused_TempInsertedModifiedThenRefilled()
    var
        T: Record "NR7 Row" temporary;
    begin
        Row(T, 'C');
        T.Insert();
        T.Name := 'n1';
        T.Modify();
        Row(T, 'A');
        Check(T);
        H.Refused();
    end;

    // The temporary variable inserted row C, another variable of the temporary table inserted a row too, then re-fill: a state of another variable.
    [Test]
    procedure Refused_TempFreshAfterFindOfOwnRow()
    var
        T: Record "NR7 Row" temporary;
    begin
        Row(T, 'C');
        T.Insert();
        T.FindFirst();
        Row(T, 'A');
        Check(T);
        H.Refused();
    end;
}
