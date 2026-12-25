// Neighbors of a second Query.Open while rows are left (al-runner issue 7827). Probed_: one fact only the open probe
// (corpus pull request 2750) measures; main refuses, head runs on assumption query-reopen-rows-left. MainRuns_: the call order
// of corpus:"LT Query Closed After Last Row"/Query_RowsLeft_OpenAgainAndSetRange with a fact that cell does not have; main runs it too.
codeunit 50103 "NRO Probed Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        [SecurityFiltering(SecurityFilter::Filtered)]
        D: Query "NRO Rows";
        Pair: Query "NRO Extended Pair";
        Plain: Query "NRO Rows";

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
            E.Grp := R.Grp;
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

    [Test]
    procedure Probed_LastRowReturned()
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

    [TryFunction]
    local procedure TryFail()
    begin
        Error('stop');
    end;

    [Test]
    procedure Probed_InsertThenRead()
    var
        Q: Query "NRO Rows";
        R: Record "NRO Row";
    begin
        Seed();
        Q.Open();
        Q.Read();
        R.Id := 4;
        R.Insert();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,3,4,');
    end;

    [Test]
    procedure Probed_CaughtTryError()
    var
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        if TryFail() then;
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Probed_TwoInserts()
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
    procedure Probed_Modify()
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
    procedure Probed_Delete()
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
    procedure Probed_WriteToAnotherTable()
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
    procedure Probed_Commit()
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
    procedure Probed_InsertWithASum()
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
    procedure Probed_SetRangeOnAColumnBefore()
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
    procedure Probed_SetFilterOnAColumnBefore()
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
    procedure Probed_SetRangeOnAFilterElementBefore()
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
    procedure Probed_TopNumberOfRowsBefore()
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
    procedure Probed_SecurityFilteringBetween()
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
    procedure Probed_ArrayElement()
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
    procedure Probed_ArrayElementAsVar()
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
    procedure Probed_OpenedInTableCode()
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
    procedure Probed_DeclaredSecurityFiltering()
    begin
        Seed();
        D.Open();
        D.Read();
        D.Open();
        Rows(D, '1,2,3,');
    end;

    [Test]
    procedure Probed_TriggerSetsAFilter()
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
    procedure Probed_Join()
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
    procedure Probed_TopNumberOfRowsProperty()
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
    procedure Probed_OrderBy()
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
    procedure Probed_DataItemTableFilter()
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
    procedure Probed_QueryCaption()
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
    procedure Probed_DateColumn()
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
    procedure Probed_CountColumn()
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
    procedure Probed_ColumnFilterProperty()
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
    procedure Probed_ExtendedTable()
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

    [Test]
    procedure MainRuns_PinnedOrderOverAnExtendedTable()
    var
        Got: Integer;
    begin
        Seed();
        Clear(Pair);
        Pair.Open();
        if Pair.Read() then
            Got := Pair.Id;
        Pair.Open();
        Pair.SetRange(Grp, 'B');
        Pair.Open();
        if Pair.Read() then
            Got := Got * 10 + Pair.Id;
        Expect(Got, 13);
    end;

    [Test]
    procedure MainRuns_PinnedOrderWithAWriteToAnotherTable()
    var
        O: Record "NRO Other";
        Got: Integer;
    begin
        Seed();
        Clear(Plain);
        Plain.Open();
        if Plain.Read() then
            Got := Plain.Id;
        O.Id := 9;
        O.Insert();
        Plain.Open();
        Plain.SetRange(Grp, 'B');
        Plain.Open();
        if Plain.Read() then
            Got := Got * 10 + Plain.Id;
        Expect(Got, 13);
    end;

    [Test]
    procedure Probed_ModifyThenRead()
    var
        R: Record "NRO Row";
        Q: Query "NRO Rows";
    begin
        Seed();
        Q.Open();
        Q.Read();
        R.Get(2);
        R.Grp := 'C';
        R.Modify();
        Q.Read();
        Q.Open();
        Rows(Q, '1,2,3,');
    end;

    [Test]
    procedure Probed_SaveAsCsvBetween()
    var
        Blob: Record "NRO Blob";
        Q: Query "NRO Rows";
        OutStr: OutStream;
    begin
        Seed();
        Q.Open();
        Q.Read();
        Blob.Data.CreateOutStream(OutStr);
        Q.SaveAsCsv(OutStr);
        Q.Open();
        Q.Read();
        Expect(Q.Id, 1);
    end;

    [Test]
    procedure Probed_ReadStateProperty()
    var
        X: Query "NRO Read State";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Probed_ReverseSign()
    var
        X: Query "NRO Reverse";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, -1);
    end;

    [Test]
    procedure MainRuns_PinnedOrderWithAWriteBeforeTheFirstRead()
    var
        R: Record "NRO Row";
        Got: Integer;
    begin
        Seed();
        Clear(Plain);
        Plain.Open();
        R.Id := 4;
        R.Grp := 'A';
        R.Insert();
        if Plain.Read() then
            Got := Plain.Id;
        Plain.Open();
        Plain.SetRange(Grp, 'B');
        Plain.Open();
        if Plain.Read() then
            Got := Got * 10 + Plain.Id;
        Expect(Got, 13);
    end;

    [Test]
    procedure Probed_TriggerSetsATextFilter()
    var
        X: Query "NRO Trigger";
    begin
        Seed();
        X.SetMode(4);
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 2);
    end;

    [Test]
    procedure Probed_TriggerSetsTheRowLimit()
    var
        X: Query "NRO Trigger";
    begin
        Seed();
        X.SetMode(5);
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
        if X.Read() then
            Error('row limit');
    end;

    [Test]
    procedure Probed_SecurityFilteringIgnored()
    var
        X: Query "NRO Rows";
    begin
        Seed();
        X.SecurityFiltering(SecurityFilter::Ignored);
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Probed_SecurityFilteringDisallowed()
    var
        X: Query "NRO Rows";
    begin
        Seed();
        X.SecurityFiltering(SecurityFilter::Disallowed);
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Probed_ReadShared()
    var
        X: Query "NRO Read Shared";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Probed_PropertiesThatChangeNoRow()
    var
        X: Query "NRO Properties";
    begin
        Seed();
        X.Open();
        X.Read();
        X.Open();
        X.Read();
        Expect(X.Id, 1);
    end;

    [Test]
    procedure Probed_InTableOnInsert()
    var
        R: Record "NRO Trigger Row";
    begin
        Seed();
        R.Insert(true);
        if R.GetRows() <> '1,2,3,' then
            Error('%1', R.GetRows());
    end;

    [Test]
    procedure Probed_InPageOnAfterGetRecord()
    var
        Card: TestPage "NRO Card";
    begin
        Seed();
        Card.OpenView();
        if Card.Rows.Value() <> '1,2,3,' then
            Error('%1', Card.Rows.Value());
    end;

    [Test]
    procedure Probed_InReportOnAfterGetRecord()
    var
        Rep: Report "NRO Report";
    begin
        Seed();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        if Rep.GetRows() <> '1,2,3,' then
            Error('%1', Rep.GetRows());
    end;

    [Test]
    procedure Probed_InXmlportTrigger()
    var
        B: Record "NRO Blob";
        Port: XmlPort "NRO Xmlport";
        Out: OutStream;
    begin
        Seed();
        B.Data.CreateOutStream(Out);
        Port.SetDestination(Out);
        Port.Export();
        if Port.GetRows() <> '1,2,3,' then
            Error('%1', Port.GetRows());
    end;
}
