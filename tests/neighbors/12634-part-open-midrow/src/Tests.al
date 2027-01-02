codeunit 54040 "NB34 Tests"
{
    Subtype = Test;

    local procedure Seed(Rows: Integer; Position: Integer; OnOpen: Boolean)
    var
        Head: Record "NB34 Head";
        Setup: Codeunit "NB34 Setup";
    begin
        Head.DeleteAll();
        Head."No." := 'A';
        Head.Insert();
        Head."No." := 'B';
        Head.Insert();
        Setup.Set(Rows, Position, OnOpen);
    end;

    [Test]
    procedure FilledOnRowOne()
    var
        Card: TestPage "NB34 Lines Host";
    begin
        Seed(3, 1, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure FilledOnRowThree()
    var
        Card: TestPage "NB34 Lines Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure CardPartOnRowThree()
    var
        Card: TestPage "NB34 Card Part Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure FindRecordOnlyOnRowThree()
    var
        Card: TestPage "NB34 Find Only Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure FilledInHostOnOpenPage()
    var
        Card: TestPage "NB34 Lines Host";
    begin
        Seed(3, 3, true);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure DescendingViewOnRowTwo()
    var
        Card: TestPage "NB34 Desc Host";
    begin
        Seed(3, 2, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure CurrRecordPartOnRowThree()
    var
        Card: TestPage "NB34 Curr Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure PositionedByOwnFindRecord()
    var
        Card: TestPage "NB34 Self Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure TwentyOneRows()
    var
        Card: TestPage "NB34 Lines Host";
    begin
        Seed(21, 21, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure ReadAgainAfterHostMove()
    var
        Card: TestPage "NB34 Lines Host";
    begin
        Seed(3, 1, false);
        Card.OpenView();
        Card.P.First();
        Card.Next();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    procedure TypedThenClose()
    var
        Card: TestPage "NB34 Lines Host";
    begin
        Seed(3, 3, false);
        Card.OpenEdit();
        Card.P.Qty.SetValue(7);
        Card.Close();
    end;

    [Test]
    procedure ClosedByOk()
    var
        Card: TestPage "NB34 Lines Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.OK().Invoke();
    end;

    [Test]
    procedure WorksheetHostOnRowThree()
    var
        Card: TestPage "NB34 Sheet Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('ShutHandler')]
    procedure ModalClosedByPageCode()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        Page.RunModal(Page::"NB34 Lines Host", Head);
    end;

    [ModalPageHandler]
    procedure ShutHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Card.Shut.Invoke();
    end;

    [Test]
    [HandlerFunctions('RaisingHandler')]
    procedure ModalHandlerRaises()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        asserterror Page.RunModal(Page::"NB34 Lines Host", Head);
    end;

    [ModalPageHandler]
    procedure RaisingHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Error('boom');
    end;

    [Test]
    procedure TwoServedParts()
    var
        Card: TestPage "NB34 Two Parts Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure ThreeServedParts()
    var
        Card: TestPage "NB34 Three Parts Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('ClosingHandler')]
    procedure ModalHandlerCallsClose()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        asserterror Page.RunModal(Page::"NB34 Lines Host", Head);
    end;

    [ModalPageHandler]
    procedure ClosingHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('OkHandler')]
    procedure ModalHandlerInvokesOk()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        Page.RunModal(Page::"NB34 Lines Host", Head);
    end;

    [ModalPageHandler]
    procedure OkHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Card.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('LeaveHandler')]
    procedure PageRunLeftOpen()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        Page.Run(Page::"NB34 Lines Host", Head);
    end;

    [Test]
    [HandlerFunctions('CloseInHandler')]
    procedure PageRunHandlerCloses()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        Page.Run(Page::"NB34 Lines Host", Head);
    end;

    [PageHandler]
    procedure CloseInHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('OkInPageHandler')]
    procedure PageRunHandlerInvokesOk()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        Page.Run(Page::"NB34 Lines Host", Head);
    end;

    [PageHandler]
    procedure OkInPageHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Card.OK().Invoke();
    end;

    [PageHandler]
    procedure LeaveHandler(var Card: TestPage "NB34 Lines Host")
    begin
    end;

    [Test]
    [HandlerFunctions('RunRaisingHandler')]
    procedure PageRunHandlerRaises()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        asserterror Page.Run(Page::"NB34 Lines Host", Head);
    end;

    [PageHandler]
    procedure RunRaisingHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Error('boom');
    end;

    [Test]
    procedure NoRowTriggerOnRowThree()
    var
        Card: TestPage "NB34 No Row Trigger Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure BlobPartWalksAndCloses()
    var
        Card: TestPage "NB34 Blob Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        if Card.P.Previous() then
            Error('Previous on the first row answered true');
        Card.P.Next();
        Card.Close();
    end;

    [Test]
    procedure TriggerWritesKeyThenClose()
    var
        Card: TestPage "NB34 Key Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.P.First();
        Card.P.Next();
        Card.Close();
    end;

    [Test]
    procedure TriggerChangesView()
    var
        Card: TestPage "NB34 View Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure PartHiddenAfterOpen()
    var
        Card: TestPage "NB34 Hide Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.Toggle.SetValue(false);
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('VetoedOkHandler')]
    procedure VetoedCloseThenClose()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        Page.RunModal(Page::"NB34 Veto Host", Head);
    end;

    [ModalPageHandler]
    procedure VetoedOkHandler(var Card: TestPage "NB34 Veto Host")
    begin
        Card.OK().Invoke();
    end;

    [Test]
    procedure StoredRowChangedThenClose()
    var
        Row: Record "NB34 Row";
        Card: TestPage "NB34 Stored Host";
    begin
        Seed(3, 3, false);
        Row.DeleteAll();
        Row."Line No." := 1;
        Row.Insert();
        Row."Line No." := 2;
        Row.Insert();
        Row."Line No." := 3;
        Row.Insert();
        Card.OpenView();
        Row.Get(3);
        Row.Qty := 9;
        Row.Modify();
        Card.Close();
    end;

    [Test]
    procedure SecondKeyViewThenClose()
    var
        Card: TestPage "NB34 Sorted Host";
    begin
        Seed(5, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure NarrowViewThenClose()
    var
        Card: TestPage "NB34 Narrow Host";
    begin
        Seed(5, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure NarrowLinkThenClose()
    var
        Card: TestPage "NB34 Linked Host";
    begin
        Seed(5, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure ProviderLinkThenClose()
    var
        Card: TestPage "NB34 Provided Host";
    begin
        Seed(5, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('VetoMoveHandler')]
    procedure VetoedOkMoveThenOk()
    var
        Head: Record "NB34 Head";
    begin
        Seed(3, 3, false);
        Head.Get('A');
        Page.RunModal(Page::"NB34 Veto Host", Head);
    end;

    [ModalPageHandler]
    procedure VetoMoveHandler(var Card: TestPage "NB34 Veto Host")
    begin
        Card.OK().Invoke();
        Card.P.First();
        Card.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('CloseInConfirm')]
    procedure CloseFromConfirmHandler()
    begin
        Seed(3, 3, false);
        GlobalCard.OpenView();
        if Confirm('close') then;
    end;

    [ConfirmHandler]
    procedure CloseInConfirm(Question: Text[1024]; var Reply: Boolean)
    begin
        GlobalCard.Close();
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('CloseInMessage')]
    procedure CloseFromMessageHandler()
    begin
        Seed(3, 3, false);
        GlobalCard.OpenView();
        Message('close');
    end;

    [MessageHandler]
    procedure CloseInMessage(Msg: Text[1024])
    begin
        GlobalCard.Close();
    end;

    [Test]
    procedure VetoedTestCloseThenClose()
    var
        Card: TestPage "NB34 Veto Host";
    begin
        Seed(3, 3, false);
        Card.OpenView();
        Card.Close();
        asserterror Card.Close();
    end;

    [Test]
    [HandlerFunctions('CloseInStrMenu')]
    procedure CloseFromStrMenuHandler()
    begin
        Seed(3, 3, false);
        GlobalCard.OpenView();
        if StrMenu('close') = 0 then;
    end;

    [StrMenuHandler]
    procedure CloseInStrMenu(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        GlobalCard.Close();
        Choice := 1;
    end;

    [Test]
    [HandlerFunctions('CloseInReport')]
    procedure CloseFromReportHandler()
    begin
        Seed(3, 3, false);
        ReportCard.OpenView();
        Commit();
        Report.Run(Report::"NB34 Report");
    end;

    [ReportHandler]
    procedure CloseInReport(var TheReport: Report "NB34 Report")
    begin
        ReportCard.Close();
    end;

    [Test]
    procedure RowOneMovedThenCloseReads()
    var
        Card: TestPage "NB34 Counted Host";
        Reads: Codeunit "NB34 Reads";
        Before: Integer;
    begin
        Seed(3, 1, false);
        Card.OpenView();
        Card.P.Next();
        Card.P.Next();
        Before := Reads.Total();
        Card.Close();
        if Reads.Total() <> Before + 1 then
            Error('close read %1 rows', Reads.Total() - Before);
    end;

    [Test]
    procedure RowOneNoMoveCloseReadsNothing()
    var
        Card: TestPage "NB34 Counted Host";
        Reads: Codeunit "NB34 Reads";
        Before: Integer;
    begin
        Seed(3, 1, false);
        Card.OpenView();
        Before := Reads.Total();
        Card.Close();
        if Reads.Total() <> Before then
            Error('close read %1 rows', Reads.Total() - Before);
    end;

    [Test]
    procedure RowOneTwentyRowsCloseReadsNothing()
    var
        Card: TestPage "NB34 Counted Host";
        Reads: Codeunit "NB34 Reads";
        Before: Integer;
    begin
        Seed(20, 1, false);
        Card.OpenView();
        Card.P.Next();
        Before := Reads.Total();
        Card.Close();
        if Reads.Total() <> Before then
            Error('close read %1 rows', Reads.Total() - Before);
    end;

    [Test]
    [HandlerFunctions('RowOneCloseInStrMenu')]
    procedure RowOneCloseInStrMenuStaysAsBefore()
    var
        Reads: Codeunit "NB34 Reads";
        Before: Integer;
    begin
        Seed(3, 1, false);
        CountedCard.OpenView();
        CountedCard.P.Next();
        Before := Reads.Total();
        if StrMenu('close') = 0 then;
        if Reads.Total() <> Before then
            Error('close read %1 rows', Reads.Total() - Before);
    end;

    [StrMenuHandler]
    procedure RowOneCloseInStrMenu(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        CountedCard.Close();
        Choice := 1;
    end;

    [Test]
    procedure FirstFindSetsAFilter()
    var
        Card: TestPage "NB34 Filtering Host";
    begin
        Seed(5, 3, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    procedure RecOutsideViewBeforeFirstFind()
    var
        Card: TestPage "NB34 Outside Host";
    begin
        Seed(5, 5, false);
        Card.OpenView();
        Card.Close();
    end;

    [Test]
    [HandlerFunctions('RunModalFromRequestPage,RequestOkHandler')]
    procedure ModalOkInsideRequestPageHandler()
    var
    begin
        Seed(3, 3, false);
        Commit();
        Report.RunRequestPage(Report::"NB34 Report");
    end;

    [RequestPageHandler]
    procedure RunModalFromRequestPage(var Request: TestRequestPage "NB34 Report")
    var
        Head: Record "NB34 Head";
    begin
        Head.Get('A');
        Page.RunModal(Page::"NB34 Lines Host", Head);
        Request.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure RequestOkHandler(var Card: TestPage "NB34 Lines Host")
    begin
        Card.OK().Invoke();
    end;

    var
        GlobalCard: TestPage "NB34 Lines Host";
        ReportCard: TestPage "NB34 Lines Host";
        CountedCard: TestPage "NB34 Counted Host";
}
