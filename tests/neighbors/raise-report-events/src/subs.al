codeunit 50400 "RE Log"
{
    SingleInstance = true;

    var
        Txt: Text;
        Change: Text;

    procedure Start(NewChange: Text)
    begin
        Txt := '';
        Change := NewChange;
    end;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Is(What: Text): Boolean
    begin
        exit(Change = What);
    end;

    procedure Take() R: Text
    begin
        R := Txt;
        Txt := '';
        Change := '';
    end;
}

// The forwards of ReportManagement, always active. Each one changes its value only when the test asked for it.
codeunit 50401 "RE Forward Subs"
{
    var
        Log: Codeunit "RE Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure PrinterName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    begin
        Log.Add('PN' + PrinterName);
        if Log.Is('name') then
            PrinterName := 'PROBE PRINTER';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPaperTrayForReport', '', false, false)]
    local procedure PaperTray(ReportID: Integer; var FirstPage: Integer; var DefaultPage: Integer; var LastPage: Integer)
    begin
        Log.Add(StrSubstNo('TR%1/%2/%3', FirstPage, DefaultPage, LastPage));
        if Log.Is('tray') then begin
            FirstPage := 7;
            DefaultPage := 8;
            LastPage := 9;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterSetupPrinters', '', false, false)]
    local procedure Printers(var Printers: Dictionary of [Text[250], JsonObject])
    var
        Payload: JsonObject;
    begin
        Log.Add(StrSubstNo('SP%1', Printers.Count()));
        if Log.Is('printer') then
            Printers.Add('PROBE PRINTER', Payload);
        if Log.Is('printer with payload') then begin
            Payload.Add('version', 1);
            Printers.Add('PROBE PRINTER', Payload);
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentDownload', '', false, false)]
    local procedure Download(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
        Log.Add(StrSubstNo('DL%1', Format(Success, 0, 9)));
        if Log.Is('success') then
            Success := true;
        if Log.Is('payload') then
            Log.Add(Format(ObjectPayload));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentPrintReady', '', false, false)]
    local procedure PrintReady(ObjectType: Option "Report","Page"; ObjectID: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
        Log.Add(StrSubstNo('PR%1%2', ObjectType, Format(Success, 0, 9)));
    end;
}

codeunit 50403 "RE Print Success Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentPrintReady', '', false, false)]
    local procedure PrintReady(ObjectType: Option "Report","Page"; ObjectID: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
        Success := true;
    end;
}

codeunit 50404 "RE Ready Success Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        TargetStream.WriteText('replaced');
        Success := true;
    end;
}

codeunit 50402 "RE Platform Subs"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "RE Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure PrinterName(ReportID: Integer; var PrinterName: Text[250])
    begin
        Log.Add('GPN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPaperTrayForReport', '', false, false)]
    local procedure PaperTray(ReportID: Integer; var FirstPage: Integer; var DefaultPage: Integer; var LastPage: Integer)
    begin
        Log.Add('GPT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure Printers(var Printers: Dictionary of [Text[250], JsonObject])
    begin
        Log.Add('GSP');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentDownload', '', false, false)]
    local procedure Download(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
        Log.Add('GDL' + Format(Success, 0, 9));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentPrintReady', '', false, false)]
    local procedure PrintReady(ObjectType: Option "Report","Page"; ObjectID: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
        Log.Add('GPR');
    end;
}
