// The 40 cells of corpus PR 2870 (codeunit "XA HXG Tests", head 274d5d0a482e) with the values Business Central gave.

codeunit 50100 "HXG Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA HXG Log";
        Observer: Codeunit "HXG Observer";

    local procedure Initialize()
    var
        Info: Record "XA HXG Line";
    begin
        Info.DeleteAll();
        Log.Take();
        ClearLastError();
    end;

    local procedure YN(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    [TryFunction]
    local procedure SetPlain(var P: TestPage "XA HXG Host Plain"; OnBool: Boolean; FilterText: Text)
    begin
        if OnBool then
            P.Filter.SetFilter(IsHist, FilterText)
        else
            P.Filter.SetFilter(DocType, FilterText);
    end;

    local procedure OpenPlain(var P: TestPage "XA HXG Host Plain"; Edit: Boolean)
    begin
        Initialize();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure StepPlain(var P: TestPage "XA HXG Host Plain"; StepNo: Text; OnBool: Boolean; FilterText: Text)
    var
        Ok: Boolean;
    begin
        Ok := SetPlain(P, OnBool, FilterText);
        Observer.Observe('set' + StepNo, YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err' + StepNo);
        Observer.Observe('get' + StepNo, P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id' + StepNo, P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure WalkPlain(var P: TestPage "XA HXG Host Plain")
    var
        Ids: Text;
        Guard: Integer;
    begin
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
    end;

    [TryFunction]
    local procedure SetVisExt(var P: TestPage "XA HXG Host VisExt"; OnBool: Boolean; FilterText: Text)
    begin
        if OnBool then
            P.Filter.SetFilter(IsHist, FilterText)
        else
            P.Filter.SetFilter(DocType, FilterText);
    end;

    local procedure OpenVisExt(var P: TestPage "XA HXG Host VisExt"; Edit: Boolean)
    begin
        Initialize();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure StepVisExt(var P: TestPage "XA HXG Host VisExt"; StepNo: Text; OnBool: Boolean; FilterText: Text)
    var
        Ok: Boolean;
    begin
        Ok := SetVisExt(P, OnBool, FilterText);
        Observer.Observe('set' + StepNo, YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err' + StepNo);
        Observer.Observe('get' + StepNo, P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id' + StepNo, P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure WalkVisExt(var P: TestPage "XA HXG Host VisExt")
    var
        Ids: Text;
        Guard: Integer;
    begin
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
    end;

    [TryFunction]
    local procedure SetSubEvent(var P: TestPage "XA HXG Host SubEvent"; OnBool: Boolean; FilterText: Text)
    begin
        if OnBool then
            P.Filter.SetFilter(IsHist, FilterText)
        else
            P.Filter.SetFilter(DocType, FilterText);
    end;

    local procedure OpenSubEvent(var P: TestPage "XA HXG Host SubEvent"; Edit: Boolean)
    begin
        Initialize();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure StepSubEvent(var P: TestPage "XA HXG Host SubEvent"; StepNo: Text; OnBool: Boolean; FilterText: Text)
    var
        Ok: Boolean;
    begin
        Ok := SetSubEvent(P, OnBool, FilterText);
        Observer.Observe('set' + StepNo, YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err' + StepNo);
        Observer.Observe('get' + StepNo, P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id' + StepNo, P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure WalkSubEvent(var P: TestPage "XA HXG Host SubEvent")
    var
        Ids: Text;
        Guard: Integer;
    begin
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
    end;

    [TryFunction]
    local procedure SetSubRow(var P: TestPage "XA HXG Host SubRow"; OnBool: Boolean; FilterText: Text)
    begin
        if OnBool then
            P.Filter.SetFilter(IsHist, FilterText)
        else
            P.Filter.SetFilter(DocType, FilterText);
    end;

    local procedure OpenSubRow(var P: TestPage "XA HXG Host SubRow"; Edit: Boolean)
    begin
        Initialize();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure StepSubRow(var P: TestPage "XA HXG Host SubRow"; StepNo: Text; OnBool: Boolean; FilterText: Text)
    var
        Ok: Boolean;
    begin
        Ok := SetSubRow(P, OnBool, FilterText);
        Observer.Observe('set' + StepNo, YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err' + StepNo);
        Observer.Observe('get' + StepNo, P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id' + StepNo, P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure WalkSubRow(var P: TestPage "XA HXG Host SubRow")
    var
        Ids: Text;
        Guard: Integer;
    begin
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
    end;

    [TryFunction]
    local procedure SetPartOpen(var P: TestPage "XA HXG Host PartOpen"; OnBool: Boolean; FilterText: Text)
    begin
        if OnBool then
            P.Filter.SetFilter(IsHist, FilterText)
        else
            P.Filter.SetFilter(DocType, FilterText);
    end;

    local procedure OpenPartOpen(var P: TestPage "XA HXG Host PartOpen"; Edit: Boolean)
    begin
        Initialize();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure StepPartOpen(var P: TestPage "XA HXG Host PartOpen"; StepNo: Text; OnBool: Boolean; FilterText: Text)
    var
        Ok: Boolean;
    begin
        Ok := SetPartOpen(P, OnBool, FilterText);
        Observer.Observe('set' + StepNo, YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err' + StepNo);
        Observer.Observe('get' + StepNo, P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id' + StepNo, P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure WalkPartOpen(var P: TestPage "XA HXG Host PartOpen")
    var
        Ids: Text;
        Guard: Integer;
    begin
        Observer.Observe('part', P.InfoPart.IdCtl.Value() + ',' + P.InfoPart."XB HXG ShownCtl".Value() + ':' + Log.Take());
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
    end;

    [TryFunction]
    local procedure SetAll(var P: TestPage "XA HXG Host All"; OnBool: Boolean; FilterText: Text)
    begin
        if OnBool then
            P.Filter.SetFilter(IsHist, FilterText)
        else
            P.Filter.SetFilter(DocType, FilterText);
    end;

    local procedure OpenAll(var P: TestPage "XA HXG Host All"; Edit: Boolean)
    begin
        Initialize();
        if Edit then
            P.OpenEdit()
        else
            P.OpenView();
        P.Fill.Invoke();
        P.GoToKey(3);
        Observer.Observe('open', P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure StepAll(var P: TestPage "XA HXG Host All"; StepNo: Text; OnBool: Boolean; FilterText: Text)
    var
        Ok: Boolean;
    begin
        Ok := SetAll(P, OnBool, FilterText);
        Observer.Observe('set' + StepNo, YN(Ok) + ':' + Log.Take());
        if not Ok then
            Observer.ObserveError('err' + StepNo);
        Observer.Observe('get' + StepNo, P.Filter.GetFilter(DocType) + '&' + P.Filter.GetFilter(IsHist));
        Observer.Observe('id' + StepNo, P.IdCtl.Value() + ':' + Log.Take());
    end;

    local procedure WalkAll(var P: TestPage "XA HXG Host All")
    var
        Ids: Text;
        Guard: Integer;
    begin
        Observer.Observe('part', P.InfoPart.IdCtl.Value() + ',' + P.InfoPart."XB HXG ShownCtl".Value() + ':' + Log.Take());
        if P.First() then
            repeat
                Ids += P.IdCtl.Value() + ',';
                Guard += 1;
            until (Guard > 9) or not P.Next();
        Observer.Observe('ids', Ids + ':' + Log.Take());
        P.Close();
    end;

    [Test]
    procedure Plain_Edit_EqZero_Boolean_NoFilter()
    // CLAIM: OpenEdit, host Plain (no extension, no subscriber, no part (control)), SetFilter with =0 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, true);
        StepPlain(P, '1', true, '=0');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure Plain_Edit_EqOne_Boolean_NoFilter()
    // CLAIM: OpenEdit, host Plain (no extension, no subscriber, no part (control)), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, true);
        StepPlain(P, '1', true, '=1');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure Plain_Edit_EqOrder_Enum_NoFilter()
    // CLAIM: OpenEdit, host Plain (no extension, no subscriber, no part (control)), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, true);
        StepPlain(P, '1', false, '=Order');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure Plain_Edit_NotOrder_Enum_FilterNotOrder()
    // CLAIM: OpenEdit, host Plain (no extension, no subscriber, no part (control)), SetFilter with <>Order on the Enum field (a form that applies): no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, true);
        StepPlain(P, '1', false, '<>Order');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '<>1&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,3,4,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure Plain_Edit_EqOrder_AfterNotQuote_FilterNotQuote()
    // CLAIM: OpenEdit, host Plain (no extension, no subscriber, no part (control)), SetFilter with <>Quote and then =Order on the Enum field: no error, the Enum field keeps the filter <>0, the walk gives rows 2,3,5,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, true);
        StepPlain(P, '1', false, '<>Quote');
        StepPlain(P, '2', false, '=Order');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '<>0&');
        Observer.Expect('id1', '2:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '<>0&');
        Observer.Expect('id2', '2:');
        Observer.Expect('ids', '2,3,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure Plain_Edit_EqZero_EqOrder_NotOrder_FilterNotOrder()
    // CLAIM: OpenEdit, host Plain (no extension, no subscriber, no part (control)), SetFilter with =0 on the Boolean field, then =Order and then <>Order on the Enum field: no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, true);
        StepPlain(P, '1', true, '=0');
        StepPlain(P, '2', false, '=Order');
        StepPlain(P, '3', false, '<>Order');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '&');
        Observer.Expect('id2', '1:');
        Observer.Expect('set3', 'Y:');
        Observer.Expect('get3', '<>1&');
        Observer.Expect('id3', '1:');
        Observer.Expect('ids', '1,3,4,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure Plain_View_EqOne_Boolean_NoFilter()
    // CLAIM: OpenView, host Plain (no extension, no subscriber, no part (control)), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, false);
        StepPlain(P, '1', true, '=1');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure Plain_View_EqOrder_Enum_NoFilter()
    // CLAIM: OpenView, host Plain (no extension, no subscriber, no part (control)), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host Plain";
    begin
        OpenPlain(P, false);
        StepPlain(P, '1', false, '=Order');
        WalkPlain(P);
        Observer.Expect('open', '3:');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure VisExt_Edit_EqZero_Boolean_NoFilter()
    // CLAIM: OpenEdit, host VisExt (a page extension whose OnOpenPage sets the variables its controls have as Visible), SetFilter with =0 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host VisExt";
    begin
        OpenVisExt(P, true);
        StepVisExt(P, '1', true, '=0');
        WalkVisExt(P);
        Observer.Expect('open', '3:ExtOpen;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure VisExt_Edit_EqOne_Boolean_NoFilter()
    // CLAIM: OpenEdit, host VisExt (a page extension whose OnOpenPage sets the variables its controls have as Visible), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host VisExt";
    begin
        OpenVisExt(P, true);
        StepVisExt(P, '1', true, '=1');
        WalkVisExt(P);
        Observer.Expect('open', '3:ExtOpen;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure VisExt_Edit_EqOrder_Enum_NoFilter()
    // CLAIM: OpenEdit, host VisExt (a page extension whose OnOpenPage sets the variables its controls have as Visible), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host VisExt";
    begin
        OpenVisExt(P, true);
        StepVisExt(P, '1', false, '=Order');
        WalkVisExt(P);
        Observer.Expect('open', '3:ExtOpen;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure VisExt_Edit_NotOrder_Enum_FilterNotOrder()
    // CLAIM: OpenEdit, host VisExt (a page extension whose OnOpenPage sets the variables its controls have as Visible), SetFilter with <>Order on the Enum field (a form that applies): no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host VisExt";
    begin
        OpenVisExt(P, true);
        StepVisExt(P, '1', false, '<>Order');
        WalkVisExt(P);
        Observer.Expect('open', '3:ExtOpen;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '<>1&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,3,4,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure VisExt_Edit_EqOrder_AfterNotQuote_FilterNotQuote()
    // CLAIM: OpenEdit, host VisExt (a page extension whose OnOpenPage sets the variables its controls have as Visible), SetFilter with <>Quote and then =Order on the Enum field: no error, the Enum field keeps the filter <>0, the walk gives rows 2,3,5,6.
    var
        P: TestPage "XA HXG Host VisExt";
    begin
        OpenVisExt(P, true);
        StepVisExt(P, '1', false, '<>Quote');
        StepVisExt(P, '2', false, '=Order');
        WalkVisExt(P);
        Observer.Expect('open', '3:ExtOpen;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '<>0&');
        Observer.Expect('id1', '2:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '<>0&');
        Observer.Expect('id2', '2:');
        Observer.Expect('ids', '2,3,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure VisExt_Edit_EqZero_EqOrder_NotOrder_FilterNotOrder()
    // CLAIM: OpenEdit, host VisExt (a page extension whose OnOpenPage sets the variables its controls have as Visible), SetFilter with =0 on the Boolean field, then =Order and then <>Order on the Enum field: no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host VisExt";
    begin
        OpenVisExt(P, true);
        StepVisExt(P, '1', true, '=0');
        StepVisExt(P, '2', false, '=Order');
        StepVisExt(P, '3', false, '<>Order');
        WalkVisExt(P);
        Observer.Expect('open', '3:ExtOpen;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '&');
        Observer.Expect('id2', '1:');
        Observer.Expect('set3', 'Y:');
        Observer.Expect('get3', '<>1&');
        Observer.Expect('id3', '1:');
        Observer.Expect('ids', '1,3,4,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure SubEvent_Edit_EqZero_Boolean_NoFilter()
    // CLAIM: OpenEdit, host SubEvent (the page raises two events of its own, in OnOpenPage and in the action; another app subscribes), SetFilter with =0 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host SubEvent";
    begin
        OpenSubEvent(P, true);
        StepSubEvent(P, '1', true, '=0');
        WalkSubEvent(P);
        Observer.Expect('open', '3:EvOpen;EvFill;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure SubEvent_Edit_EqOne_Boolean_NoFilter()
    // CLAIM: OpenEdit, host SubEvent (the page raises two events of its own, in OnOpenPage and in the action; another app subscribes), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host SubEvent";
    begin
        OpenSubEvent(P, true);
        StepSubEvent(P, '1', true, '=1');
        WalkSubEvent(P);
        Observer.Expect('open', '3:EvOpen;EvFill;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure SubEvent_Edit_EqOrder_Enum_NoFilter()
    // CLAIM: OpenEdit, host SubEvent (the page raises two events of its own, in OnOpenPage and in the action; another app subscribes), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host SubEvent";
    begin
        OpenSubEvent(P, true);
        StepSubEvent(P, '1', false, '=Order');
        WalkSubEvent(P);
        Observer.Expect('open', '3:EvOpen;EvFill;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure SubEvent_Edit_NotOrder_Enum_FilterNotOrder()
    // CLAIM: OpenEdit, host SubEvent (the page raises two events of its own, in OnOpenPage and in the action; another app subscribes), SetFilter with <>Order on the Enum field (a form that applies): no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host SubEvent";
    begin
        OpenSubEvent(P, true);
        StepSubEvent(P, '1', false, '<>Order');
        WalkSubEvent(P);
        Observer.Expect('open', '3:EvOpen;EvFill;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '<>1&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,3,4,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure SubEvent_Edit_EqOrder_AfterNotQuote_FilterNotQuote()
    // CLAIM: OpenEdit, host SubEvent (the page raises two events of its own, in OnOpenPage and in the action; another app subscribes), SetFilter with <>Quote and then =Order on the Enum field: no error, the Enum field keeps the filter <>0, the walk gives rows 2,3,5,6.
    var
        P: TestPage "XA HXG Host SubEvent";
    begin
        OpenSubEvent(P, true);
        StepSubEvent(P, '1', false, '<>Quote');
        StepSubEvent(P, '2', false, '=Order');
        WalkSubEvent(P);
        Observer.Expect('open', '3:EvOpen;EvFill;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '<>0&');
        Observer.Expect('id1', '2:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '<>0&');
        Observer.Expect('id2', '2:');
        Observer.Expect('ids', '2,3,5,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure SubEvent_Edit_EqZero_EqOrder_NotOrder_FilterNotOrder()
    // CLAIM: OpenEdit, host SubEvent (the page raises two events of its own, in OnOpenPage and in the action; another app subscribes), SetFilter with =0 on the Boolean field, then =Order and then <>Order on the Enum field: no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host SubEvent";
    begin
        OpenSubEvent(P, true);
        StepSubEvent(P, '1', true, '=0');
        StepSubEvent(P, '2', false, '=Order');
        StepSubEvent(P, '3', false, '<>Order');
        WalkSubEvent(P);
        Observer.Expect('open', '3:EvOpen;EvFill;');
        Observer.Expect('set1', 'Y:');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '&');
        Observer.Expect('id2', '1:');
        Observer.Expect('set3', 'Y:');
        Observer.Expect('get3', '<>1&');
        Observer.Expect('id3', '1:');
        Observer.Expect('ids', '1,3,4,6,:');
        Observer.Verify();
    end;

    [Test]
    procedure SubRow_Edit_EqZero_Boolean_NoFilter()
    // CLAIM: OpenEdit, host SubRow (another app subscribes to OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent of the page), SetFilter with =0 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host SubRow";
    begin
        OpenSubRow(P, true);
        StepSubRow(P, '1', true, '=0');
        WalkSubRow(P);
        Observer.Expect('open', '3:SC:0;SR:1;SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;');
        Observer.Expect('set1', 'Y:SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;SR:4;SR:4;SC:4;SR:5;SR:5;SC:5;SR:6;SR:6;SC:6;');
        Observer.Verify();
    end;

    [Test]
    procedure SubRow_Edit_EqOne_Boolean_NoFilter()
    // CLAIM: OpenEdit, host SubRow (another app subscribes to OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent of the page), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host SubRow";
    begin
        OpenSubRow(P, true);
        StepSubRow(P, '1', true, '=1');
        WalkSubRow(P);
        Observer.Expect('open', '3:SC:0;SR:1;SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;');
        Observer.Expect('set1', 'Y:SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;SR:4;SR:4;SC:4;SR:5;SR:5;SC:5;SR:6;SR:6;SC:6;');
        Observer.Verify();
    end;

    [Test]
    procedure SubRow_Edit_EqOrder_Enum_NoFilter()
    // CLAIM: OpenEdit, host SubRow (another app subscribes to OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent of the page), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host SubRow";
    begin
        OpenSubRow(P, true);
        StepSubRow(P, '1', false, '=Order');
        WalkSubRow(P);
        Observer.Expect('open', '3:SC:0;SR:1;SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;');
        Observer.Expect('set1', 'Y:SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,2,3,4,5,6,:SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;SR:4;SR:4;SC:4;SR:5;SR:5;SC:5;SR:6;SR:6;SC:6;');
        Observer.Verify();
    end;

    [Test]
    procedure SubRow_Edit_NotOrder_Enum_FilterNotOrder()
    // CLAIM: OpenEdit, host SubRow (another app subscribes to OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent of the page), SetFilter with <>Order on the Enum field (a form that applies): no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host SubRow";
    begin
        OpenSubRow(P, true);
        StepSubRow(P, '1', false, '<>Order');
        WalkSubRow(P);
        Observer.Expect('open', '3:SC:0;SR:1;SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;');
        Observer.Expect('set1', 'Y:SR:1;SR:3;SR:4;SR:6;SR:1;SR:1;SC:1;');
        Observer.Expect('get1', '<>1&');
        Observer.Expect('id1', '1:');
        Observer.Expect('ids', '1,3,4,6,:SR:3;SR:3;SC:3;SR:4;SR:4;SC:4;SR:6;SR:6;SC:6;');
        Observer.Verify();
    end;

    [Test]
    procedure SubRow_Edit_EqOrder_AfterNotQuote_FilterNotQuote()
    // CLAIM: OpenEdit, host SubRow (another app subscribes to OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent of the page), SetFilter with <>Quote and then =Order on the Enum field: no error, the Enum field keeps the filter <>0, the walk gives rows 2,3,5,6.
    var
        P: TestPage "XA HXG Host SubRow";
    begin
        OpenSubRow(P, true);
        StepSubRow(P, '1', false, '<>Quote');
        StepSubRow(P, '2', false, '=Order');
        WalkSubRow(P);
        Observer.Expect('open', '3:SC:0;SR:1;SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;');
        Observer.Expect('set1', 'Y:SR:2;SR:3;SR:5;SR:6;SR:2;SR:2;SC:2;');
        Observer.Expect('get1', '<>0&');
        Observer.Expect('id1', '2:');
        Observer.Expect('set2', 'Y:SR:2;SR:3;SR:5;SR:6;SR:2;SR:2;SC:2;');
        Observer.Expect('get2', '<>0&');
        Observer.Expect('id2', '2:');
        Observer.Expect('ids', '2,3,5,6,:SR:3;SR:3;SC:3;SR:5;SR:5;SC:5;SR:6;SR:6;SC:6;');
        Observer.Verify();
    end;

    [Test]
    procedure SubRow_Edit_EqZero_EqOrder_NotOrder_FilterNotOrder()
    // CLAIM: OpenEdit, host SubRow (another app subscribes to OnAfterGetRecordEvent and OnAfterGetCurrRecordEvent of the page), SetFilter with =0 on the Boolean field, then =Order and then <>Order on the Enum field: no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host SubRow";
    begin
        OpenSubRow(P, true);
        StepSubRow(P, '1', true, '=0');
        StepSubRow(P, '2', false, '=Order');
        StepSubRow(P, '3', false, '<>Order');
        WalkSubRow(P);
        Observer.Expect('open', '3:SC:0;SR:1;SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;SR:2;SR:2;SC:2;SR:3;SR:3;SC:3;');
        Observer.Expect('set1', 'Y:SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('set2', 'Y:SR:1;SR:2;SR:3;SR:4;SR:5;SR:6;SR:1;SR:1;SC:1;');
        Observer.Expect('get2', '&');
        Observer.Expect('id2', '1:');
        Observer.Expect('set3', 'Y:SR:1;SR:3;SR:4;SR:6;SR:1;SR:1;SC:1;');
        Observer.Expect('get3', '<>1&');
        Observer.Expect('id3', '1:');
        Observer.Expect('ids', '1,3,4,6,:SR:3;SR:3;SC:3;SR:4;SR:4;SC:4;SR:6;SR:6;SC:6;');
        Observer.Verify();
    end;

    [Test]
    procedure PartOpen_Edit_EqZero_Boolean_NoFilter()
    // CLAIM: OpenEdit, host PartOpen (a FactBox part whose page extension has OnOpenPage and controls with a variable as Visible), SetFilter with =0 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host PartOpen";
    begin
        OpenPartOpen(P, true);
        StepPartOpen(P, '1', true, '=0');
        WalkPartOpen(P);
        Observer.Expect('open', '3:PartExtOpen;P:0;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure PartOpen_Edit_EqOne_Boolean_NoFilter()
    // CLAIM: OpenEdit, host PartOpen (a FactBox part whose page extension has OnOpenPage and controls with a variable as Visible), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host PartOpen";
    begin
        OpenPartOpen(P, true);
        StepPartOpen(P, '1', true, '=1');
        WalkPartOpen(P);
        Observer.Expect('open', '3:PartExtOpen;P:0;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure PartOpen_Edit_EqOrder_Enum_NoFilter()
    // CLAIM: OpenEdit, host PartOpen (a FactBox part whose page extension has OnOpenPage and controls with a variable as Visible), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host PartOpen";
    begin
        OpenPartOpen(P, true);
        StepPartOpen(P, '1', false, '=Order');
        WalkPartOpen(P);
        Observer.Expect('open', '3:PartExtOpen;P:0;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure PartOpen_Edit_NotOrder_Enum_FilterNotOrder()
    // CLAIM: OpenEdit, host PartOpen (a FactBox part whose page extension has OnOpenPage and controls with a variable as Visible), SetFilter with <>Order on the Enum field (a form that applies): no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host PartOpen";
    begin
        OpenPartOpen(P, true);
        StepPartOpen(P, '1', false, '<>Order');
        WalkPartOpen(P);
        Observer.Expect('open', '3:PartExtOpen;P:0;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '<>1&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,3,4,6,:P:3;P:4;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure PartOpen_Edit_EqOrder_AfterNotQuote_FilterNotQuote()
    // CLAIM: OpenEdit, host PartOpen (a FactBox part whose page extension has OnOpenPage and controls with a variable as Visible), SetFilter with <>Quote and then =Order on the Enum field: no error, the Enum field keeps the filter <>0, the walk gives rows 2,3,5,6.
    var
        P: TestPage "XA HXG Host PartOpen";
    begin
        OpenPartOpen(P, true);
        StepPartOpen(P, '1', false, '<>Quote');
        StepPartOpen(P, '2', false, '=Order');
        WalkPartOpen(P);
        Observer.Expect('open', '3:PartExtOpen;P:0;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:2;');
        Observer.Expect('get1', '<>0&');
        Observer.Expect('id1', '2:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '<>0&');
        Observer.Expect('id2', '2:');
        Observer.Expect('part', '2,Order:');
        Observer.Expect('ids', '2,3,5,6,:P:3;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure PartOpen_Edit_EqZero_EqOrder_NotOrder_FilterNotOrder()
    // CLAIM: OpenEdit, host PartOpen (a FactBox part whose page extension has OnOpenPage and controls with a variable as Visible), SetFilter with =0 on the Boolean field, then =Order and then <>Order on the Enum field: no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host PartOpen";
    begin
        OpenPartOpen(P, true);
        StepPartOpen(P, '1', true, '=0');
        StepPartOpen(P, '2', false, '=Order');
        StepPartOpen(P, '3', false, '<>Order');
        WalkPartOpen(P);
        Observer.Expect('open', '3:PartExtOpen;P:0;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '&');
        Observer.Expect('id2', '1:');
        Observer.Expect('set3', 'Y:');
        Observer.Expect('get3', '<>1&');
        Observer.Expect('id3', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,3,4,6,:P:3;P:4;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_Edit_EqZero_Boolean_NoFilter()
    // CLAIM: OpenEdit, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with =0 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, true);
        StepAll(P, '1', true, '=0');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_Edit_EqOne_Boolean_NoFilter()
    // CLAIM: OpenEdit, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, true);
        StepAll(P, '1', true, '=1');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_Edit_EqOrder_Enum_NoFilter()
    // CLAIM: OpenEdit, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, true);
        StepAll(P, '1', false, '=Order');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_Edit_NotOrder_Enum_FilterNotOrder()
    // CLAIM: OpenEdit, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with <>Order on the Enum field (a form that applies): no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, true);
        StepAll(P, '1', false, '<>Order');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '<>1&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,3,4,6,:P:3;P:4;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_Edit_EqOrder_AfterNotQuote_FilterNotQuote()
    // CLAIM: OpenEdit, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with <>Quote and then =Order on the Enum field: no error, the Enum field keeps the filter <>0, the walk gives rows 2,3,5,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, true);
        StepAll(P, '1', false, '<>Quote');
        StepAll(P, '2', false, '=Order');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:2;');
        Observer.Expect('get1', '<>0&');
        Observer.Expect('id1', '2:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '<>0&');
        Observer.Expect('id2', '2:');
        Observer.Expect('part', '2,Order:');
        Observer.Expect('ids', '2,3,5,6,:P:3;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_Edit_EqZero_EqOrder_NotOrder_FilterNotOrder()
    // CLAIM: OpenEdit, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with =0 on the Boolean field, then =Order and then <>Order on the Enum field: no error, the Enum field has the filter <>1, the walk gives rows 1,3,4,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, true);
        StepAll(P, '1', true, '=0');
        StepAll(P, '2', false, '=Order');
        StepAll(P, '3', false, '<>Order');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('set2', 'Y:');
        Observer.Expect('get2', '&');
        Observer.Expect('id2', '1:');
        Observer.Expect('set3', 'Y:');
        Observer.Expect('get3', '<>1&');
        Observer.Expect('id3', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,3,4,6,:P:3;P:4;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_View_EqOne_Boolean_NoFilter()
    // CLAIM: OpenView, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with =1 on the Boolean field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, false);
        StepAll(P, '1', true, '=1');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;

    [Test]
    procedure All_View_EqOrder_Enum_NoFilter()
    // CLAIM: OpenView, host All (the shapes of VisExt, SubEvent and PartOpen together), SetFilter with =Order on the Enum field: no error, both fields keep no filter, the walk gives rows 1,2,3,4,5,6.
    var
        P: TestPage "XA HXG Host All";
    begin
        OpenAll(P, false);
        StepAll(P, '1', false, '=Order');
        WalkAll(P);
        Observer.Expect('open', '3:EvOpen;ExtOpen;PartExtOpen;P:0;EvFill;P:1;P:1;P:2;P:3;');
        Observer.Expect('set1', 'Y:P:1;');
        Observer.Expect('get1', '&');
        Observer.Expect('id1', '1:');
        Observer.Expect('part', '1,Quote:');
        Observer.Expect('ids', '1,2,3,4,5,6,:P:2;P:3;P:4;P:5;P:6;');
        Observer.Verify();
    end;
}
