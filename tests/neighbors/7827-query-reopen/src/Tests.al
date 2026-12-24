// Neighbors of a second Query.Open while rows are left (al-runner issue 7827). Served_: a chain of steps the corpus pins
// (codeunit "QRY Reopen Rows Left Tests"). Kept_: one fact the corpus does not measure; head refuses the second Open as main does.
codeunit 50100 "NRO Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        G: Query "NRO Rows";
        [SecurityFiltering(SecurityFilter::Filtered)]
        D: Query "NRO Rows";

    local procedure Seed()
    var
        R: Record "NRO Row";
        O: Record "NRO Other";
        E: Record "NRO Extended";
        I: Integer;
    begin
        R.DeleteAll();
        O.DeleteAll();
        E.DeleteAll();
        for I := 1 to 3 do begin
            R.Id := I;
            R.Grp := 'A';
            if I = 3 then
                R.Grp := 'B';
            R.Txt := 'T' + Format(I);
            R.Amt := I + 0.5;
            R.Flag := I = 1;
            R.Num := I * 10;
            R.Insert();
            O.Id := I;
            O.RowId := I;
            O.Insert();
            E.Id := I;
            E.Insert();
        end;
    end;

    local procedure Rows(var Q: Query "NRO Rows"; Want: Text)
    var
        Got: Text;
    begin
        while Q.Read() do
            Got += Format(Q.Id) + ',';
        if Got <> Want then
            Error('rows %1, want %2', Got, Want);
    end;

    local procedure Expect(Got: Integer; Want: Integer)
    begin
        if Got <> Want then
            Error('%1, want %2', Got, Want);
    end;

    local procedure OpenIn(var Q: Query "NRO Rows")
    begin
        Q.Open();
    end;

    [TryFunction]
    local procedure TryOpen(var Q: Query "NRO Rows")
    begin
        Q.Open();
    end;

    [Test]
    procedure Served_Statement()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_ResultUsed()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        if not Q.Open() then Error('open');
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_InATryFunction()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        if not TryOpen(Q) then Error('open');
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_ThroughAVarParameter()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        OpenIn(Q);
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_Global()
    begin
        Seed();
        Clear(G);
        G.Open();
        G.Read();
        G.Open();
        Rows(G, '1,2,3,');
    end;

    [Test]
    procedure Served_SingleInstanceGlobal()
    var
        Holder: Codeunit "NRO Holder";
    begin
        Seed();
        Expect(Holder.OpenAndReadOne(), 1);
        Expect(Holder.OpenAndReadOne(), 1);
    end;

    [Test]
    procedure Served_InASubscriber()
    var
        Holder: Codeunit "NRO Holder";
        Publisher: Codeunit "NRO Publisher";
    begin
        Seed();
        Holder.OpenAndReadOne();
        Publisher.Raise();
        Expect(Holder.OpenAndReadOne(), 1);
    end;

    [Test]
    procedure Served_TwoRowsRead()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_ReadOpenReadOpen()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_ReadToTheEndThenOpen()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,3,');
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_GettersBetween()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        if Q.GetFilters() + Q.ColumnName(Id) <> 'Id' then Error('names');
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_ClearAfter()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Clear(Q);
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_CloseAfter()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Q.Close();
        Rows(Q, '');
    end;

    [Test]
    procedure Served_TopNumberOfRowsAfter()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Q.TopNumberOfRows(1);
        Q.Open();
        Rows(Q, '1,');
    end;

    [Test]
    procedure Served_SetRangeAfter()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Q.SetRange(Grp, 'B');
        Q.Open();
        Rows(Q, '3,');
    end;

    [Test]
    procedure Served_CommitAfter()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Open();
        Commit();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Served_OneInsert()
    var
        Q: Query "NRO Rows";
        R: Record "NRO Row";
    begin
        Seed();
        Q.Open();
        Q.Read();
        R.Id := 4;
        R.Insert();
        Q.Open();
        Rows(Q, '1,2,3,4,');
    end;

    [Test]
    procedure Served_OneInsertBeforeTheRowsRead()
    var
        Q: Query "NRO Rows";
        R: Record "NRO Row";
    begin
        Seed();
        Q.Open();
        Q.Read();
        R.Id := -1;
        R.Insert(true);
        Q.Open();
        Rows(Q, '-1,1,2,3,');
    end;

    [Test]
    procedure Served_ReportedQuery()
    var
        S: Query "NRO Sum";
    begin
        Seed();
        S.SetFilter(IdFilter, '2|3');
        if not S.Open() then Error('open');
        if not S.Read() then Error('read');
        if not S.Open() then Error('open 2');
        if not S.Read() then Error('read 2');
        Expect(S.Total, 20);
    end;

    [Test]
    procedure Served_SumWithoutFilter()
    var
        S: Query "NRO Sum";
    begin
        Seed();
        S.Open();
        S.Read();
        S.Open();
        S.Read();
        Expect(S.Total, 10);
    end;

    [Test]
    procedure Served_ColumnTypes()
    var
        T: Query "NRO Types";
    begin
        Seed();
        T.Open();
        T.Read();
        T.Open();
        T.Read();
        Expect(T.Id, 1);
        if (T.Txt <> 'T1') or (T.Amt <> 1.5) or not T.Flag then Error('columns');
    end;

    [Test]
    procedure Served_OnBeforeOpen()
    var
        T: Query "NRO Trigger";
    begin
        Seed();
        T.Open();
        T.Read();
        T.Open();
        Expect(T.Count(), 2);
        T.Read();
        Expect(T.Id, 1);
    end;

    [Test]
    procedure Kept_LastRowReturned()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.Read();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Kept_TwoInserts()
    var
        Q: Query "NRO Rows";
        R: Record "NRO Row";
    begin
        Seed();
        Q.Open();
        Q.Read();
        R.Id := 4;
        R.Insert();
        R.Id := 5;
        R.Insert();
        Q.Open();
        Rows(Q, '1,2,3,4,5,');
    end;

    [Test]
    procedure Kept_Modify()
    var
        Q: Query "NRO Rows";
        R: Record "NRO Row";
    begin
        Seed();
        Q.Open();
        Q.Read();
        R.Get(2);
        R.Num := 9;
        R.Modify();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Kept_Delete()
    var
        Q: Query "NRO Rows";
        R: Record "NRO Row";
    begin
        Seed();
        Q.Open();
        Q.Read();
        R.Get(2);
        R.Delete();
        Q.Open();
        Rows(Q, '1,3,');
    end;

    [Test]
    procedure Kept_WriteToAnotherTable()
    var
        Q: Query "NRO Rows";
        O: Record "NRO Other";
    begin
        Seed();
        Q.Open();
        Q.Read();
        O.Id := 9;
        O.Insert();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Kept_Commit()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Commit();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Kept_InsertWithASum()
    var
        S: Query "NRO Sum";
        R: Record "NRO Row";
    begin
        Seed();
        S.Open();
        S.Read();
        R.Id := 4;
        R.Num := 40;
        R.Insert();
        S.Open();
        S.Read();
        Expect(S.Total, 10);
    end;

    [Test]
    procedure Kept_SetRangeOnAColumnBefore()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.SetRange(Grp, 'A');
        Q.Open();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,');
    end;

    [Test]
    procedure Kept_SetFilterOnAColumnBefore()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.SetFilter(Grp, 'A');
        Q.Open();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,');
    end;

    [Test]
    procedure Kept_SetRangeOnAFilterElementBefore()
    var
        S: Query "NRO Sum";
    begin
        Seed();
        S.SetRange(IdFilter, 2, 3);
        S.Open();
        S.Read();
        S.Open();
        S.Read();
        Expect(S.Total, 20);
    end;

    [Test]
    procedure Kept_TopNumberOfRowsBefore()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.TopNumberOfRows(2);
        Q.Open();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,');
    end;

    [Test]
    procedure Kept_SecurityFilteringBetween()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        Q.SecurityFiltering(SecurityFilter::Filtered);
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Kept_ArrayElement()
    var
        A: array[2] of Query "NRO Rows";
    begin
        Seed();
        A[1].Open();
        A[1].Read();
        A[1].Open();
        A[1].Read();
        Expect(A[1].Id, 1);
    end;

    [Test]
    procedure Kept_ArrayElementAsVar()
    var
        A: array[2] of Query "NRO Rows";
    begin
        Seed();
        A[1].Open();
        A[1].Read();
        OpenIn(A[1]);
        A[1].Read();
        Expect(A[1].Id, 1);
    end;

    [Test]
    procedure Kept_OpenedInTableCode()
    var
        Q: Query "NRO Rows";
        O: Record "NRO Other";
    begin
        Seed();
        Q.Open();
        Q.Read();
        O.OpenIt(Q);
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Kept_DeclaredSecurityFiltering()
    begin
        Seed();
        D.Open();
        D.Read();
        D.Open();
        Rows(D, '1,2,3,');
    end;

    [Test]
    procedure Kept_TriggerSetsAFilter()
    var
        T: Query "NRO Trigger";
    begin
        Seed();
        T.SetMode(1);
        T.Open();
        T.Read();
        T.Open();
        T.Read();
        Expect(T.Id, 2);
    end;

    [Test]
    procedure Kept_TriggerRaises()
    var
        T: Query "NRO Trigger";
    begin
        Seed();
        T.SetMode(2);
        T.Open();
        T.Read();
        asserterror T.Open();
    end;

    [Test]
    procedure Kept_Join()
    var
        X: Query "NRO Join";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Kept_TopNumberOfRowsProperty()
    var
        X: Query "NRO Top";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Kept_OrderBy()
    var
        X: Query "NRO Order";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 3);
    end;

    [Test]
    procedure Kept_DataItemTableFilter()
    var
        X: Query "NRO Table Filter";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Kept_QueryCaption()
    var
        X: Query "NRO Caption";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Kept_DateColumn()
    var
        X: Query "NRO Date";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Kept_CountColumn()
    var
        X: Query "NRO Count";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Kept_ColumnFilterProperty()
    var
        X: Query "NRO Column Filter";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Kept_ExtendedTable()
    var
        X: Query "NRO Extended Rows";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;
}
