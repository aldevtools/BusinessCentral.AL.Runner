codeunit 70975 "NBS Served Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NBS Log";
        FreshTotalsTxt: Label 'line=%1 before={} after={NBS Skip: No} grp=0 key=Document Type,Document No.,Line No. n=3 total={Document Type: Order, Document No.: NBS1}', Locked = true;
        FreshRowTxt: Label 'id=%1 before={} after={Skip: No} grp=0 key=Id n=3', Locked = true;
        QuoteTotalsTxt: Label 'line=%1 before={} after={NBS Skip: No} grp=0 key=Document Type,Document No.,Line No. n=%2 total={Document Type: Quote, Document No.: NBSQ1}', Locked = true;

    local procedure SeedLines()
    var
        SalesLine: Record "Sales Line";
        I: Integer;
    begin
        Log.Reset();
        SalesLine.DeleteAll(false);
        for I := 1 to 4 do begin
            SalesLine.Init();
            SalesLine."Document Type" := SalesLine."Document Type"::Order;
            SalesLine."Document No." := 'NBS1';
            SalesLine."Line No." := I * 10000;
            SalesLine."NBS Skip" := I = 4;
            SalesLine."Line Amount" := I;
            SalesLine.Insert(false);
        end;
    end;

    local procedure SeedRows()
    var
        Row: Record "NBS Row";
        I: Integer;
    begin
        Log.Reset();
        Row.DeleteAll();
        for I := 1 to 4 do begin
            Row.Init();
            Row.Id := I;
            Row.Name := CopyStr(Format(5 - I) + '-NAME', 1, 20);
            Row.Skip := I = 4;
            Row.Insert();
        end;
    end;

    local procedure Totals(var SalesLine: Record "Sales Line"): Decimal
    var
        TotalSalesLine: Record "Sales Line";
        DocumentTotals: Codeunit "Document Totals";
        VATAmount: Decimal;
    begin
        DocumentTotals.CalculateSalesTotals(TotalSalesLine, VATAmount, SalesLine);
        exit(TotalSalesLine."Line Amount");
    end;

    local procedure Expect(EntryKey: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take(EntryKey);
        if Actual <> Expected then
            Error('%1: expected <%2>, got <%3>', EntryKey, Expected, Actual);
    end;

    // The caller's record has the view of a fresh record: main already hands it on.
    [Test]
    procedure Totals_Get_NoFilter()
    var
        SalesLine: Record "Sales Line";
    begin
        SeedLines();
        SalesLine.Get(SalesLine."Document Type"::Order, 'NBS1', 20000);
        if Totals(SalesLine) <> 10 then
            Error('total');
        Expect('totals', StrSubstNo(FreshTotalsTxt, 20000));
    end;

    // The first route of the issue: three filters in group 0 and a FindFirst, then the record goes by var to "Document
    // Totals", which hands it by value to the event.
    [Test]
    procedure Totals_Group0Filters_FindFirst()
    var
        SalesLine: Record "Sales Line";
    begin
        SeedLines();
        SalesLine.SetRange("Document No.", 'NBS1');
        SalesLine.SetRange("Document Type", SalesLine."Document Type"::Order);
        SalesLine.SetRange("Recalculate Invoice Disc.", false);
        SalesLine.FindFirst();
        if Totals(SalesLine) <> 10 then
            Error('total');
        Expect('totals', StrSubstNo(FreshTotalsTxt, 10000));
        if SalesLine.GetFilters() <> 'Document Type: Order, Document No.: NBS1, Recalculate Invoice Disc.: No' then
            Error('caller: %1', SalesLine.GetFilters());
    end;

    // The second route of the issue: the var Rec of the table's OnAfterModifyEvent, modified inside a FindSet loop under two
    // filters in group 0.
    [Test]
    procedure Totals_ModifyEventRec_FindSetLoop()
    var
        SalesLine: Record "Sales Line";
    begin
        SeedLines();
        SalesLine.SetRange("Document Type", SalesLine."Document Type"::Order);
        SalesLine.SetRange("Document No.", 'NBS1');
        SalesLine.FindSet();
        SalesLine.Next();
        SalesLine.Description := 'changed';
        Log.TotalsOnModify(true);
        SalesLine.Modify(false);
        Log.TotalsOnModify(false);
        Expect('totals', StrSubstNo(FreshTotalsTxt, 20000));
    end;

    [Test]
    procedure Row_VarParameter_Group0_FindFirst()
    var
        Row: Record "NBS Row";
        Other: Record "NBS Row";
        Publisher: Codeunit "NBS Publisher";
    begin
        SeedRows();
        Row.SetRange(Skip, false);
        Row.FindFirst();
        Publisher.Raise(Row, Other);
        Expect('row', StrSubstNo(FreshRowTxt, 1));
        if Row.GetFilters() <> 'Skip: No' then
            Error('caller: %1', Row.GetFilters());
    end;

    [Test]
    procedure Row_VarParameter_SecondaryKey_Descending_Marked_Group4()
    var
        Row: Record "NBS Row";
        Other: Record "NBS Row";
        Publisher: Codeunit "NBS Publisher";
    begin
        SeedRows();
        Row.FilterGroup(4);
        Row.SetFilter(Id, '>1');
        Row.FilterGroup(0);
        Row.SetCurrentKey(Name);
        Row.SetAscending(Name, false);
        Row.FindSet();
        Row.Mark(true);
        Publisher.Raise(Row, Other);
        Expect('row', StrSubstNo(FreshRowTxt, 2));
        if not Row.Mark() then
            Error('caller mark');
    end;

    [Test]
    procedure Row_LocalOfTheRaisingProcedure()
    var
        Publisher: Codeunit "NBS Publisher";
    begin
        SeedRows();
        Publisher.RaiseLocal('');
        Expect('row', StrSubstNo(FreshRowTxt, 1));
    end;


    [Test]
    procedure Row_MarkedOnly()
    var
        Row: Record "NBS Row";
        Other: Record "NBS Row";
        Publisher: Codeunit "NBS Publisher";
    begin
        SeedRows();
        Row.FindFirst();
        Row.Mark(true);
        Row.MarkedOnly(true);
        Publisher.Raise(Row, Other);
        Expect('row', StrSubstNo(FreshRowTxt, 1));
    end;

    [Test]
    procedure Row_OneParameter_FindFirst()
    var
        Row: Record "NBS Row";
        Publisher: Codeunit "NBS One Publisher";
    begin
        SeedRows();
        Row.SetRange(Skip, false);
        Row.FindFirst();
        Publisher.Raise(Row);
        Expect('one', StrSubstNo(FreshRowTxt, 1));
    end;

    // The caller's record of the "BVV" cell: one filter and no row read. The subscriber calls SetRange on its copy.
    [Test]
    procedure Row_OneParameter_FilterOnly_SetRange()
    var
        Row: Record "NBS Row";
        Publisher: Codeunit "NBS One Publisher";
    begin
        SeedRows();
        Row.SetRange(Skip, false);
        Publisher.Raise(Row);
        Expect('one', StrSubstNo(FreshRowTxt, 0));
    end;

    local procedure SeedQuote()
    var
        SalesHeader: Record "Sales Header";
        Buffer: Record "Sales Quote Entity Buffer";
        SalesLine: Record "Sales Line";
        I: Integer;
    begin
        SalesLine.DeleteAll(false);
        if SalesHeader.Get(SalesHeader."Document Type"::Quote, 'NBSQ1') then
            SalesHeader.Delete(false);
        SalesHeader.Init();
        SalesHeader."Document Type" := SalesHeader."Document Type"::Quote;
        SalesHeader."No." := 'NBSQ1';
        SalesHeader.Insert(false);
        if not Buffer.Get('NBSQ1') then begin
            Buffer.Init();
            Buffer."No." := 'NBSQ1';
            Buffer.Insert(false);
        end;
        for I := 1 to 4 do begin
            SalesLine.Init();
            SalesLine."Document Type" := SalesLine."Document Type"::Quote;
            SalesLine."Document No." := 'NBSQ1';
            SalesLine."Line No." := I * 10000;
            SalesLine."NBS Skip" := I = 4;
            SalesLine."Line Amount" := I;
            SalesLine."Recalculate Invoice Disc." := true;
            SalesLine.Insert(false);
        end;
        Log.Reset();
    end;

    // The reporter's route: Base Application's own "Graph Mgt - Sales Quote Buffer" subscriber of the Sales Line's
    // OnAfterModifyEvent reaches "Document Totals" through AssignTotalsFromSalesLine.
    [Test]
    procedure Route_QuoteBuffer_OnAfterModifySalesLine()
    var
        SalesLine: Record "Sales Line";
    begin
        SeedQuote();
        SalesLine.Get(SalesLine."Document Type"::Quote, 'NBSQ1', 20000);
        SalesLine.Description := 'changed';
        SalesLine.Modify(false);
        Expect('totals', StrSubstNo(QuoteTotalsTxt, 20000, 3));
    end;

    // The same from OnAfterDeleteEvent: a local record under three filters in group 0 and a FindFirst.
    [Test]
    procedure Route_QuoteBuffer_OnAfterDeleteSalesLine()
    var
        SalesLine: Record "Sales Line";
    begin
        SeedQuote();
        SalesLine.Get(SalesLine."Document Type"::Quote, 'NBSQ1', 10000);
        SalesLine.Delete(false);
        Expect('totals', StrSubstNo(QuoteTotalsTxt, 20000, 2));
    end;
}

// The neighbors the event cells do not measure: each keeps the refusal it has on main.
codeunit 70976 "NBS Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NBS Log";
        FreshTotalsTxt: Label 'line=%1 before={} after={NBS Skip: No} grp=0 key=Document Type,Document No.,Line No. n=3 total={Document Type: Order, Document No.: NBS1}', Locked = true;
        FreshRowTxt: Label 'id=%1 before={} after={Skip: No} grp=0 key=Id n=3', Locked = true;

    local procedure SeedLines()
    var
        SalesLine: Record "Sales Line";
        I: Integer;
    begin
        Log.Reset();
        SalesLine.DeleteAll(false);
        for I := 1 to 4 do begin
            SalesLine.Init();
            SalesLine."Document Type" := SalesLine."Document Type"::Order;
            SalesLine."Document No." := 'NBS1';
            SalesLine."Line No." := I * 10000;
            SalesLine."NBS Skip" := I = 4;
            SalesLine."Line Amount" := I;
            SalesLine.Insert(false);
        end;
    end;

    local procedure SeedRows()
    var
        Row: Record "NBS Row";
        I: Integer;
    begin
        Log.Reset();
        Row.DeleteAll();
        for I := 1 to 4 do begin
            Row.Init();
            Row.Id := I;
            Row.Name := CopyStr(Format(5 - I) + '-NAME', 1, 20);
            Row.Skip := I = 4;
            Row.Insert();
        end;
    end;

    local procedure Totals(var SalesLine: Record "Sales Line"): Decimal
    var
        TotalSalesLine: Record "Sales Line";
        DocumentTotals: Codeunit "Document Totals";
        VATAmount: Decimal;
    begin
        DocumentTotals.CalculateSalesTotals(TotalSalesLine, VATAmount, SalesLine);
        exit(TotalSalesLine."Line Amount");
    end;

    local procedure Expect(EntryKey: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take(EntryKey);
        if Actual <> Expected then
            Error('%1: expected <%2>, got <%3>', EntryKey, Expected, Actual);
    end;

    // Not measured for an event's by-value parameter: a SetLoadFields and a read before the hand-off.
    [Test]
    procedure Totals_LoadFieldsThenRead()
    var
        SalesLine: Record "Sales Line";
    begin
        SeedLines();
        SalesLine.SetRange("Document No.", 'NBS1');
        SalesLine.SetLoadFields("Line Amount");
        SalesLine.FindFirst();
        Totals(SalesLine);
        Expect('totals', StrSubstNo(FreshTotalsTxt, 10000));
    end;

    // Not measured: the caller stands in filter group 2.
    [Test]
    procedure Totals_CallerStandsInGroup2()
    var
        SalesLine: Record "Sales Line";
    begin
        SeedLines();
        SalesLine.FilterGroup(2);
        SalesLine.SetRange("Document No.", 'NBS1');
        SalesLine.FindFirst();
        Totals(SalesLine);
        Expect('totals', StrSubstNo(FreshTotalsTxt, 10000));
    end;

    // Not measured: the argument is a global variable of the publisher codeunit.
    [Test]
    procedure Row_GlobalOfThePublisherCodeunit()
    var
        Publisher: Codeunit "NBS Publisher";
    begin
        SeedRows();
        Publisher.RaiseGlobal();
        Expect('row', StrSubstNo(FreshRowTxt, 1));
    end;

    // Not measured: a filter on a FlowFilter field.
    [Test]
    procedure Row_FlowFilterFieldFilter()
    var
        Row: Record "NBS Row";
        Other: Record "NBS Row";
        Publisher: Codeunit "NBS Publisher";
    begin
        SeedRows();
        Row.SetRange("Date Filter", 20260101D);
        Row.FindFirst();
        Publisher.Raise(Row, Other);
        Expect('row', StrSubstNo(FreshRowTxt, 1));
    end;

    // Not measured: the caller's record stands in another company (ChangeCompany).
    [Test]
    procedure Row_ChangeCompanyCaller()
    var
        Row: Record "NBS Row";
        Publisher: Codeunit "NBS Publisher";
        Other: Record "NBS Row";
    begin
        SeedRows();
        Row.ChangeCompany(CompanyName());
        Row.SetRange(Skip, false);
        Row.FindFirst();
        Publisher.Raise(Row, Other);
        Expect('row', StrSubstNo(FreshRowTxt, 1));
    end;

    // Not measured: a temporary record handed to the event.
    [Test]
    procedure Row_TemporaryCaller()
    var
        TempRow: Record "NBS Row" temporary;
        Other: Record "NBS Row";
        Publisher: Codeunit "NBS Publisher";
    begin
        SeedRows();
        TempRow.Id := 1;
        TempRow.Insert();
        TempRow.SetRange(Skip, false);
        TempRow.FindFirst();
        Publisher.Raise(TempRow, Other);
        Expect('row', StrSubstNo(FreshRowTxt, 1));
    end;

    // Not measured: a SingleInstance publisher codeunit.
    [Test]
    procedure Row_SingleInstancePublisher()
    var
        Row: Record "NBS Row";
        Publisher: Codeunit "NBS Single Publisher";
    begin
        SeedRows();
        Row.SetRange(Skip, false);
        Row.FindFirst();
        Publisher.Raise(Row);
        Expect('single', 'id=1 after={Skip: No} n=3');
    end;

    // Not measured: IntegrationEvent(true, false).
    [Test]
    procedure Row_IncludeSenderPublisher()
    var
        Row: Record "NBS Row";
        Publisher: Codeunit "NBS Sender Publisher";
    begin
        SeedRows();
        Row.SetRange(Skip, false);
        Row.FindFirst();
        Publisher.Raise(Row);
        Expect('sender', 'id=1 after={Skip: No} n=3');
    end;

    // Not measured: a manually bound subscriber.
    [Test]
    procedure Row_ManualSubscriber()
    var
        Row: Record "NBS Row";
        Other: Record "NBS Row";
        Publisher: Codeunit "NBS Publisher";
        Manual: Codeunit "NBS Manual Subscriber";
    begin
        SeedRows();
        BindSubscription(Manual);
        Row.SetRange(Skip, false);
        Row.FindFirst();
        Publisher.Raise(Row, Other);
        Expect('manual', 'id=1 after={Skip: No} n=3');
    end;
}
