// Shapes the head refuses at the first read of the row the page opened on, or does not serve (not measured). Main refuses
// them at the open: both sides do not run them, so none has an entry.
codeunit 81351 "ORS Refused Tests"
{
    Subtype = Test;

    var
        Seen: Codeunit "ORS Seen";
        ReadId: Integer;

    [Test]
    [HandlerFunctions('ReqNoRowReadHandler')]
    procedure Req_NoRow_ReadBeforeMove()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req NoRow", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqNoRowGoToHandler')]
    procedure Req_NoRow_GoToKeyFirst()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req NoRow", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqNoRowOKHandler')]
    procedure Req_NoRow_OKWithoutMove()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req NoRow", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqChangedReadHandler')]
    procedure Req_Changed_ReadBeforeMove()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Changed", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqChangedGoToHandler')]
    procedure Req_Changed_GoToKeyFirst()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Changed", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqChangedOKHandler')]
    procedure Req_Changed_OKWithoutMove()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Changed", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqFilteredReadHandler')]
    procedure Req_Filtered_ReadBeforeMove()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Filtered", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqFilteredGoToHandler')]
    procedure Req_Filtered_GoToKeyFirst()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Filtered", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqFilteredOKHandler')]
    procedure Req_Filtered_OKWithoutMove()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Filtered", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqKeyFirstHandler')]
    procedure Req_Key_FirstThenOK()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req Key", true, false);
    end;

    [Test]
    [HandlerFunctions('ReqNoRowTriggerFirstHandler')]
    procedure Req_NoRowTrigger_FirstThenOK()
    begin
        Seen.Seed();
        Report.RunModal(Report::"ORS Req NoRow Trigger", true, false);
    end;

    [Test]
    procedure CardDbKey_OpenView_ReadBeforeMove()
    var
        P: TestPage "ORS Card DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure CardDbKey_OpenView_GoToKeyThenRead()
    var
        P: TestPage "ORS Card DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        P.GoToKey(3);
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure ListDbKey_OpenView_ReadBeforeMove()
    var
        P: TestPage "ORS List DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure ListDbKey_OpenView_GoToKeyThenRead()
    var
        P: TestPage "ORS List DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        P.GoToKey(3);
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure CardDbSetKey_OpenView_ReadBeforeMove()
    var
        P: TestPage "ORS Card DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure CardDbSetKey_OpenView_GoToKeyThenRead()
    var
        P: TestPage "ORS Card DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        P.GoToKey(3);
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure ListDbSetKey_OpenView_ReadBeforeMove()
    var
        P: TestPage "ORS List DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure ListDbSetKey_OpenView_GoToKeyThenRead()
    var
        P: TestPage "ORS List DbSetKey";
    begin
        Seen.Seed();
        P.OpenView();
        P.GoToKey(3);
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure WsTempKey_OpenEdit_ReadBeforeMove()
    var
        P: TestPage "ORS Ws TempKey";
    begin
        Seen.Seed();
        P.OpenEdit();
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure WsTempKey_OpenEdit_GoToKeyThenRead()
    var
        P: TestPage "ORS Ws TempKey";
    begin
        Seen.Seed();
        P.OpenEdit();
        P.GoToKey(3);
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure WsDbKey_OpenView_FirstThenRead()
    var
        P: TestPage "ORS Ws DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        P.First();
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure CardDbKeyTrigger_OpenView_FirstThenRead()
    var
        P: TestPage "ORS Card DbKey Trigger";
    begin
        Seen.Seed();
        P.OpenView();
        P.First();
        ReadId := P.IdCtl.AsInteger();
    end;

    [Test]
    procedure CardDbKeyPart_OpenView_FirstThenRead()
    var
        P: TestPage "ORS Card DbKey Part";
    begin
        Seen.Seed();
        P.OpenView();
        P.First();
        ReadId := P.IdCtl.AsInteger();
    end;

    [RequestPageHandler]
    procedure ReqNoRowReadHandler(var RP: TestRequestPage "ORS Req NoRow")
    begin
        ReadId := RP.IdCtl.AsInteger();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqNoRowGoToHandler(var RP: TestRequestPage "ORS Req NoRow")
    begin
        RP.GoToKey(3);
        ReadId := RP.IdCtl.AsInteger();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqNoRowOKHandler(var RP: TestRequestPage "ORS Req NoRow")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqChangedReadHandler(var RP: TestRequestPage "ORS Req Changed")
    begin
        ReadId := RP.IdCtl.AsInteger();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqChangedGoToHandler(var RP: TestRequestPage "ORS Req Changed")
    begin
        RP.GoToKey(3);
        ReadId := RP.IdCtl.AsInteger();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqChangedOKHandler(var RP: TestRequestPage "ORS Req Changed")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqFilteredReadHandler(var RP: TestRequestPage "ORS Req Filtered")
    begin
        ReadId := RP.IdCtl.AsInteger();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqFilteredGoToHandler(var RP: TestRequestPage "ORS Req Filtered")
    begin
        RP.GoToKey(3);
        ReadId := RP.IdCtl.AsInteger();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqFilteredOKHandler(var RP: TestRequestPage "ORS Req Filtered")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqKeyFirstHandler(var RP: TestRequestPage "ORS Req Key")
    begin
        RP.First();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReqNoRowTriggerFirstHandler(var RP: TestRequestPage "ORS Req NoRow Trigger")
    begin
        RP.First();
        RP.OK().Invoke();
    end;

    [Test]
    procedure CardDbKey_OpenView_CloseWithoutMove()
    var
        P: TestPage "ORS Card DbKey";
    begin
        Seen.Seed();
        P.OpenView();
        P.Close();
    end;

    [Test]
    [HandlerFunctions('WsTempKeyErrorHandler')]
    procedure WsTempKey_RunModal_HandlerErrorThenGetRecord()
    var
        P: Page "ORS Ws TempKey";
        Row: Record "ORS Row" temporary;
    begin
        Seen.Seed();
        asserterror P.RunModal();
        P.GetRecord(Row);
        ReadId := Row.Id;
    end;

    [ModalPageHandler]
    procedure WsTempKeyErrorHandler(var P: TestPage "ORS Ws TempKey")
    begin
        Error('stop');
    end;
}
