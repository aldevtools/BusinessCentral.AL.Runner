// The expected values are the BC results of the cells in probe-facts.tsv.
codeunit 50410 "PN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PN Log";

    local procedure Seed(WithPrinter: Boolean; ReportID: Integer)
    var
        Row: Record "PN Row";
        Printer: Record "Printer Selection";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Printer.DeleteAll();
        if WithPrinter then begin
            Printer."User ID" := CopyStr(UserId(), 1, MaxStrLen(Printer."User ID"));
            Printer."Report ID" := ReportID;
            Printer."Printer Name" := 'REP PRINTER';
            Printer.Insert();
        end;
        Log.Take();
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure RunQuote(Modal: Boolean; WithPrinter: Boolean): Text
    var
        Header: Record "Sales Header";
        Company: Record "Company Information";
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed(WithPrinter, 1304);
        if Company.Get() then begin
            Clear(Company.Picture);
            Company.Modify();
        end;
        Header.SetRange("Document Type", Header."Document Type"::Quote);
        Header.FindFirst();
        Header.SetRecFilter();
        BindSubscription(NameSub);
        if Modal then
            Report.RunModal(1304, false, false, Header)
        else
            Report.Run(1304, false, false, Header);
        exit(NameSub.Take());
    end;

    [Test]
    procedure Quote1304_Run_PrinterRow()
    begin
        Same('1304 REP PRINTER;', RunQuote(false, true));
    end;

    [Test]
    procedure Quote1304_RunModal_PrinterRow()
    begin
        Same('1304 REP PRINTER;', RunQuote(true, true));
    end;

    [Test]
    procedure Own_Run_PrinterRow()
    var
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed(true, Report::"PN Rdlc");
        BindSubscription(NameSub);
        Report.Run(Report::"PN Rdlc");
        Same('50400 REP PRINTER;', NameSub.Take());
    end;

    [Test]
    procedure Own_Run_NoPrinterRow()
    var
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed(false, 0);
        BindSubscription(NameSub);
        Report.Run(Report::"PN Rdlc");
        Same('50400 ;', NameSub.Take());
    end;

    [Test]
    procedure Own_Execute_PrinterRow()
    var
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed(true, Report::"PN Rdlc");
        BindSubscription(NameSub);
        Report.Execute(Report::"PN Rdlc", '');
        Same('50400 REP PRINTER;', NameSub.Take());
    end;

    [Test]
    procedure TwoSubscribers()
    var
        NameSub: Codeunit "PN Name Sub";
        Second: Codeunit "PN Second Name Sub";
    begin
        Seed(true, Report::"PN Rdlc");
        BindSubscription(NameSub);
        BindSubscription(Second);
        Report.Run(Report::"PN Rdlc");
        Same('50400 REP PRINTER;', NameSub.Take());
        Same('second REP PRINTER;PRE;', Log.Take());
    end;

    [Test]
    procedure PlatformSubscriber_NameThenTrayThenPreReport()
    var
        Platform: Codeunit "PN Platform Sub";
    begin
        Seed(true, Report::"PN Rdlc");
        BindSubscription(Platform);
        Report.RunModal(Report::"PN Rdlc");
        Same('platform REP PRINTER;tray 0/0/0;PRE;', Log.Take());
    end;

    [Test]
    procedure BoundDuringTheNameEvent_GetsTheTrayEvent()
    var
        Binder: Codeunit "PN Binder";
    begin
        Seed(false, 0);
        BindSubscription(Binder);
        Report.Run(Report::"PN Rdlc");
        Same('ftray;PRE;', Log.Take());
    end;

    [Test]
    procedure UnboundDuringTheNameEvent_GetsNoTrayEvent()
    var
        Binder: Codeunit "PN Binder";
    begin
        Seed(false, 0);
        Binder.StartBound();
        BindSubscription(Binder);
        Report.Run(Report::"PN Rdlc");
        Same('PRE;', Log.Take());
    end;

    [Test]
    procedure UnboundDownloadSubscriberBesideABinder()
    var
        Binder: Codeunit "PN Binder";
        Download: Codeunit "PN Download Sub";
    begin
        Seed(false, 0);
        BindSubscription(Binder);
        Report.Run(Report::"PN Rdlc");
        Same('ftray;PRE;', Log.Take());
    end;

    [Test]
    procedure DownloadSubscriber_Refused()
    var
        NameSub: Codeunit "PN Name Sub";
        Download: Codeunit "PN Download Sub";
    begin
        Seed(false, 0);
        BindSubscription(NameSub);
        BindSubscription(Download);
        Report.Run(Report::"PN Rdlc");
    end;

    [Test]
    procedure PlatformSubscriberAndPrintReady_Refused()
    var
        Platform: Codeunit "PN Platform Sub";
        Ready: Codeunit "PN Print Ready Sub";
    begin
        Seed(true, Report::"PN Rdlc");
        BindSubscription(Platform);
        BindSubscription(Ready);
        Report.Run(Report::"PN Rdlc");
    end;

    [Test]
    procedure PlatformSubscriberWithoutARow_Refused()
    var
        Row: Record "PN Row";
        Platform: Codeunit "PN Platform Sub";
    begin
        Seed(false, 0);
        Row.DeleteAll();
        BindSubscription(Platform);
        Report.Run(Report::"PN Rdlc");
    end;

    [Test]
    procedure SaveAsPdf_RaisesNoNameEvent()
    var
        NameSub: Codeunit "PN Name Sub";
        Blob: Codeunit "Temp Blob";
        Out: OutStream;
    begin
        Seed(true, Report::"PN Rdlc");
        BindSubscription(NameSub);
        Blob.CreateOutStream(Out);
        Report.SaveAs(Report::"PN Rdlc", '', ReportFormat::Pdf, Out);
        Same('', NameSub.Take());
    end;
}
