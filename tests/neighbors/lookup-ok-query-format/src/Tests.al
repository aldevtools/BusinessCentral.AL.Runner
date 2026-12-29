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
