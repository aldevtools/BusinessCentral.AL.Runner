// Review round 4: after the failed Boom on the new-row line of an empty view, rows come back, then the test calls New().
// The new-row line New() starts below rows is not measured after the failed step: head must give main's result.
codeunit 74592 "NL FS R4 New After Rows Tests"
{
    Subtype = Test;

    var
        FuLog: Codeunit "LT FU Log";
        FugLog: Codeunit "LT FUG Log";

    local procedure SeedFug(StartBatch: Code[10])
    var
        Line: Record "LT FUG Line";
    begin
        Line.DeleteAll();
        AddFug('B1', 10000, 'A');
        AddFug('B2', 10000, 'B');
        AddFug('B2', 20000, 'D');
        FugLog.SetStartBatch(StartBatch);
        FugLog.Take();
    end;

    local procedure AddFug(Batch: Code[10]; LineNo: Integer; No: Code[20])
    var
        Line: Record "LT FUG Line";
    begin
        Line."Batch Name" := Batch;
        Line."Line No." := LineNo;
        Line."No." := No;
        Line.Description := 'd' + No;
        Line.Insert();
    end;

    local procedure StoredFug(): Text
    var
        Line: Record "LT FUG Line";
        Result: Text;
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Batch Name" + '/' + Format(Line."Line No.") + '/' + Line."No." + ';';
            until Line.Next() = 0;
        exit(Result);
    end;

    [TryFunction]
    local procedure TryBoomPlain(var P: TestPage "LT FUG Plain List")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TrySetNoPlain(var P: TestPage "LT FUG Plain List"; No: Code[20])
    begin
        P."No.".SetValue(No);
    end;

    // Plain List OpenEdit: an empty filter, the failed Boom, then a filter on B2 and on "No." B (one row), then New().
    local procedure PlainBoomRowsNew(var P: TestPage "LT FUG Plain List")
    begin
        SeedFug('B3');
        P.OpenEdit();
        P.Filter.SetFilter("Batch Name", 'B9');
        if TryBoomPlain(P) then
            Error('boom passed');
        P.Filter.SetFilter("Batch Name", 'B2');
        P.Filter.SetFilter("No.", 'B');
        if P."No.".Value() <> 'B' then
            Error('rows: %1', P."No.".Value());
        P.New();
        FugLog.Take();
    end;

    // The line New() starts shows the batch the filter stamps (main: B2; with the stale blank: '').
    [Test]
    procedure List_RowsBack_New_StampedValue()
    var
        P: TestPage "LT FUG Plain List";
    begin
        PlainBoomRowsNew(P);
        if P."No.".Value() + '|' + P.BatchCtl.Value() <> '|B2' then
            Error('after new: %1|%2', P."No.".Value(), P.BatchCtl.Value());
    end;

    // SetValue on the line New() starts runs (main), no TestRowNotFound; then Close.
    [Test]
    procedure List_RowsBack_New_SetValueStores()
    var
        P: TestPage "LT FUG Plain List";
    begin
        PlainBoomRowsNew(P);
        if not TrySetNoPlain(P, 'B') then
            Error('set value: %1', GetLastErrorText());
        P.Close();
        if StoredFug() <> 'B1/10000/A;B2/10000/B;B2/20000/D;' then
            Error('stored: %1', StoredFug());
    end;

    // Next from the line New() starts.
    [Test]
    procedure List_RowsBack_New_Next()
    var
        P: TestPage "LT FUG Plain List";
    begin
        PlainBoomRowsNew(P);
        if Format(P.Next()) + '/' + P."No.".Value() <> 'No/' then
            Error('next: %1/%2', Format(P.Next()), P."No.".Value());
    end;

    [TryFunction]
    local procedure TryBoomWs(var P: TestPage "LT FU Worksheet")
    begin
        P.Boom.SetValue(1);
    end;

    // Worksheet OpenEdit on the empty batch B3: the failed Boom, then CurrentBatch B2 with CurrPage.Update(true) (rows), then New().
    local procedure WsBoomRowsNew(var P: TestPage "LT FU Worksheet")
    var
        Line: Record "LT FU Line";
    begin
        Line.DeleteAll();
        Line."Batch Name" := 'B2';
        Line."Line No." := 10000;
        Line."No." := 'B';
        Line.Insert();
        FuLog.SetSteps(false, 2, false, 0);
        P.OpenEdit();
        if TryBoomWs(P) then
            Error('boom passed');
        P.CurrentBatch.SetValue('B2');
        if P."No.".Value() <> 'B' then
            Error('rows: %1', P."No.".Value());
        P.New();
        FuLog.Take();
    end;

    [Test]
    procedure Ws_UpdateRowsBack_New_Value()
    var
        P: TestPage "LT FU Worksheet";
    begin
        WsBoomRowsNew(P);
        if P."Line No.".Value() + '/' + P."No.".Value() <> '0/' then
            Error('after new: %1/%2', P."Line No.".Value(), P."No.".Value());
    end;

    [Test]
    procedure Ws_UpdateRowsBack_New_Next()
    var
        P: TestPage "LT FU Worksheet";
    begin
        WsBoomRowsNew(P);
        if Format(P.Next()) + '/' + P."No.".Value() <> 'No/' then
            Error('next: %1/%2', Format(P.Next()), P."No.".Value());
    end;

    // ListPart in LT FUG Host on the empty batch B3: the failed Boom, a row inserted in B3 and a part filter on "No." A (rows),
    // then P.Lines.New(): the new line shows Line No. 0 (main; with the stale blank: '').
    [Test]
    procedure Part_RowsBack_New_StampedValue()
    var
        P: TestPage "LT FUG Host";
    begin
        SeedFug('B3');
        P.OpenEdit();
        asserterror P.Lines.Boom.SetValue(1);
        AddFug('B3', 10000, 'A');
        P.Lines.Filter.SetFilter("No.", 'A');
        if P.Lines."No.".Value() <> 'A' then
            Error('rows: %1', P.Lines."No.".Value());
        P.Lines.New();
        if P.Lines."No.".Value() + '/' + P.Lines."Line No.".Value() <> '/0' then
            Error('after new: %1/%2', P.Lines."No.".Value(), P.Lines."Line No.".Value());
    end;
}

pageextension 74593 "NL FS R4 Plain List Ext" extends "LT FUG Plain List"
{
    layout
    {
        addlast(Lines)
        {
            field(BatchCtl; Rec."Batch Name")
            {
                ApplicationArea = All;
            }
        }
    }
}
