// Review round 1 of the failed-step mark (new-line-failed-step-blank): the TestPage methods and control readers after the
// failed Boom, the List, and the facts the mark does not read. Expected values are the probe's (StaleUpdateNewLine.al:1855-3642).
codeunit 73691 "NL FS Review Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT FU Log";

    local procedure Seed(B3Row: Boolean; Second: Integer)
    var
        Line: Record "LT FU Line";
    begin
        Line.DeleteAll();
        AddLine('B2', 10000, 'B');
        AddLine('B2', 20000, 'D');
        if B3Row then
            AddLine('B3', 10000, 'C');
        Log.SetSteps(false, Second, false, 0);
        Log.Take();
    end;

    local procedure AddLine(Batch: Code[10]; LineNo: Integer; No: Code[20])
    var
        Line: Record "LT FU Line";
    begin
        Line."Batch Name" := Batch;
        Line."Line No." := LineNo;
        Line."No." := No;
        Line.Description := 'd' + No;
        Line.Insert();
    end;

    [TryFunction]
    local procedure TryBoom(var P: TestPage "LT FU Worksheet")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TryBoomList(var P: TestPage "LT FU List")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TryBatchList(var P: TestPage "LT FU List"; Batch: Code[10])
    begin
        P.CurrentBatch.SetValue(Batch);
    end;

    [TryFunction]
    local procedure TryNo(var P: TestPage "LT FU Worksheet")
    begin
        P."No.".SetValue('X');
    end;

    [TryFunction]
    local procedure TryAssertZero(var P: TestPage "LT FU Worksheet")
    begin
        P."Line No.".AssertEquals(0);
    end;

    [TryFunction]
    local procedure TryNew(var P: TestPage "LT FU Worksheet")
    begin
        P.New();
    end;

    local procedure Boomed(var P: TestPage "LT FU Worksheet")
    begin
        Seed(false, 0);
        P.OpenEdit();
        Check('boom', 'No', Format(TryBoom(P)));
        Log.Take();
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected [%2] but was [%3]', What, Expected, Actual);
    end;

    local procedure After(var P: TestPage "LT FU Worksheet")
    begin
        Check('after', '//:', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Check('next', 'No', Format(P.Next()));
    end;

    // StaleUpdateNewLine.al:2056
    [Test]
    procedure Method_Last()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'No', Format(P.Last()));
        After(P);
    end;

    // StaleUpdateNewLine.al:2078
    [Test]
    procedure Method_Previous()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'No', Format(P.Previous()));
        After(P);
    end;

    // StaleUpdateNewLine.al:2122
    [Test]
    procedure Method_GoToKeyStored()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'No', Format(P.GoToKey('B2', 10000)));
        After(P);
    end;

    // StaleUpdateNewLine.al:2144
    [Test]
    procedure Method_GoToKeyNewLine()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'No', Format(P.GoToKey('B3', 0)));
        After(P);
    end;

    // StaleUpdateNewLine.al:2210
    [Test]
    procedure Method_New()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('new', 'No', Format(TryNew(P)));
        Check('code', 'DB:ClientInsertDenied', GetLastErrorCode());
        After(P);
    end;

    // StaleUpdateNewLine.al:2188
    [Test]
    procedure Method_Expand()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        P.Expand(true);
        After(P);
    end;

    // StaleUpdateNewLine.al:1923
    [Test]
    procedure Method_ValidationErrorCount()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', '1', Format(P.ValidationErrorCount()));
        After(P);
    end;

    // StaleUpdateNewLine.al:1945
    [Test]
    procedure Method_GetValidationError()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'LT FU boom', P.GetValidationError(1));
        After(P);
    end;

    // StaleUpdateNewLine.al:2233
    [Test]
    procedure Method_Caption()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'LT FU Worksheet', P.Caption());
        After(P);
    end;

    // StaleUpdateNewLine.al:2255
    [Test]
    procedure Method_Editable()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'Yes', Format(P.Editable()));
        After(P);
    end;

    // StaleUpdateNewLine.al:2166 (step log N:/0 below=Yes;C:/0)
    [Test]
    procedure Method_FilterSetFilter()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        P.Filter.SetFilter("Batch Name", 'B2');
        Check('log', 'N:/0 below=Yes;C:/0', Log.Take());
        After(P);
    end;

    // StaleUpdateNewLine.al:1855
    [Test]
    procedure Reader_AssertEqualsZero()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('assert', 'No', Format(TryAssertZero(P)));
        Check('text', 'AssertEquals for Field: Line No. Expected = ''0'', Actual = ''''', GetLastErrorText());
        After(P);
    end;

    // StaleUpdateNewLine.al:1878
    [Test]
    procedure Reader_AssertEqualsBlank()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        P."No.".AssertEquals('');
        After(P);
    end;

    // StaleUpdateNewLine.al:1990
    [Test]
    procedure Reader_AsInteger()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', '0', Format(P."Line No.".AsInteger()));
        After(P);
    end;

    // StaleUpdateNewLine.al:2012
    [Test]
    procedure Reader_AsDecimal()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', '0', Format(P."Line No.".AsDecimal()));
        After(P);
    end;

    // StaleUpdateNewLine.al:1900
    [Test]
    procedure Reader_SetValueField()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('set', 'No', Format(TryNo(P)));
        Check('code', 'TestRowNotFound', GetLastErrorCode());
        After(P);
    end;

    // StaleUpdateNewLine.al:1967
    [Test]
    procedure Reader_SecondBoom()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('second', 'No', Format(TryBoom(P)));
        Check('log', 'B:start 0;B:error', Log.Take());
        After(P);
    end;

    // StaleUpdateNewLine.al:2277
    [Test]
    procedure Reader_ControlState()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        Check('result', 'No/Yes/Yes', Format(P."No.".Editable()) + '/' + Format(P."No.".Visible()) + '/' + Format(P."No.".Enabled()));
        After(P);
    end;

    // not measured: main's path
    [Test]
    procedure Neighbor_OK()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        P.OK().Invoke();
        exit;
        After(P);
    end;

    // List, Boom mode 0 (StaleUpdateNewLine.al:2413 Method_List_*): blank, Next answers No.
    [Test]
    procedure List_Blank()
    var
        P: TestPage "LT FU List";
    begin
        Seed(false, 0);
        P.OpenEdit();
        Check('boom', 'No', Format(TryBoomList(P)));
        Check('after', '//', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value());
        Check('next', 'No', Format(P.Next()));
    end;

    // List, Update(true) after a first SaveRecord, after the failed Boom (StaleUpdateNewLine.al:3425 List_Save_UpdateTrue_AfterErrorOnly).
    [Test]
    procedure List_UpdateTrueAfterFailed()
    var
        P: TestPage "LT FU List";
    begin
        Seed(false, 0);
        Log.SetSteps(true, 2, false, 0);
        P.OpenEdit();
        Check('boom', 'No', Format(TryBoomList(P)));
        Log.Take();
        Check('batch', 'Yes', Format(TryBatchList(P, 'B2')));
        Check('log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000', Log.Take());
    end;

    // An earlier successful CurrentBatch write (StaleUpdateNewLine.al:2971 Fact_Ws_EarlierBatchWrite): still blank.
    [Test]
    procedure General_EarlierBatchWrite()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        P.CurrentBatch.SetValue('B3');
        Check('boom', 'No', Format(TryBoom(P)));
        Log.Take();
        After(P);
    end;

    // First before the failed Boom (StaleUpdateNewLine.al:2992 Fact_Ws_FirstBefore): still blank.
    [Test]
    procedure General_FirstBefore()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        Check('first', 'No', Format(P.First()));
        Check('boom', 'No', Format(TryBoom(P)));
        Log.Take();
        After(P);
    end;

    // OpenView (StaleUpdateNewLine.al:3034 Fact_Ws_OpenView): still blank.
    [Test]
    procedure General_OpenView()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenView();
        Check('boom', 'No', Format(TryBoom(P)));
        Log.Take();
        After(P);
    end;

    // OpenNew on the List (StaleUpdateNewLine.al:3210 Fact_List_OpenNew): still blank.
    [Test]
    procedure General_ListOpenNew()
    var
        P: TestPage "LT FU List";
    begin
        Seed(false, 0);
        P.OpenNew();
        Check('boom', 'No', Format(TryBoomList(P)));
        Check('after', '//', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value());
        Check('next', 'No', Format(P.Next()));
    end;

    // Rows in the view, the page on stored row B3/10000 (StaleUpdateNewLineFacts.al:601 Ws_RowsBatch_OnRow_Boom): not blank.
    [Test]
    procedure General_OnStoredRow()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(true, 0);
        P.OpenEdit();
        Check('boom', 'No', Format(TryBoom(P)));
        Check('after', '10000/C', P."Line No.".Value() + '/' + P."No.".Value());
    end;

    // A field-bound control fails (StaleUpdateNewLineFacts.al:565): not blank. Here "No." takes an overlong value.
    [Test]
    procedure General_FieldBoundError()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        asserterror P."No.".SetValue('X23456789012345678901');
        Check('after', '0', P."Line No.".Value());
    end;

    // Neighbor of the filter landing: Filter.SetFilter without the failed step shows the new-row line twice
    // (pages/triggers/FilterChangeNewLine.al:158); main's path.
    [Test]
    procedure Neighbor_SetFilterNoBoom()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0);
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Batch Name", 'B2');
        Check('log', 'N:/0 below=Yes;C:/0;N:/0 below=Yes;C:/0', Log.Take());
    end;

    // Neighbor of the filter landing: an empty filter text after the failed step is not measured; main's path.
    [Test]
    procedure Neighbor_SetFilterEmptyAfterBoom()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        P.Filter.SetFilter("Batch Name", '');
        Log.Take();
    end;

    // Neighbor of the filter landing: SetCurrentKey after the failed step is not measured; main's path.
    [Test]
    procedure Neighbor_SetCurrentKeyAfterBoom()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Boomed(P);
        P.Filter.SetCurrentKey("Batch Name", "Line No.");
        Log.Take();
    end;

    // Neighbor: a Filter.SetFilter after the failed step brings rows back into the view (not measured). The page left the
    // new-row line, so the readers keep main's path.
    [Test]
    procedure Neighbor_FilterBringsRowsBack()
    var
        P: TestPage "LT FU Plain List";
    begin
        Seed(false, 0);
        P.OpenEdit();
        P.Filter.SetFilter("Batch Name", 'B9');
        Check('boom', 'No', Format(TryBoomPlain(P)));
        P.Filter.SetFilter("Batch Name", 'B2');
        Check('row', '10000/B', P."Line No.".Value + '/' + P."No.".Value);
    end;

    [TryFunction]
    local procedure TryBoomPlain(var P: TestPage "LT FU Plain List")
    begin
        P.Boom.SetValue(1);
    end;

    // List_FilterSetFilter (StaleUpdateNewLine.al:2724): the List shows the new-row line once too.
    [Test]
    procedure List_FilterSetFilter()
    var
        P: TestPage "LT FU List";
    begin
        Seed(false, 0);
        P.OpenEdit();
        Check('boom', 'No', Format(TryBoomList(P)));
        Log.Take();
        P.Filter.SetFilter("Batch Name", 'B2');
        Check('log', 'N:/0 below=Yes;C:/0', Log.Take());
        Check('next', 'No', Format(P.Next()));
    end;

    // List, Update(true) without a first SaveRecord, after the failed Boom (StaleUpdateNewLine.al:3601
    // List_NoSave_UpdateTrue_AfterErrorOnly): the row is modified and the view read from the line.
    [Test]
    procedure List_NoSaveUpdateTrueAfterFailed()
    var
        P: TestPage "LT FU List";
    begin
        Seed(false, 0);
        Log.SetSteps(false, 2, false, 0);
        P.OpenEdit();
        Check('boom', 'No', Format(TryBoomList(P)));
        Log.Take();
        Check('batch', 'Yes', Format(TryBatchList(P, 'B2')));
        Check('log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000', Log.Take());
    end;

    // Neighbor: the same without the failed Boom is not measured; main's path.
    [Test]
    procedure Neighbor_ListNoSaveUpdateTrueNoBoom()
    var
        P: TestPage "LT FU List";
    begin
        Seed(false, 0);
        Log.SetSteps(false, 2, false, 0);
        P.OpenEdit();
        Log.Take();
        Check('batch', 'Yes', Format(TryBatchList(P, 'B2')));
        Log.Take();
    end;
}
