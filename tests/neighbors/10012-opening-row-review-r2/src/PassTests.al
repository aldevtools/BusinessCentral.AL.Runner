// Shapes measured by corpus PR 1902 (merged on corpus master, not in the pin yet): the open goes on, a First or Last comes
// first and answers as it does on BC. No refused test runs before them in this codeunit.
codeunit 81350 "ORS Pass Tests"
{
    Subtype = Test;

    var
        Seen: Codeunit "ORS Seen";
        FirstId: Integer;

    local procedure Expect(Expected: Integer; Actual: Integer; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('ReqNoRowFirstHandler')]
    procedure Req_NoRow_FirstThenOK()
    begin
        Seen.Reset();
        Seen.Seed();
        Report.RunModal(Report::"ORS Req NoRow", true, false);
        Expect(Seen.Get('expected'), Seen.Get('pre'), 'pre');
    end;

    [Test]
    [HandlerFunctions('ReqNoRowLastHandler')]
    procedure Req_NoRow_LastThenOK()
    begin
        Seen.Reset();
        Seen.Seed();
        Report.RunModal(Report::"ORS Req NoRow", true, false);
        Expect(Seen.Get('expected'), Seen.Get('pre'), 'pre');
    end;

    [Test]
    [HandlerFunctions('ReqChangedFirstHandler')]
    procedure Req_Changed_FirstThenOK()
    begin
        Seen.Reset();
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Changed", true, false);
        Expect(Seen.Get('expected'), Seen.Get('pre'), 'pre');
    end;

    [Test]
    [HandlerFunctions('ReqChangedLastHandler')]
    procedure Req_Changed_LastThenOK()
    begin
        Seen.Reset();
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Changed", true, false);
        Expect(Seen.Get('expected'), Seen.Get('pre'), 'pre');
    end;

    [Test]
    [HandlerFunctions('ReqFilteredFirstHandler')]
    procedure Req_Filtered_FirstThenOK()
    begin
        Seen.Reset();
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Filtered", true, false);
        Expect(Seen.Get('expected'), Seen.Get('pre'), 'pre');
    end;

    [Test]
    [HandlerFunctions('ReqFilteredLastHandler')]
    procedure Req_Filtered_LastThenOK()
    begin
        Seen.Reset();
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Filtered", true, false);
        Expect(Seen.Get('expected'), Seen.Get('pre'), 'pre');
    end;

    [Test]
    procedure CardDbKey_OpenView_First()
    var
        P: TestPage "ORS Card DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.First() then
            Error('First answered false');
        Expect(2, P.IdCtl.AsInteger(), 'First');
        P.Close();
    end;

    [Test]
    procedure CardDbKey_OpenView_Last()
    var
        P: TestPage "ORS Card DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.Last() then
            Error('Last answered false');
        Expect(5, P.IdCtl.AsInteger(), 'Last');
        P.Close();
    end;

    [Test]
    procedure ListDbKey_OpenView_First()
    var
        P: TestPage "ORS List DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.First() then
            Error('First answered false');
        Expect(2, P.IdCtl.AsInteger(), 'First');
        P.Close();
    end;

    [Test]
    procedure ListDbKey_OpenView_Last()
    var
        P: TestPage "ORS List DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.Last() then
            Error('Last answered false');
        Expect(5, P.IdCtl.AsInteger(), 'Last');
        P.Close();
    end;

    [Test]
    procedure CardDbSetKey_OpenView_First()
    var
        P: TestPage "ORS Card DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.First() then
            Error('First answered false');
        Expect(2, P.IdCtl.AsInteger(), 'First');
        P.Close();
    end;

    [Test]
    procedure CardDbSetKey_OpenView_Last()
    var
        P: TestPage "ORS Card DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.Last() then
            Error('Last answered false');
        Expect(5, P.IdCtl.AsInteger(), 'Last');
        P.Close();
    end;

    [Test]
    procedure ListDbSetKey_OpenView_First()
    var
        P: TestPage "ORS List DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.First() then
            Error('First answered false');
        Expect(2, P.IdCtl.AsInteger(), 'First');
        P.Close();
    end;

    [Test]
    procedure ListDbSetKey_OpenView_Last()
    var
        P: TestPage "ORS List DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        if not P.Last() then
            Error('Last answered false');
        Expect(5, P.IdCtl.AsInteger(), 'Last');
        P.Close();
    end;

    [Test]
    procedure WsTempKey_OpenEdit_First()
    var
        P: TestPage "ORS Ws TempKey";
    begin
        Seen.Seed();
        P.OpenEdit();
        if not P.First() then
            Error('First answered false');
        Expect(2, P.IdCtl.AsInteger(), 'First');
        P.Close();
    end;

    [Test]
    procedure WsTempKey_OpenEdit_Last()
    var
        P: TestPage "ORS Ws TempKey";
    begin
        Seen.Seed();
        P.OpenEdit();
        if not P.Last() then
            Error('Last answered false');
        Expect(4, P.IdCtl.AsInteger(), 'Last');
        P.Close();
    end;

    [Test]
    [HandlerFunctions('WsTempKeyModalLastHandler')]
    procedure WsTempKey_RunModal_Last()
    var
        P: Page "ORS Ws TempKey";
    begin
        Seen.Seed();
        P.RunModal();
        Expect(4, FirstId, 'Last');
    end;

    [RequestPageHandler]
    procedure ReqNoRowFirstHandler(var RP: TestRequestPage "ORS Req NoRow")
    begin
        Seen.Put('expected', 1);
        if not RP.First() then
            Error('First answered false');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqNoRowLastHandler(var RP: TestRequestPage "ORS Req NoRow")
    begin
        Seen.Put('expected', 5);
        if not RP.Last() then
            Error('Last answered false');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqChangedFirstHandler(var RP: TestRequestPage "ORS Req Changed")
    begin
        Seen.Put('expected', 1);
        if not RP.First() then
            Error('First answered false');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqChangedLastHandler(var RP: TestRequestPage "ORS Req Changed")
    begin
        Seen.Put('expected', 5);
        if not RP.Last() then
            Error('Last answered false');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqFilteredFirstHandler(var RP: TestRequestPage "ORS Req Filtered")
    begin
        Seen.Put('expected', 2);
        if not RP.First() then
            Error('First answered false');
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqFilteredLastHandler(var RP: TestRequestPage "ORS Req Filtered")
    begin
        Seen.Put('expected', 4);
        if not RP.Last() then
            Error('Last answered false');
        RP.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WsTempKeyModalLastHandler(var P: TestPage "ORS Ws TempKey")
    begin
        if not P.Last() then
            Error('Last answered false');
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ListDbKeyFirstHandler')]
    procedure ListDbKey_RunModal_First()
    var
        P: Page "ORS List DbKey";
    begin
        Seen.Seed();
        P.RunModal();
        Expect(2, FirstId, 'First');
    end;

    [ModalPageHandler]
    procedure ListDbKeyFirstHandler(var P: TestPage "ORS List DbKey")
    begin
        if not P.First() then
            Error('First answered false');
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ListDbKeyLastHandler')]
    procedure ListDbKey_RunModal_Last()
    var
        P: Page "ORS List DbKey";
    begin
        Seen.Seed();
        P.RunModal();
        Expect(5, FirstId, 'Last');
    end;

    [ModalPageHandler]
    procedure ListDbKeyLastHandler(var P: TestPage "ORS List DbKey")
    begin
        if not P.Last() then
            Error('Last answered false');
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ListTempKeyFirstHandler')]
    procedure ListTempKey_RunModal_First()
    var
        P: Page "ORS List TempKey";
    begin
        Seen.Seed();
        P.RunModal();
        Expect(2, FirstId, 'First');
    end;

    [ModalPageHandler]
    procedure ListTempKeyFirstHandler(var P: TestPage "ORS List TempKey")
    begin
        if not P.First() then
            Error('First answered false');
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ListTempKeyLastHandler')]
    procedure ListTempKey_RunModal_Last()
    var
        P: Page "ORS List TempKey";
    begin
        Seen.Seed();
        P.RunModal();
        Expect(4, FirstId, 'Last');
    end;

    [ModalPageHandler]
    procedure ListTempKeyLastHandler(var P: TestPage "ORS List TempKey")
    begin
        if not P.Last() then
            Error('Last answered false');
        FirstId := P.IdCtl.AsInteger();
        P.OK().Invoke();
    end;
}
