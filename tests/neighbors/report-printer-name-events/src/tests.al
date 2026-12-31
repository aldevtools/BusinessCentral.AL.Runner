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

    local procedure Base(ReportID: Integer; Route: Integer; WithPrinter: Boolean): Text
    var
        Header: Record "Sales Header";
        Invoice: Record "Sales Invoice Header";
        Company: Record "Company Information";
        NameSub: Codeunit "PN Name Sub";
        Ref: RecordRef;
    begin
        Seed(WithPrinter, ReportID);
        if Company.Get() then begin
            Clear(Company.Picture);
            Company.Modify();
        end;
        case ReportID of
            1302:
                Header.SetRange("Document Type", Header."Document Type"::Order);
            1303:
                Header.SetRange("Document Type", Header."Document Type"::Invoice);
            1304:
                Header.SetRange("Document Type", Header."Document Type"::Quote);
        end;
        if ReportID = 1306 then begin
            Invoice.FindFirst();
            Invoice.SetRecFilter();
            Ref.GetTable(Invoice);
        end else begin
            Header.FindFirst();
            Header.SetRecFilter();
            Ref.GetTable(Header);
        end;
        BindSubscription(NameSub);
        case Route of
            1:
                Report.Run(ReportID, false, false, Ref);
            3:
                Report.RunModal(ReportID, false, false, Ref);
            4:
                Report.Execute(ReportID, '', Ref);
        end;
        exit(NameSub.Take());
    end;

    [Test]
    procedure Quote1304_Run_NoPrinterRow()
    begin
        Same('1304 ;', Base(1304, 1, false));
    end;

    [Test]
    procedure ProForma1302_Run_PrinterRow()
    begin
        Same('1302 REP PRINTER;', Base(1302, 1, true));
    end;

    [Test]
    procedure Draft1303_RunModal_PrinterRow()
    begin
        Same('1303 REP PRINTER;', Base(1303, 3, true));
    end;

    [Test]
    procedure Word_Run_PrinterRow()
    var
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed(true, Report::"PN Word");
        BindSubscription(NameSub);
        Report.Run(Report::"PN Word");
        Same('50401 REP PRINTER;', NameSub.Take());
        Same('PRE;', Log.Take());
    end;

    local procedure Answered(WithPrinter: Boolean; Name: Text): Text
    var
        Answer: Codeunit "PN Answer Sub";
        Last: Codeunit "PN Last Sub";
    begin
        Seed(WithPrinter, Report::"PN Rdlc");
        Answer.Use(Name);
        BindSubscription(Answer);
        BindSubscription(Last);
        Report.Run(Report::"PN Rdlc");
        exit(Log.Take());
    end;

    [Test]
    procedure NameSetBySubscriber()
    begin
        Same('last [SET];PRE;', Answered(false, 'SET'));
    end;

    [Test]
    procedure MaxStrLenOfTheForwardedName()
    var
        MaxLen: Codeunit "PN Max Len Sub";
    begin
        Seed(false, Report::"PN Rdlc");
        BindSubscription(MaxLen);
        Report.Run(Report::"PN Rdlc");
        Same('max 250;PRE;', Log.Take());
    end;

    [Test]
    procedure NameBlankedBySubscriber()
    begin
        Same('last [];PRE;', Answered(true, ''));
    end;

    local procedure AddPrinter(User: Text; ReportID: Integer; Name: Text)
    var
        Printer: Record "Printer Selection";
    begin
        Printer."User ID" := CopyStr(User, 1, MaxStrLen(Printer."User ID"));
        Printer."Report ID" := ReportID;
        Printer."Printer Name" := CopyStr(Name, 1, MaxStrLen(Printer."Printer Name"));
        Printer.Insert();
    end;

    local procedure RowName(): Text
    var
        NameSub: Codeunit "PN Name Sub";
    begin
        BindSubscription(NameSub);
        Report.Run(Report::"PN Rdlc");
        exit(NameSub.Take());
    end;

    [Test]
    procedure PrinterRowOrder()
    var
        Printer: Record "Printer Selection";
    begin
        Seed(false, 0);
        AddPrinter(UserId(), Report::"PN Rdlc", 'P-A');
        AddPrinter('', Report::"PN Rdlc", 'P-B');
        Same('50400 P-A;', RowName());
        Printer.DeleteAll();
        AddPrinter('', Report::"PN Rdlc", 'P-B');
        AddPrinter(UserId(), 0, 'P-C');
        Same('50400 P-B;', RowName());
        Printer.DeleteAll();
        AddPrinter(UserId(), 0, 'P-C');
        AddPrinter('', 0, 'P-D');
        Same('50400 P-C;', RowName());
        Printer.DeleteAll();
        AddPrinter('OTHERUSER', 0, 'P-V');
        Same('50400 ;', RowName());
        Printer.DeleteAll();
        AddPrinter(UserId(), Report::"PN Rdlc", '');
        AddPrinter('', Report::"PN Rdlc", 'P-B');
        Same('50400 ;', RowName());
    end;
}
