// The shapes of review 1 of al-runner pull request 12071 that run: `=0`, `=Order`, and a filter on the row shown.

codeunit 50112 "HXR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // InsertAllowed is not set; a control of the extension has a variable as Visible. Next() ends on the new line.
    [Test]
    procedure VisNoIns_EqOrder()
    var
        P: TestPage "HXR VisNoIns";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(DocType, '=Order');
        Ids := P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:1234560' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // The page has OnAfterGetRecord. No BC measurement: the value is that of main.
    [Test]
    procedure RowOwn_NotOrder_HistFalse()
    var
        P: TestPage "HXR RowOwn";
        Line: Record "XA HXG Line";
        Log: Codeunit "XA HXG Log";
        Before: Text;
        Runs: Text;
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.Insert();
        end;
        P.OpenEdit();
        P.Fill.Invoke();
        P.Next();
        P.Filter.SetFilter(DocType, '<>Order');
        Before := Log.Take();
        P.Filter.SetFilter(IsHist, 'false');
        Runs := P.IdCtl.Value() + ':' + Log.Take();
        P.Close();
        if Runs <> '1:' then
            Error('expected 1: was %1 after %2', Runs, Before);
    end;

    // The page has OnAfterGetCurrRecord. No BC measurement: the value is that of main.
    [Test]
    procedure CurrOwn_NotOrder_HistFalse()
    var
        P: TestPage "HXR CurrOwn";
        Line: Record "XA HXG Line";
        Log: Codeunit "XA HXG Log";
        Before: Text;
        Runs: Text;
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.Insert();
        end;
        P.OpenEdit();
        P.Fill.Invoke();
        P.Next();
        P.Filter.SetFilter(DocType, '<>Order');
        Before := Log.Take();
        P.Filter.SetFilter(IsHist, 'false');
        Runs := P.IdCtl.Value() + ':' + Log.Take();
        P.Close();
        if Runs <> '1:' then
            Error('expected 1: was %1 after %2', Runs, Before);
    end;

    // An extension of the page has OnAfterGetRecord. No BC measurement: the value is that of main.
    [Test]
    procedure RowExt_NotOrder_HistFalse()
    var
        P: TestPage "HXR RowExt";
        Line: Record "XA HXG Line";
        Log: Codeunit "XA HXG Log";
        Before: Text;
        Runs: Text;
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.Insert();
        end;
        P.OpenEdit();
        P.Fill.Invoke();
        P.Next();
        P.Filter.SetFilter(DocType, '<>Order');
        Before := Log.Take();
        P.Filter.SetFilter(IsHist, 'false');
        Runs := P.IdCtl.Value() + ':' + Log.Take();
        P.Close();
        if Runs <> '1:' then
            Error('expected 1: was %1 after %2', Runs, Before);
    end;

    // An extension of the page has OnAfterGetCurrRecord. No BC measurement: the value is that of main.
    [Test]
    procedure CurrExt_NotOrder_HistFalse()
    var
        P: TestPage "HXR CurrExt";
        Line: Record "XA HXG Line";
        Log: Codeunit "XA HXG Log";
        Before: Text;
        Runs: Text;
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.Insert();
        end;
        P.OpenEdit();
        P.Fill.Invoke();
        P.Next();
        P.Filter.SetFilter(DocType, '<>Order');
        Before := Log.Take();
        P.Filter.SetFilter(IsHist, 'false');
        Runs := P.IdCtl.Value() + ':' + Log.Take();
        P.Close();
        if Runs <> '1:' then
            Error('expected 1: was %1 after %2', Runs, Before);
    end;

    // Another app subscribes to OnAfterGetCurrRecordEvent of the page. No BC measurement: the value is that of main.
    [Test]
    procedure CurrSub_NotOrder_HistFalse()
    var
        P: TestPage "HXR CurrSub";
        Line: Record "XA HXG Line";
        Log: Codeunit "XA HXG Log";
        Before: Text;
        Runs: Text;
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.Insert();
        end;
        P.OpenEdit();
        P.Fill.Invoke();
        P.Next();
        P.Filter.SetFilter(DocType, '<>Order');
        Before := Log.Take();
        P.Filter.SetFilter(IsHist, 'false');
        Runs := P.IdCtl.Value() + ':' + Log.Take();
        P.Close();
        if Runs <> '1:' then
            Error('expected 1: was %1 after %2', Runs, Before);
    end;

    // No row trigger, no extension and no subscriber of the page.
    [Test]
    procedure RowNone_NotOrder_HistFalse()
    var
        P: TestPage "HXR RowNone";
        Line: Record "XA HXG Line";
        Log: Codeunit "XA HXG Log";
        Before: Text;
        Runs: Text;
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 6 do begin
            Line.Init();
            Line.Id := I;
            Line.Insert();
        end;
        P.OpenEdit();
        P.Fill.Invoke();
        P.Next();
        P.Filter.SetFilter(DocType, '<>Order');
        Before := Log.Take();
        P.Filter.SetFilter(IsHist, 'false');
        Runs := P.IdCtl.Value() + ':' + Log.Take();
        P.Close();
        if Runs <> '1:' then
            Error('expected 1: was %1 after %2', Runs, Before);
    end;

    // A procedure raises the event; only OnOpenPage calls it.
    [Test]
    procedure EvProc_EqZero()
    var
        P: TestPage "HXR EvProc";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // A procedure raises the event; only OnOpenPage calls it.
    [Test]
    procedure EvProc_EqOrder()
    var
        P: TestPage "HXR EvProc";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(DocType, '=Order');
        Ids := P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // A procedure raises the event; OnOpenPage and the OnValidate of a control call it.
    [Test]
    procedure EvValidate_EqZero()
    var
        P: TestPage "HXR EvValidate";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // A procedure raises the event; OnOpenPage and the OnValidate of a control call it.
    [Test]
    procedure EvValidate_EqOrder()
    var
        P: TestPage "HXR EvValidate";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(DocType, '=Order');
        Ids := P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // An OnAfterValidate added by a page extension calls the procedure that raises the event.
    [Test]
    procedure ValModify_EqZero()
    var
        P: TestPage "HXR ValModify";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // An OnAfterValidate added by a page extension calls the procedure that raises the event.
    [Test]
    procedure ValModify_EqOrder()
    var
        P: TestPage "HXR ValModify";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(DocType, '=Order');
        Ids := P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // OnOpenPage of a page extension calls the procedure that raises the event.
    [Test]
    procedure OpenExt_EqZero()
    var
        P: TestPage "HXR OpenExt";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // OnOpenPage of a page extension calls the procedure that raises the event.
    [Test]
    procedure OpenExt_EqOrder()
    var
        P: TestPage "HXR OpenExt";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(DocType, '=Order');
        Ids := P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // An action added by a page extension calls the procedure that raises the event.
    [Test]
    procedure ActExt_EqZero()
    var
        P: TestPage "HXR ActExt";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(IsHist, '=0');
        Ids := P.Filter.GetFilter(IsHist) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // An action added by a page extension calls the procedure that raises the event.
    [Test]
    procedure ActExt_EqOrder()
    var
        P: TestPage "HXR ActExt";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.GoToKey(3);
        P.Filter.SetFilter(DocType, '=Order');
        Ids := P.Filter.GetFilter(DocType) + ':' + P.IdCtl.Value() + ':';
        if P.First() then
            repeat
                Ids += P.IdCtl.Value();
            until not P.Next();
        P.Close();
        if Ids <> ':1:123456' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;
}
