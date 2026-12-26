// The shapes of review 1 of al-runner pull request 12071 that no cell measures: they refuse as on main.

codeunit 50113 "HXR Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // InsertAllowed is not set; a control of the extension has a variable as Visible. Next() ends on the new line.
    [Test]
    procedure VisNoIns_EqZero()
    var
        P: TestPage "HXR VisNoIns";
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
        if Ids <> ':1:1234560' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // InsertAllowed is not set; another app subscribes to an own event of the page. Next() ends on the new line.
    [Test]
    procedure SubNoIns_EqZero()
    var
        P: TestPage "HXR SubNoIns";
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
        if Ids <> ':1:1234560' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // InsertAllowed is not set; another app subscribes to an own event of the page. Next() ends on the new line.
    [Test]
    procedure SubNoIns_EqOrder()
    var
        P: TestPage "HXR SubNoIns";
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

    // InsertAllowed is not set; the extension of the FactBox has OnOpenPage. Next() ends on the new line.
    [Test]
    procedure PartNoIns_EqZero()
    var
        P: TestPage "HXR PartNoIns";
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
        if Ids <> ':1:1234560' then
            Error('no filter, row 1, then all rows expected; was %1', Ids);
    end;

    // InsertAllowed is not set; the extension of the FactBox has OnOpenPage. Next() ends on the new line.
    [Test]
    procedure PartNoIns_EqOrder()
    var
        P: TestPage "HXR PartNoIns";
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

    // The page raises its event in OnAfterGetRecord.
    [Test]
    procedure EvRow_EqZero()
    var
        P: TestPage "HXR EvRow";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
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

    // The page raises its event in OnAfterGetRecord.
    [Test]
    procedure EvRow_EqOrder()
    var
        P: TestPage "HXR EvRow";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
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

    // The page raises its event in OnAfterGetCurrRecord.
    [Test]
    procedure EvCurr_EqZero()
    var
        P: TestPage "HXR EvCurr";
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

    // The page raises its event in OnAfterGetCurrRecord.
    [Test]
    procedure EvCurr_EqOrder()
    var
        P: TestPage "HXR EvCurr";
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

    // A procedure raises the event; OnOpenPage and OnAfterGetRecord call it.
    [Test]
    procedure EvRowProc_EqZero()
    var
        P: TestPage "HXR EvRowProc";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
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

    // A procedure raises the event; OnOpenPage and OnAfterGetRecord call it.
    [Test]
    procedure EvRowProc_EqOrder()
    var
        P: TestPage "HXR EvRowProc";
        Ids: Text;
    begin
        P.OpenEdit();
        P.Fill.Invoke();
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

    // Another app subscribes to OnAfterGetRecordEvent of the page.
    [Test]
    procedure RowSub_NotOrder_HistFalse()
    var
        P: TestPage "HXR RowSub";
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
}
