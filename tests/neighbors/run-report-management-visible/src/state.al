// State that the subscribers of ReportManagement read, set after the check before the run, or cleared by the
// selection events of a SaveAs. All of these keep main's answer.
codeunit 50330 "RV Mode"
{
    SingleInstance = true;

    var
        Mode: Integer;

    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;
}

report 50303 "RV Trigger Report"
{
    UsageCategory = None;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RV Row")
        {
            column(No; "No.") { }

            // Mode 2x: the data item takes the state away before the render.
            trigger OnPreDataItem()
            var
                Mode: Codeunit "RV Mode";
            begin
                if Mode.GetMode() div 10 in [2, 5] then
                    RemoveState();
            end;
        }
    }

    // Mode 1x: OnPostReport takes the state away after the render; 3x: and then errors; 4x: errors and the
    // state stays; 5x: errors after the data item took it away.
    trigger OnPostReport()
    var
        Mode: Codeunit "RV Mode";
    begin
        if Mode.GetMode() div 10 in [1, 3] then
            RemoveState();
        if Mode.GetMode() div 10 in [3, 4, 5] then
            Error('RV post');
    end;

    local procedure RemoveState()
    var
        PrinterSelection: Record "Printer Selection";
        ReportLayoutSelection: Record "Report Layout Selection";
        DesignTimeReportSelection: Codeunit "Design-time Report Selection";
    begin
        PrinterSelection.DeleteAll();
        ReportLayoutSelection.DeleteAll();
        DesignTimeReportSelection.ClearLayoutSelection();
    end;

    trigger OnPreReport()
    var
        PrinterSelection: Record "Printer Selection";
        ReportLayoutSelection: Record "Report Layout Selection";
        DesignTimeReportSelection: Codeunit "Design-time Report Selection";
        Mode: Codeunit "RV Mode";
    begin
        case Mode.GetMode() mod 10 of
            1:
                begin
                    PrinterSelection."Report ID" := Report::"RV Trigger Report";
                    PrinterSelection."Printer Name" := 'RV';
                    PrinterSelection.Insert(false);
                end;
            2:
                begin
                    ReportLayoutSelection."Report ID" := Report::"RV Trigger Report";
                    ReportLayoutSelection."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(ReportLayoutSelection."Company Name"));
                    ReportLayoutSelection.Type := ReportLayoutSelection.Type::"RDLC (built-in)";
                    ReportLayoutSelection.Insert(false);
                end;
            3:
                DesignTimeReportSelection.SetSelectedLayout('RV1');
        end;
        // Mode 6x: the run ends before anything renders.
        if Mode.GetMode() div 10 = 6 then
            Error('RV pre');
    end;
}

// Its data item saves "RV Trigger Report", which finds a printer row of its own; no row is ever there for this report.
report 50306 "RV Outer Report"
{
    UsageCategory = None;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RV Row")
        {
            column(No; "No.") { }

            trigger OnPreDataItem()
            var
                TempBlob: Codeunit "Temp Blob";
                OutStr: OutStream;
            begin
                TempBlob.CreateOutStream(OutStr);
                Report.SaveAs(Report::"RV Trigger Report", '', ReportFormat::Xml, OutStr);
            end;
        }
    }
}

// No layout at all: the run raises BC's error before it renders anything.
report 50305 "RV No Layout Report"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RV Row")
        {
            column(No; "No.") { }
        }
    }
}

// The report shape of the temporary-selection rows: two legacy layouts, one data item, no trigger.
report 50304 "RV Legacy Report"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'src/w.docx';
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RV Row")
        {
            column(No; "No.") { }
        }
    }
}

codeunit 50331 "RV Trigger State Tests"
{
    Subtype = Test;

    local procedure Start(NewMode: Integer)
    var
        PrinterSelection: Record "Printer Selection";
        ReportLayoutSelection: Record "Report Layout Selection";
        TenantReportLayout: Record "Tenant Report Layout";
        DesignTimeReportSelection: Codeunit "Design-time Report Selection";
        ReportManagement: Codeunit ReportManagement;
        Mode: Codeunit "RV Mode";
    begin
        PrinterSelection.DeleteAll();
        ReportLayoutSelection.DeleteAll();
        TenantReportLayout.SetFilter("Report ID", '%1|%2', Report::"RV Trigger Report", Report::"RV Legacy Report");
        TenantReportLayout.DeleteAll();
        DesignTimeReportSelection.ClearLayoutSelection();
        Mode.SetMode(NewMode);
    end;

    local procedure Save(Format: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RV Trigger Report", '', Format, OutStr);
    end;

    local procedure HoldWordLayout()
    var
        TenantReportLayout: Record "Tenant Report Layout";
        DesignTimeReportSelection: Codeunit "Design-time Report Selection";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Parts: Codeunit "Temp Blob";
        DataCompression: Codeunit "Data Compression";
        PartOut: OutStream;
        PartIn: InStream;
        Row: Record "RV Row";
    begin
        Parts.CreateOutStream(PartOut);
        PartOut.WriteText('<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body/></w:document>');
        Parts.CreateInStream(PartIn);
        DataCompression.CreateZipArchive();
        DataCompression.AddEntry(PartIn, 'word/document.xml');
        TempBlob.CreateOutStream(OutStr);
        DataCompression.SaveZipArchive(OutStr);
        DataCompression.CloseZipArchive();
        TempBlob.CreateInStream(InStr);
        TenantReportLayout."Report ID" := Report::"RV Legacy Report";
        TenantReportLayout.Name := 'RVUSER';
        TenantReportLayout."Layout Format" := TenantReportLayout."Layout Format"::Word;
        TenantReportLayout.Layout.ImportStream(InStr, 'RVUSER');
        TenantReportLayout.Insert(false);
        DesignTimeReportSelection.SetSelectedLayout('RVUSER');
        Row."No." := 1;
        if Row.Insert() then;
    end;

    local procedure SaveLegacy(Format: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RV Legacy Report", '', Format, OutStr);
    end;

    // The control: nothing set, the run and the save go on.
    [Test]
    procedure NothingSetRun()
    begin
        Start(0);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure NothingSetSaveAsPdf()
    begin
        Start(0);
        Save(ReportFormat::Pdf);
    end;

    // Controls of the error ends; ahead of the refused tests, so no refused step runs before them.
    [Test]
    procedure NothingSetThenErrorRun()
    begin
        Start(40);
        asserterror Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure NothingSetThenErrorSaveAs()
    begin
        Start(40);
        asserterror Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure NothingSetDocumentReadyErrorSaveAs()
    var
        ReadyError: Codeunit "RV Sub Ready Error";
    begin
        Start(0);
        AddRow();
        BindSubscription(ReadyError);
        asserterror Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure PrinterRowFromTriggerRun()
    begin
        Start(1);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure PrinterRowFromTriggerSaveAs()
    begin
        Start(1);
        Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure LayoutRowFromTriggerRun()
    begin
        Start(2);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure LayoutRowFromTriggerSaveAs()
    begin
        Start(2);
        Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure SelectionFromTriggerRun()
    begin
        Start(3);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure SelectionFromTriggerSaveAs()
    begin
        Start(3);
        Save(ReportFormat::Pdf);
    end;

    // State that is there where BC makes the document and gone when the run ends.
    [Test]
    procedure PrinterRowRemovedAfterRun()
    begin
        Start(11);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure PrinterRowRemovedAfterSaveAs()
    begin
        Start(11);
        Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure LayoutRowRemovedAfterRun()
    begin
        Start(12);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure LayoutRowRemovedAfterSaveAs()
    begin
        Start(12);
        Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure SelectionRemovedAfterRun()
    begin
        Start(13);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure SelectionRemovedAfterSaveAs()
    begin
        Start(13);
        Save(ReportFormat::Pdf);
    end;

    // The row of a nested save is no state of the outer run or save.
    [Test]
    procedure NestedReportsPrinterRowRun()
    begin
        Start(1);
        Report.RunModal(Report::"RV Outer Report", false);
    end;

    [Test]
    procedure NestedReportsPrinterRowSaveAs()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Start(1);
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RV Outer Report", '', ReportFormat::Pdf, OutStr);
    end;

    [Test]
    procedure PrinterRowRemovedByDataItemRun()
    begin
        Start(21);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure PrinterRowRemovedByDataItemSaveAs()
    begin
        Start(21);
        Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure PrinterRowRemovedThenErrorRun()
    begin
        Start(31);
        asserterror Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure HeldWordSelectionSaveAsPdf()
    begin
        Start(0);
        HoldWordLayout();
        SaveLegacy(ReportFormat::Pdf);
    end;

    [Test]
    procedure HeldWordSelectionSaveAsWord()
    begin
        Start(0);
        HoldWordLayout();
        SaveLegacy(ReportFormat::Word);
    end;

    [Test]
    procedure HeldWordSelectionSaveAsExcel()
    begin
        Start(0);
        HoldWordLayout();
        SaveLegacy(ReportFormat::Excel);
    end;

    [Test]
    procedure HeldWordSelectionSaveAsHtml()
    begin
        Start(0);
        HoldWordLayout();
        SaveLegacy(ReportFormat::Html);
    end;

    // A save or a run that ends in an error after BC made the document.
    [Test]
    procedure PrinterRowRemovedThenErrorSaveAs()
    begin
        Start(31);
        asserterror Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure PrinterRowStaysThenErrorRun()
    begin
        Start(41);
        asserterror Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure PrinterRowStaysThenErrorSaveAs()
    begin
        Start(41);
        asserterror Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure PrinterRowRemovedByDataItemThenErrorRun()
    begin
        Start(51);
        asserterror Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure PrinterRowRemovedByDataItemThenErrorSaveAs()
    begin
        Start(51);
        asserterror Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure PrinterRowDocumentReadyErrorSaveAs()
    var
        ReadyError: Codeunit "RV Sub Ready Error";
    begin
        Start(1);
        AddRow();
        BindSubscription(ReadyError);
        asserterror Save(ReportFormat::Pdf);
    end;

    [Test]
    procedure PrinterRowPreErrorRun()
    begin
        Start(61);
        asserterror Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure PrinterRowPreErrorSaveAs()
    begin
        Start(61);
        asserterror Save(ReportFormat::Pdf);
    end;

    // The row is gone when the document is made, and the document's subscriber returns or errors.
    [Test]
    procedure PrinterRowRemovedThenDocumentReadyRun()
    var
        Ready: Codeunit "RV Sub Ready";
    begin
        Start(21);
        AddRow();
        BindSubscription(Ready);
        Report.RunModal(Report::"RV Trigger Report", false);
    end;

    [Test]
    procedure PrinterRowRemovedThenDocumentReadyErrorRun()
    var
        ReadyError: Codeunit "RV Sub Ready Error";
    begin
        Start(21);
        AddRow();
        BindSubscription(ReadyError);
        asserterror Report.RunModal(Report::"RV Trigger Report", false);
    end;

    local procedure PrinterRowForNoLayout()
    var
        PrinterSelection: Record "Printer Selection";
    begin
        Start(0);
        PrinterSelection."Report ID" := Report::"RV No Layout Report";
        PrinterSelection."Printer Name" := 'RV';
        PrinterSelection.Insert(false);
    end;

    [Test]
    procedure PrinterRowNoLayoutRun()
    begin
        PrinterRowForNoLayout();
        asserterror Report.Run(Report::"RV No Layout Report", false);
    end;

    [Test]
    procedure PrinterRowNoLayoutRunModal()
    begin
        PrinterRowForNoLayout();
        asserterror Report.RunModal(Report::"RV No Layout Report", false);
    end;

    [Test]
    procedure PrinterRowNoLayoutExecute()
    begin
        PrinterRowForNoLayout();
        asserterror Report.Execute(Report::"RV No Layout Report", '');
    end;

    local procedure AddRow()
    var
        Row: Record "RV Row";
    begin
        Row."No." := 1;
        if Row.Insert() then;
    end;
}

codeunit 50332 "RV Sub Ready Error"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Heard()
    begin
        Error('RV ready');
    end;
}

codeunit 50333 "RV Sub Ready"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Heard()
    begin
    end;
}

// Layout rows of another report, with keys whose order no cell measures (the letter AE ligature): a run asks only
// whether there is a row of its own report. A codeunit of its own per case, as the rows stay.
codeunit 50334 "RV Other Rows Tests"
{
    Subtype = Test;

    [Test]
    procedure OtherReportsLayoutRowsRun()
    var
        Rows: Codeunit "RV Other Rows";
    begin
        Rows.Insert();
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50335 "RV Other Rows Var Tests"
{
    Subtype = Test;

    [Test]
    procedure OtherReportsLayoutRowsRunVisible()
    var
        ReportManagement: Codeunit ReportManagement;
        Rows: Codeunit "RV Other Rows";
    begin
        Rows.Insert();
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50336 "RV Other Rows"
{
    procedure Insert()
    var
        CustomReportLayout: Record "Custom Report Layout";
        Code: Code[20];
    begin
        CustomReportLayout.DeleteAll();
        foreach Code in OtherCodes() do begin
            CustomReportLayout.Init();
            CustomReportLayout.Code := Code;
            CustomReportLayout."Report ID" := Report::"RV Legacy Report";
            CustomReportLayout.Insert(false);
        end;
    end;

    local procedure OtherCodes() Codes: List of [Code[20]]
    begin
        Codes.Add('RVÆ');
        Codes.Add('RVAF');
        Codes.Add('RVZ');
    end;
}
