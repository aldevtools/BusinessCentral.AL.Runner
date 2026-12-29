codeunit 52200 "NB Lookup Query Format"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('WsOk')]
    procedure LookupOk_Allowed()
    var
        CloseLog: Codeunit "NB Close Log";
        Pg: Page "NB Lookup Ws";
        Answer: Action;
    begin
        CloseLog.Clear();
        Pg.LookupMode(true);
        Answer := Pg.RunModal();
        Check('Q LookupOK;', CloseLog.Get());
    end;

    [Test]
    [HandlerFunctions('WsOk')]
    procedure LookupOk_CloseRaises_NoMessageHandler()
    var
        Pg: Page "NB Lookup Ws";
    begin
        Pg.SetRaises();
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
    end;

    [Test]
    [HandlerFunctions('WsOk,CloseMessage')]
    procedure LookupOk_CloseRaises_MessageHandler()
    var
        CloseLog: Codeunit "NB Close Log";
        Pg: Page "NB Lookup Ws";
        Answer: Action;
    begin
        CloseLog.Clear();
        Pg.SetRaises();
        Pg.LookupMode(true);
        Answer := Pg.RunModal();
        Check('Q LookupOK;Q LookupCancel;', CloseLog.Get());
    end;

    [Test]
    [HandlerFunctions('SubWsOk')]
    procedure LookupOk_SubscriberRaises_NoMessageHandler()
    var
        Pg: Page "NB Lookup Sub Ws";
    begin
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
    end;

    [Test]
    [HandlerFunctions('WsOk')]
    procedure LookupOk_StaticById()
    begin
        if Page.RunModal(Page::"NB Lookup Ws") <> Action::LookupOK then
            Error('not LookupOK');
    end;

    [Test]
    [HandlerFunctions('WsOk')]
    procedure LookupOk_TemporaryRecord()
    var
        TempHead: Record "NB Head" temporary;
    begin
        if Page.RunModal(Page::"NB Lookup Ws", TempHead) <> Action::LookupOK then
            Error('not LookupOK');
    end;

    [Test]
    [HandlerFunctions('WsOk')]
    procedure LookupOk_SecondRunOfOneVariable()
    var
        Pg: Page "NB Lookup Ws";
        First: Action;
        Second: Action;
    begin
        Pg.LookupMode(true);
        First := Pg.RunModal();
        Second := Pg.RunModal();
        Check('LookupOK LookupOK', Format(First) + ' ' + Format(Second));
    end;

    [Test]
    [HandlerFunctions('WsNoOk')]
    procedure LookupOk_AssignedFalseStaysForNextRun()
    var
        Pg: Page "NB Lookup Ws";
        First: Action;
        Second: Action;
    begin
        Pg.LookupMode(true);
        Pg.SetAssignFalse(true);
        First := Pg.RunModal();
        Pg.SetAssignFalse(false);
        Second := Pg.RunModal();
        Check('LookupCancel LookupCancel', Format(First) + ' ' + Format(Second));
    end;

    [Test]
    [HandlerFunctions('WsOk')]
    procedure LookupOk_LookupModeSetInOnOpenPage_VariableNotLookup()
    var
        Pg: Page "NB Lookup Ws";
        Answer: Action;
    begin
        Pg.SetLookupInOpen();
        Answer := Pg.RunModal();
        Check('OK', Format(Answer));
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure LookupOk_CardNoDelete()
    var
        Pg: Page "NB Lookup Card No Delete";
        Answer: Action;
    begin
        Pg.LookupMode(true);
        Answer := Pg.RunModal();
        Check('LookupOK', Format(Answer));
    end;

    [Test]
    [HandlerFunctions('InitModeOk')]
    procedure LookupOk_LookupModeCallInOnInit_Variable()
    var
        Pg: Page "NB Lookup Init Mode Ws";
    begin
        Pg.LookupMode(true);
        Check('LookupOK', Format(Pg.RunModal()));
    end;

    [Test]
    [HandlerFunctions('InitModeRoOk')]
    procedure LookupOk_LookupModeCallInOnInit_Static()
    var
        Head: Record "NB Head";
    begin
        Head.SetRange("No.", 'NONE');
        Check('LookupOK', Format(Page.RunModal(Page::"NB Lookup Init Mode Ro Ws", Head)));
    end;

    [ModalPageHandler]
    procedure InitModeRoOk(var Pg: TestPage "NB Lookup Init Mode Ro Ws")
    begin
        Pg.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ModeOffCancel')]
    procedure LookupOk_ModeOffNoOk_CloseRaises()
    var
        Pg: Page "NB Lookup Mode Off Ws";
    begin
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        Check('MissingUIHandler', GetLastErrorCode());
    end;

    // The rows below cross the earlier rules' answer for OK with this rule's answer, with a quiet and a raising close.
    // Earlier OK, now "no OK", quiet.
    [Test]
    [HandlerFunctions('ModeOffCancel')]
    procedure LookupOk_ModeOffNoOk_CloseQuiet()
    var
        Pg: Page "NB Lookup Mode Off Ws";
        Answer: Action;
    begin
        Pg.SetQuiet();
        Pg.LookupMode(true);
        Answer := Pg.RunModal();
        Check('LookupCancel', Format(Answer));
    end;

    // Earlier "no OK", now OK, raising. The quiet row is `LookupOk_CardNoDelete`.
    [Test]
    [HandlerFunctions('CardOk')]
    procedure LookupOk_CardNoDelete_CloseRaises()
    var
        Pg: Page "NB Lookup Card No Delete";
    begin
        Pg.SetRaises();
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
    end;

    // Earlier refused, now "no OK", raising: the handler asks for OK and then cancels.
    [Test]
    [HandlerFunctions('WsNoOk')]
    procedure LookupOk_RefusedNoOk_CloseRaises()
    var
        Pg: Page "NB Lookup Ws";
    begin
        Pg.SetAssignFalse(true);
        Pg.SetRaisesAlways();
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        Check('MissingUIHandler', GetLastErrorCode());
    end;

    // Earlier refused, now "no OK", quiet.
    [Test]
    [HandlerFunctions('WsNoOk')]
    procedure LookupOk_RefusedNoOk_CloseQuiet()
    var
        Pg: Page "NB Lookup Ws";
        Answer: Action;
    begin
        Pg.SetAssignFalse(true);
        Pg.LookupMode(true);
        Answer := Pg.RunModal();
        Check('LookupCancel', Format(Answer));
    end;

    [ModalPageHandler]
    procedure InitModeOk(var Pg: TestPage "NB Lookup Init Mode Ws")
    begin
        Pg.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ModeOffCancel(var Pg: TestPage "NB Lookup Mode Off Ws")
    begin
        // Business Central has no OK here (corpus PR 3050, `ModeFalse_NoOk`); `main` has one, so its error is caught too.
        asserterror Pg.OK().Invoke();
        Pg.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure WsNoOk(var Pg: TestPage "NB Lookup Ws")
    begin
        asserterror Pg.OK().Invoke();
        Pg.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CardOk(var Pg: TestPage "NB Lookup Card No Delete")
    begin
        Pg.OK().Invoke();
    end;

    [Test]
    procedure Query_TableFilteredItem_FlowColumn()
    var
        Q: Query "NB Table Filtered";
    begin
        Seed();
        Q.Open();
        Check('yes', YesNo(Q.Read()));
        Check('H1', Q.No);
        Check('yes', YesNo(Q.HasSub));
        Check('no', YesNo(Q.Read()));
    end;

    [Test]
    procedure Query_LeftOuterJoin_FlowColumn()
    var
        Q: Query "NB Outer Join";
    begin
        Seed();
        Q.Open();
        Check('yes', YesNo(Q.Read()));
    end;

    [Test]
    procedure Query_SumFlowColumn()
    var
        Q: Query "NB Sum Flow";
    begin
        Seed();
        Q.Open();
        Check('yes', YesNo(Q.Read()));
    end;

    [Test]
    procedure FormatRecord_EnUs()
    var
        Rec: Record "LT OC Row";
    begin
        GlobalLanguage(1033);
        Rec.K := 1;
        Check('yes', YesNo(StrPos(Format(Rec), 'en P Draft') > 0));
    end;

    [Test]
    procedure FormatRecordRef_French_ReadsEnUs()
    var
        Rec: Record "LT OC Row";
        RR: RecordRef;
    begin
        GlobalLanguage(1036);
        Rec.K := 1;
        RR.GetTable(Rec);
        Check('yes', YesNo(StrPos(Format(RR), 'en P Draft') > 0));
    end;

    [Test]
    procedure FormatField_EnUs()
    var
        Rec: Record "LT OC Row";
    begin
        GlobalLanguage(1033);
        Check('en P Draft', Format(Rec.P));
    end;

    [Test]
    procedure FormatRecord_OptionCaptionML_EnUs()
    var
        Rec: Record "NB Ml Row";
    begin
        GlobalLanguage(1033);
        Rec.K := 1;
        Check('yes', YesNo(StrPos(Format(Rec), 'Q one') > 0));
    end;

    local procedure Seed()
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Sub: Record "NB Sub";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Sub.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Insert();
        Line.HeadNo := 'H1';
        Line.LineNo := 1;
        Line.Amount := 5;
        Line.Insert();
        Sub.HeadNo := 'H1';
        Sub.Amount := 3;
        Sub.Insert();
    end;

    local procedure YesNo(Value: Boolean): Text
    begin
        if Value then
            exit('yes');
        exit('no');
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, actual %2', Expected, Actual);
    end;

    [ModalPageHandler]
    procedure WsOk(var Pg: TestPage "NB Lookup Ws")
    begin
        Pg.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure SubWsOk(var Pg: TestPage "NB Lookup Sub Ws")
    begin
        Pg.OK().Invoke();
    end;

    [MessageHandler]
    procedure CloseMessage(Message: Text[1024])
    begin
    end;
}
