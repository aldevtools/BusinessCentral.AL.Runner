codeunit 56456 "NR5 Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NR5 Help";
        Log: Codeunit "NR5 Log";

    local procedure Check(var R: Record "NR5 Row")
    begin
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Plain", 'e1');
    end;

    // The measured cell: the variable inserted into a table that held no row (corpus PR 1870 XRecRouteMatrixFieldKindsCallersStates.al:314).
    [Test]
    procedure Served_InsertIntoEmptyTable()
    var
        R: Record "NR5 Row";
    begin
        H.Stored(R);
        Check(R);
        H.Served();
    end;

    // The same on a temporary table (:592).
    [Test]
    procedure Served_TemporaryInsert()
    var
        T: Record "NR5 Row" temporary;
    begin
        T.Init();
        T."Code" := 'A';
        T.Name := 'n0';
        T.Insert();
        Check(T);
        H.Served();
    end;

    local procedure InsertByVar(var R: Record "NR5 Row")
    begin
        H.Stored(R);
    end;

    // A var parameter is the variable itself: served like the direct Insert.
    [Test]
    procedure Served_VarParameterInsert()
    var
        R: Record "NR5 Row";
    begin
        InsertByVar(R);
        Check(R);
        H.Served();
    end;

    [Test]
    procedure Refused_OtherRenamesTheRow()
    var
        R: Record "NR5 Row";
        O: Record "NR5 Row";
    begin
        H.Stored(R);
        O.Get('A');
        O.Rename('D');
        R.Code := 'A';
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_OtherModifiesTheRow()
    var
        R: Record "NR5 Row";
        O: Record "NR5 Row";
    begin
        H.Stored(R);
        O.Get('A');
        O.Name := 'other';
        O.Modify();
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_OtherDeletesTheRow()
    var
        R: Record "NR5 Row";
        O: Record "NR5 Row";
    begin
        H.Stored(R);
        O.Get('A');
        O.Delete();
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_OtherInsertsAnotherRow()
    var
        R: Record "NR5 Row";
        O: Record "NR5 Row";
    begin
        H.Stored(R);
        O.Code := 'B';
        O.Insert();
        Check(R);
        H.Refused();
    end;

    // The table held a committed row of another variable when the variable inserted: corpus PR 2170 :423, served.
    [Test]
    procedure Served_InsertIntoTableWithARowOfAnotherVariable()
    var
        R: Record "NR5 Row";
        O: Record "NR5 Row";
    begin
        O.DeleteAll();
        O.Code := 'C';
        O.Insert();
        Commit();
        R.Code := 'A';
        R.Name := 'n0';
        R.Insert();
        Check(R);
        H.Served();
    end;

    [Test]
    procedure Refused_InsertTrueWhoseTriggerWritesAnotherRow()
    var
        R: Record "NR5 Row";
    begin
        R.DeleteAll();
        Log.Reset('insert-writes-row');
        R.Code := 'A';
        R.Name := 'n0';
        R.Insert(true);
        Check(R);
        H.Refused();
    end;

    // An Insert into another table after the Insert: corpus PR 2170 :275, served.
    [Test]
    procedure Served_InsertThenInsertIntoAnotherTable()
    var
        R: Record "NR5 Row";
        O: Record "NR5 Other";
    begin
        H.Stored(R);
        O.Code := 'X';
        O.Insert();
        Check(R);
        H.Served();
    end;

    [Test]
    procedure Refused_InsertThenCommit()
    var
        R: Record "NR5 Row";
    begin
        H.Stored(R);
        Commit();
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_CopyOfTheVariable()
    var
        R: Record "NR5 Row";
        R2: Record "NR5 Row";
    begin
        H.Stored(R);
        R2 := R;
        Check(R2);
        H.Refused();
    end;

    [Test]
    procedure Refused_RecordRefCopyThroughFieldRef()
    var
        R: Record "NR5 Row";
        RR: RecordRef;
    begin
        H.Stored(R);
        R.Name := 'mid';
        Log.Reset('');
        RR.GetTable(R);
        RR.Field(R.FieldNo("Ext Plain")).Validate('e1');
        H.Refused();
    end;

    // Insert plus one more write of the variable itself: the rows dropped from this PR keep main's result.
    [Test]
    procedure Refused_InsertThenRename()
    var
        R: Record "NR5 Row";
    begin
        H.Stored(R);
        R.Rename('Z');
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_InsertThenTwoRenames()
    var
        R: Record "NR5 Row";
    begin
        H.Stored(R);
        R.Rename('Y');
        R.Rename('Z');
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_InsertThenModify()
    var
        R: Record "NR5 Row";
    begin
        H.Stored(R);
        R.Name := 'm1';
        R.Modify();
        Check(R);
        H.Refused();
    end;

    [Test]
    procedure Refused_Temporary_InsertThenRename()
    var
        T: Record "NR5 Row" temporary;
    begin
        T.Code := 'A';
        T.Name := 'n0';
        T.Insert();
        T.Rename('Z');
        Check(T);
        H.Refused();
    end;

    [Test]
    procedure Refused_Temporary_InsertThenModify()
    var
        T: Record "NR5 Row" temporary;
    begin
        T.Code := 'A';
        T.Name := 'n0';
        T.Insert();
        T.Name := 'm1';
        T.Modify();
        Check(T);
        H.Refused();
    end;

    // A twin made by Copy(T, true) shares the temporary table: its write ends the history of T.
    [Test]
    procedure Refused_Temporary_TwinModifies()
    var
        T: Record "NR5 Row" temporary;
        T2: Record "NR5 Row" temporary;
    begin
        T.Code := 'A';
        T.Name := 'n0';
        T.Insert();
        T2.Copy(T, true);
        T2.Get('A');
        T2.Name := 'other';
        T2.Modify();
        Check(T);
        H.Refused();
    end;

    [Test]
    procedure Refused_Temporary_FailedModifyThenValidate()
    var
        T: Record "NR5 Row" temporary;
    begin
        T.Code := 'A';
        T.Name := 'n0';
        T.Insert();
        T.Code := 'Q';
        if T.Modify() then;
        T.Code := 'A';
        Check(T);
        H.Refused();
    end;

    // A value parameter is a copy: the caller has no history of the callee Insert; it is the never read variable of the Fresh cell (:556).
    local procedure InsertByValue(R: Record "NR5 Row")
    begin
        R.DeleteAll();
        R.Code := 'A';
        R.Name := 'n0';
        R.Insert();
    end;

    [Test]
    procedure Served_FreshAfterValueParameterInsert()
    var
        R: Record "NR5 Row";
    begin
        InsertByValue(R);
        R.Code := 'A';
        Check(R);
        H.Served();
    end;
}
