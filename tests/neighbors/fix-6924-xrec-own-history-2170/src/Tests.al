codeunit 56506 "NR6 Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NR6 Help";
        Log: Codeunit "NR6 Log";

    local procedure Check(var R: Record "NR6 Row")
    begin
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
    end;

    // The states of corpus PR 2170 (XRecOwnHistoryStates.al): served.

    // :275 an Insert into another table after the Insert.
    [Test]
    procedure Served_OtherTableInsert()
    var
        R: Record "NR6 Row";
        O: Record "NR6 Other";
    begin
        H.Clean();
        H.Put(R, 'A');
        O.Code := 'O1';
        O.Insert();
        Check(R);
        H.Served();
    end;

    // :346 a Modify of a row of another table after the Insert.
    [Test]
    procedure Served_OtherTableModify()
    var
        R: Record "NR6 Row";
        O: Record "NR6 Other";
    begin
        H.Clean();
        O.Code := 'O1';
        O.Insert();
        H.Put(R, 'A');
        O.Note := 'n';
        O.Modify();
        Check(R);
        H.Served();
    end;

    // :423 the table held a row another variable inserted and committed.
    [Test]
    procedure Served_AfterRowOfOtherVariableCommitted()
    var
        R: Record "NR6 Row";
        C: Record "NR6 Row";
    begin
        H.Clean();
        H.Put(C, 'C');
        Commit();
        H.Put(R, 'A');
        Check(R);
        H.Served();
    end;

    // :497 the same, not committed.
    [Test]
    procedure Served_AfterRowOfOtherVariableUncommitted()
    var
        R: Record "NR6 Row";
        C: Record "NR6 Row";
    begin
        H.Clean();
        H.Put(C, 'C');
        H.Put(R, 'A');
        Check(R);
        H.Served();
    end;

    // :994 a temporary table: a row inserted and deleted, then the Insert.
    [Test]
    procedure Served_TemporaryAfterRowDeleted()
    var
        T: Record "NR6 Row" temporary;
    begin
        H.Put(T, 'C');
        T.Delete();
        H.Put(T, 'A');
        Check(T);
        H.Served();
    end;

    // :1062 a temporary table: DeleteAll of rows, then the Insert.
    [Test]
    procedure Served_TemporaryAfterDeleteAll()
    var
        T: Record "NR6 Row" temporary;
    begin
        H.Put(T, 'C');
        T.DeleteAll();
        H.Put(T, 'A');
        Check(T);
        H.Served();
    end;

    // Neighbors no cell measures: refused as on main.

    // A Commit between the Insert and the Validate (stated as not measured in the probe's header).
    [Test]
    procedure Refused_CommitBetweenInsertAndValidate()
    var
        R: Record "NR6 Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        Commit();
        Check(R);
        H.Refused();
    end;

    // A Modify of the record itself before the Validate (the same).
    [Test]
    procedure Refused_ModifyOfTheRecordBeforeValidate()
    var
        R: Record "NR6 Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        R.Plain := 'p';
        R.Modify();
        Check(R);
        H.Refused();
    end;

    // The cells write another table by Insert and Modify only: other kinds are no cell.
    [Test]
    procedure Refused_OtherTableDeleteAfterInsert()
    var
        R: Record "NR6 Row";
        O: Record "NR6 Other";
    begin
        H.Clean();
        O.Code := 'O1';
        O.Insert();
        H.Put(R, 'A');
        O.Delete();
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_OtherTableModifyAllAfterInsert()
    var
        R: Record "NR6 Row";
        O: Record "NR6 Other";
    begin
        H.Clean();
        O.Code := 'O1';
        O.Insert();
        H.Put(R, 'A');
        O.ModifyAll(Note, 'n');
        Check(R);
        H.Refused();
    end;

    // The write of another table through a RecordRef.
    [Test]
    procedure Refused_OtherTableInsertThroughRecordRef()
    var
        R: Record "NR6 Row";
        Ref: RecordRef;
    begin
        H.Clean();
        H.Put(R, 'A');
        Ref.Open(Database::"NR6 Other");
        Ref.Field(1).Value := 'O1';
        Ref.Insert();
        Check(R);
        H.Refused();
    end;

    // Another row of the variable's own table after the Insert: no cell.
    [Test]
    procedure Refused_OtherRowOfOwnTableInsertedAfter()
    var
        R: Record "NR6 Row";
        C: Record "NR6 Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        H.Put(C, 'C');
        Check(R);
        H.Refused();
    end;

    // The table held the variable's own row (a second Insert of the variable): no cell.
    [Test]
    procedure Refused_SecondInsertOfTheVariableDatabase()
    var
        R: Record "NR6 Row";
    begin
        H.Clean();
        H.Put(R, 'A');
        H.Put(R, 'B');
        Check(R);
        H.Refused();
    end;

    // Rows of another variable, and the variable wrote before its Insert (Insert, Delete, Insert again): no cell.
    [Test]
    procedure Refused_RowsOfOthersAndTheVariableWroteBefore()
    var
        R: Record "NR6 Row";
        C: Record "NR6 Row";
    begin
        H.Clean();
        H.Put(C, 'C');
        H.Put(R, 'A');
        R.Delete();
        H.Put(R, 'A');
        Check(R);
        H.Refused();
    end;

    // A temporary table that holds a row at the Insert: no cell.
    [Test]
    procedure Refused_TemporaryTableHoldsRowAtInsert()
    var
        T: Record "NR6 Row" temporary;
    begin
        H.Put(T, 'C');
        H.Put(T, 'A');
        Check(T);
        H.Refused();
    end;
}
