// One subscriber codeunit per counter shape: a test codeunit sees only the one it declares.
codeunit 50310 "RV Sub PrinterName"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50311 "RV Sub PaperTray"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPaperTrayForReport', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50312 "RV Sub Printers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterSetupPrinters', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50313 "RV Sub Download"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentDownload', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50314 "RV Sub Filename"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50315 "RV Sub SelectCode"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnSelectReportLayoutCode', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50316 "RV Sub HasCustom"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterHasCustomLayout', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50317 "RV Sub Own Platform"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50318 "RV Sub Own Layout"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'HasCustomLayout', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50319 "RV Sub Merger"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnCustomDocumentMergerEx', '', false, false)]
    local procedure Heard()
    begin
    end;
}

codeunit 50326 "RV Sub Own Filename"
{
    SingleInstance = true;

    var
        Calls: Integer;

    procedure Count(): Integer
    begin
        exit(Calls);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure Heard()
    begin
        Calls += 1;
    end;
}

codeunit 50320 "RV Sub PrintReady"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentPrintReady', '', false, false)]
    local procedure Heard()
    begin
    end;
}
