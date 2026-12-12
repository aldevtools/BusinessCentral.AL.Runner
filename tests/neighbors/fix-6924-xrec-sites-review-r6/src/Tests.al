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
}
