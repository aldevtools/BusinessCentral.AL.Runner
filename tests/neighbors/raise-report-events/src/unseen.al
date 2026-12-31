// The printer name comes from a subscriber the test codeunit does not name: what no cell measures after it keeps main's
// answer (no refusal).
codeunit 50422 "RE Unseen State"
{
    SingleInstance = true;

    var
        Name: Text[250];

    procedure SetName(NewName: Text[250])
    begin
        Name := NewName;
    end;

    procedure TakeName() Result: Text[250]
    begin
        Result := Name;
        Name := '';
    end;
}

codeunit 50423 "RE Unseen Printer"
{
    var
        State: Codeunit "RE Unseen State";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    var
        NewName: Text[250];
    begin
        NewName := State.TakeName();
        if NewName <> '' then
            PrinterName := NewName;
    end;
}

codeunit 50424 "RE Ready Printer Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentPrintReady', '', false, false)]
    local procedure PrintReady(ObjectType: Option "Report","Page"; ObjectID: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
        Success := true;
    end;
}

codeunit 50425 "RE Unseen Tests"
{
    Subtype = Test;

    var
        ReportManagement: Codeunit ReportManagement;
        State: Codeunit "RE Unseen State";

    local procedure Seed()
    var
        Row: Record "RE Row";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        State.SetName('PROBE PRINTER');
    end;

    [Test]
    procedure UnseenName_PrintReadyBesideOnPostReport()
    var
        Subs: Codeunit "RE Ready Printer Subs";
    begin
        Seed();
        BindSubscription(Subs);
        Report.Run(Report::"RE With Post");
    end;

    [Test]
    procedure UnseenName_PrintReadySetsSuccess()
    var
        Subs: Codeunit "RE Ready Printer Subs";
    begin
        Seed();
        BindSubscription(Subs);
        Report.Run(Report::"RE Rdlc");
    end;
}
