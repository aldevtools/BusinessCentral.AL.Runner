// Neighbors of round 6 of al-runner PR 11000: a column whose source is a call of a procedure of the report. No cell measures
// the test framework's unhandled dialog (Message, Confirm, StrMenu, Page.RunModal with no handler: MissingUIHandler) or the error a
// handler raises (TestWrapped:<code>) in the call of a column; they keep main's refusal on the head, in a procedure of the report,
// of a table and of a codeunit. A raising StrMenu, ModalPage, Hyperlink, SendNotification or Page handler keeps a code the
// cells list (Dialog): it is told apart by the handler the error left, and keeps main's answer. Also the call on the data item's own record (Row.Method()): no cell measures it, main's answer.
table 64500 "RC6 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Site; Integer) { }
        field(3; Mode; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure TblUi(ForSite: Integer; ForMode: Integer): Text
    begin
        if ForSite <> 2 then
            exit('ok');
        case ForMode of
            1:
                Message('m');
            2:
                if Confirm('q') then;
            3:
                if StrMenu('a,b') = 0 then;
            4:
                Page.RunModal(Page::"RC6 Card");
        end;
        exit('ok');
    end;

    procedure OnRow(ForSite: Integer): Text
    begin
        if ForSite = 4 then
            Error('on the data item record');
        exit('ok');
    end;
}

page 64504 "RC6 Card"
{
    PageType = Card;
    SourceTable = "RC6 Row";
}

codeunit 64501 "RC6 Meth"
{
    procedure CuUi(ForSite: Integer; ForMode: Integer): Text
    begin
        if ForSite <> 3 then
            exit('ok');
        case ForMode of
            1:
                Message('m');
            2:
                if Confirm('q') then;
            3:
                if StrMenu('a,b') = 0 then;
            4:
                Page.RunModal(Page::"RC6 Card");
        end;
        exit('ok');
    end;
}

report 64502 "RC6 Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RC6 Row")
        {
            column(Id; Row.Id) { }
            column(Rep; RepUi(Row.Site, Row.Mode)) { }
            column(Tbl; Tbl.TblUi(Row.Site, Row.Mode)) { }
            column(Cu; Meth.CuUi(Row.Site, Row.Mode)) { }
            column(OnRow; Row.OnRow(Row.Site)) { }
        }
    }

    var
        Tbl: Record "RC6 Row";
        Meth: Codeunit "RC6 Meth";

    procedure RepUi(ForSite: Integer; ForMode: Integer): Text
    begin
        if ForSite <> 1 then
            exit('ok');
        case ForMode of
            1:
                Message('m');
            2:
                if Confirm('q') then;
            3:
                if StrMenu('a,b') = 0 then;
            4:
                Page.RunModal(Page::"RC6 Card");
            5:
                Hyperlink('https://example.com');
            6:
                Notify();
            7:
                Page.Run(Page::"RC6 Card");
        end;
        exit('ok');
    end;

    local procedure Notify()
    var
        N: Notification;
    begin
        N.Message('n');
        N.Send();
    end;
}

codeunit 64503 "RC6 Tests"
{
    Subtype = Test;

    [Test]
    procedure Rep_Message_NoHandler()
    begin
        Check(1, 1);
    end;

    [Test]
    procedure Rep_Confirm_NoHandler()
    begin
        Check(1, 2);
    end;

    [Test]
    procedure Rep_StrMenu_NoHandler()
    begin
        Check(1, 3);
    end;

    [Test]
    procedure Rep_RunModal_NoHandler()
    begin
        Check(1, 4);
    end;

    [Test]
    procedure Tbl_Message_NoHandler()
    begin
        Check(2, 1);
    end;

    [Test]
    procedure Tbl_Confirm_NoHandler()
    begin
        Check(2, 2);
    end;

    [Test]
    procedure Tbl_StrMenu_NoHandler()
    begin
        Check(2, 3);
    end;

    [Test]
    procedure Tbl_RunModal_NoHandler()
    begin
        Check(2, 4);
    end;

    [Test]
    procedure Cu_Message_NoHandler()
    begin
        Check(3, 1);
    end;

    [Test]
    procedure Cu_Confirm_NoHandler()
    begin
        Check(3, 2);
    end;

    [Test]
    procedure Cu_StrMenu_NoHandler()
    begin
        Check(3, 3);
    end;

    [Test]
    procedure Cu_RunModal_NoHandler()
    begin
        Check(3, 4);
    end;

    [Test]
    [HandlerFunctions('MessageRaises')]
    procedure Rep_MessageHandlerRaises()
    begin
        Check(1, 1);
    end;

    [Test]
    [HandlerFunctions('ConfirmRaises')]
    procedure Rep_ConfirmHandlerRaises()
    begin
        Check(1, 2);
    end;

    [Test]
    [HandlerFunctions('MessageRaises')]
    procedure Tbl_MessageHandlerRaises()
    begin
        Check(2, 1);
    end;

    [Test]
    [HandlerFunctions('ConfirmRaises')]
    procedure Tbl_ConfirmHandlerRaises()
    begin
        Check(2, 2);
    end;

    [Test]
    [HandlerFunctions('MessageRaises')]
    procedure Cu_MessageHandlerRaises()
    begin
        Check(3, 1);
    end;

    [Test]
    [HandlerFunctions('ConfirmRaises')]
    procedure Cu_ConfirmHandlerRaises()
    begin
        Check(3, 2);
    end;

    [Test]
    procedure DataItemRecord_Error()
    begin
        Check(4, 0);
    end;

    [Test]
    procedure Control_NoError()
    var
        Row: Record "RC6 Row";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        // The report saves when no column raises: the run reaches the end on both binaries.
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RC6 Report", '', ReportFormat::Xml, OutStr);
    end;

    [MessageHandler]
    procedure MessageRaises(Msg: Text)
    begin
        Error('handler raised');
    end;

    [ConfirmHandler]
    procedure ConfirmRaises(Question: Text; var Reply: Boolean)
    begin
        Error('handler raised');
    end;

    local procedure Check(Site: Integer; Mode: Integer)
    var
        Row: Record "RC6 Row";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Site := Site;
        Row.Mode := Mode;
        Row.Insert();
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"RC6 Report", '', ReportFormat::Xml, OutStr);
        if StrPos(GetLastErrorText(), 'The SourceExpr for report control') <> 1 then
            Error('the error is "%1", expected the wrapped column error (site %2, mode %3)', GetLastErrorText(), Site, Mode);
    end;

    [Test]
    [HandlerFunctions('StrMenuRaises')]
    procedure Rep_StrMenuHandlerRaises()
    begin
        Check(1, 3);
    end;

    [Test]
    [HandlerFunctions('ModalRaises')]
    procedure Rep_ModalPageHandlerRaises()
    begin
        Check(1, 4);
    end;

    [Test]
    [HandlerFunctions('StrMenuRaises')]
    procedure Tbl_StrMenuHandlerRaises()
    begin
        Check(2, 3);
    end;

    [Test]
    [HandlerFunctions('ModalRaises')]
    procedure Tbl_ModalPageHandlerRaises()
    begin
        Check(2, 4);
    end;

    [Test]
    [HandlerFunctions('StrMenuRaises')]
    procedure Cu_StrMenuHandlerRaises()
    begin
        Check(3, 3);
    end;

    [Test]
    [HandlerFunctions('ModalRaises')]
    procedure Cu_ModalPageHandlerRaises()
    begin
        Check(3, 4);
    end;

    [Test]
    [HandlerFunctions('HyperlinkRaises')]
    procedure Rep_HyperlinkHandlerRaises()
    begin
        Check(1, 5);
    end;

    [Test]
    [HandlerFunctions('NotificationRaises')]
    procedure Rep_SendNotificationHandlerRaises()
    begin
        Check(1, 6);
    end;

    [Test]
    [HandlerFunctions('PageRaises')]
    procedure Rep_PageHandlerRaises()
    begin
        Check(1, 7);
    end;

    [StrMenuHandler]
    procedure StrMenuRaises(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Error('strmenu handler');
    end;

    [ModalPageHandler]
    procedure ModalRaises(var P: TestPage "RC6 Card")
    begin
        Error('modal handler');
    end;

    [HyperlinkHandler]
    procedure HyperlinkRaises(Url: Text[1024])
    begin
        Error('hyperlink handler');
    end;

    [SendNotificationHandler]
    procedure NotificationRaises(var N: Notification): Boolean
    begin
        Error('notification handler');
    end;

    [PageHandler]
    procedure PageRaises(var P: TestPage "RC6 Card")
    begin
        Error('page handler');
    end;
}
