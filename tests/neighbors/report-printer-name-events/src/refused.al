// A codeunit of its own: a refused test leaves its manual bindings behind.
codeunit 50411 "PN Edge Tests"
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
    procedure PlatformSubscriberWithoutARow_Error()
    var
        Row: Record "PN Row";
        Platform: Codeunit "PN Platform Sub";
    begin
        Seed(false, 0);
        Row.DeleteAll();
        Commit();
        BindSubscription(Platform);
        asserterror Report.Run(Report::"PN Rdlc");
        if GetLastErrorText() <> 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.' then
            Error('got %1', GetLastErrorText());
    end;

    // Report 1304 and 1306 refuse for CurrReport.FormatRegion on these routes, before and after this change.
    [Test]
    procedure Quote1304_Execute_FormatRegion_Refused()
    var
        Header: Record "Sales Header";
        NameSub: Codeunit "PN Name Sub";
        Ref: RecordRef;
    begin
        Seed(true, 1304);
        Header.SetRange("Document Type", Header."Document Type"::Quote);
        Header.FindFirst();
        Header.SetRecFilter();
        Ref.GetTable(Header);
        BindSubscription(NameSub);
        Report.Execute(1304, '', Ref);
    end;

    [Test]
    procedure Invoice1306_Run_FormatRegion_Refused()
    var
        Invoice: Record "Sales Invoice Header";
        NameSub: Codeunit "PN Name Sub";
    begin
        Seed(false, 0);
        Invoice.FindFirst();
        Invoice.SetRecFilter();
        BindSubscription(NameSub);
        Report.Run(1306, false, false, Invoice);
    end;
}
