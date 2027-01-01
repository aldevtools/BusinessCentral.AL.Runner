// What later.al shares with the app report-printer-name-events, in an app of its own: its unbound Manual subscribers
// there would change the answer of that app's runs with a binding trigger.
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

codeunit 50435 "PD Download Target"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentDownload', '', false, false)]
    local procedure OnDownload(ObjectId: Integer)
    begin
    end;
}

report 50403 "PD Post"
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
    begin
        Log.Add('PRE');
    end;

    trigger OnPostReport()
    begin
        Log.Add('POST');
    end;

    var
        Log: Codeunit "PN Log";
}
