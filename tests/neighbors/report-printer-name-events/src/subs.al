table 50400 "PN Row"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

report 50400 "PN Rdlc"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('PRE');
    end;
}

codeunit 50400 "PN Log"
{
    SingleInstance = true;

    var
        Txt: Text;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Take() R: Text
    begin
        R := Txt;
        Txt := '';
    end;
}

// The reporter's shape: bound by the test, a global of its own, no ReportManagement variable anywhere.
codeunit 50401 "PN Name Sub"
{
    EventSubscriberInstance = Manual;

    var
        Txt: Text;

    procedure Take(): Text
    begin
        exit(Txt);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    begin
        Txt += StrSubstNo('%1 %2;', ReportID, PrinterName);
    end;
}

codeunit 50402 "PN Second Name Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('second ' + PrinterName);
    end;
}

codeunit 50403 "PN Platform Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('platform ' + PrinterName);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPaperTrayForReport', '', false, false)]
    local procedure OnTray(ReportID: Integer; var FirstPage: Integer; var DefaultPage: Integer; var LastPage: Integer)
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add(StrSubstNo('tray %1/%2/%3', FirstPage, DefaultPage, LastPage));
        FirstPage := -1;
    end;
}

codeunit 50404 "PN Tray Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPaperTrayForReport', '', false, false)]
    local procedure OnTray(ReportID: Integer; var FirstPage: Integer; var DefaultPage: Integer; var LastPage: Integer)
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('ftray');
        FirstPage := 3;
    end;
}

// Binds or unbinds the tray subscriber during the first event of the run.
codeunit 50405 "PN Binder"
{
    EventSubscriberInstance = Manual;

    var
        Tray: Codeunit "PN Tray Sub";
        Unbind: Boolean;

    procedure StartBound()
    begin
        BindSubscription(Tray);
        Unbind := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    begin
        if Unbind then
            UnbindSubscription(Tray)
        else
            BindSubscription(Tray);
    end;
}

codeunit 50406 "PN Print Ready Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentPrintReady', '', false, false)]
    local procedure OnReady(ObjectType: Option "Report","Page"; ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
    end;
}

codeunit 50407 "PN Download Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentDownload', '', false, false)]
    local procedure OnDownload(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var Success: Boolean)
    begin
    end;
}

report 50401 "PN Word"
{
    DefaultLayout = Word;
    WordLayout = 'src/w.docx';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('PRE');
    end;
}

report 50402 "PN Late Binder"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }

    var
        Second: Codeunit "PN Second Name Sub";

    trigger OnPreReport()
    var
        Log: Codeunit "PN Log";
    begin
        BindSubscription(Second);
        Log.Add('PRE');
    end;
}
codeunit 50408 "PN Answer Sub"
{
    EventSubscriberInstance = Manual;

    var
        Answer: Text;

    procedure Use(Name: Text)
    begin
        Answer := Name;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250])
    begin
        PrinterName := CopyStr(Answer, 1, MaxStrLen(PrinterName));
    end;
}

codeunit 50413 "PN Max Len Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250]; PrinterSelection: Record "Printer Selection")
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('max ' + Format(MaxStrLen(PrinterName)));
    end;
}

codeunit 50409 "PN Last Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(ReportID: Integer; var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('last [' + PrinterName + ']');
    end;
}
