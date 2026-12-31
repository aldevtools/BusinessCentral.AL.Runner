table 50300 "RV Row"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

report 50300 "RV Report"
{
    UsageCategory = None;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RV Row")
        {
            column(No; "No.") { }
        }
    }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Dummy; Dummy) { ApplicationArea = All; }
            }
        }
    }

    var
        Dummy: Boolean;
}

codeunit 50300 "RV Visible Tests"
{
    Subtype = Test;

    [Test]
    procedure HasTheVariable()
    var
        ReportManagement: Codeunit ReportManagement;
    begin
    end;

    // Before any refused test: main passes these, and a test after a refused one is flagged.
    [Test]
    procedure SaveAsXml()
    begin
        Save(Report::"RV Report", ReportFormat::Xml);
    end;

    [Test]
    procedure WordSaveAsXml()
    begin
        Save(Report::"RV Word Report", ReportFormat::Xml);
    end;

    [Test]
    procedure RunModalTwiceWithRecordNoPage()
    var
        Row: Record "RV Row";
    begin
        Report.RunModal(Report::"RV Report", false, false, Row);
        Report.RunModal(Report::"RV Report", false, false, Row);
    end;

    [Test]
    procedure RunModalNoPage()
    begin
        Report.RunModal(Report::"RV Report", false);
    end;

    [Test]
    procedure RunStatic()
    begin
        Report.Run(Report::"RV Report", false);
    end;

    [Test]
    procedure RunVariable()
    var
        R: Report "RV Report";
        R2: Report "RV Report";
    begin
        R.UseRequestPage(false);
        R.Run();
        R2.UseRequestPage(false);
        R2.RunModal();
    end;

    [Test]
    procedure ExecuteStatic()
    var
        Parameters: Text;
    begin
        Report.Execute(Report::"RV Report", Parameters);
    end;

    [Test]
    procedure SaveAsPdf()
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"RV Report", '', ReportFormat::Pdf, OutStr);
    end;

    local procedure Save(ReportId: Integer; Format: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', Format, OutStr);
    end;

    [Test]
    procedure SaveAsWordOfRdlc()
    begin
        Save(Report::"RV Report", ReportFormat::Word);
    end;

    [Test]
    procedure SaveAsExcelOfRdlc()
    begin
        Save(Report::"RV Report", ReportFormat::Excel);
    end;

    [Test]
    procedure WordRunModal()
    begin
        Report.RunModal(Report::"RV Word Report", false);
    end;

    [Test]
    procedure WordSaveAsPdf()
    var
        Row: Record "RV Row";
    begin
        Row.Insert();
        Save(Report::"RV Word Report", ReportFormat::Pdf);
    end;

    [Test]
    procedure ExcelRunModal()
    begin
        asserterror Report.RunModal(Report::"RV Excel Report", false);
    end;

    [Test]
    procedure ExcelSaveAsExcel()
    begin
        Save(Report::"RV Excel Report", ReportFormat::Excel);
    end;

    [Test]
    procedure PrinterSelectionOfAnotherReport()
    var
        PrinterSelection: Record "Printer Selection";
    begin
        PrinterSelection."Report ID" := Report::"RV Word Report";
        PrinterSelection."Printer Name" := 'P';
        PrinterSelection.Insert(false);
        Report.RunModal(Report::"RV Report", false);
    end;

}

// The states that keep main's answer, in a codeunit of their own: a refused test flags the ones after it.
codeunit 50325 "RV State Tests"
{
    Subtype = Test;

    var
        ReportManagement: Codeunit ReportManagement;

    local procedure Save(ReportId: Integer; Format: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', Format, OutStr);
    end;

    [Test]
    procedure PrinterSelectionOfAllReports()
    var
        PrinterSelection: Record "Printer Selection";
    begin
        PrinterSelection."Printer Name" := 'P';
        PrinterSelection.Insert(false);
        Report.RunModal(Report::"RV Report", false);
    end;

    [Test]
    procedure PrinterSelectionOfTheReportSaveAs()
    var
        PrinterSelection: Record "Printer Selection";
    begin
        PrinterSelection."Report ID" := Report::"RV Report";
        PrinterSelection."Printer Name" := 'P';
        PrinterSelection.Insert(false);
        Save(Report::"RV Report", ReportFormat::Pdf);
    end;

    [Test]
    procedure CustomReportLayoutRow()
    var
        CustomReportLayout: Record "Custom Report Layout";
    begin
        CustomReportLayout.Code := 'RV1';
        CustomReportLayout."Report ID" := Report::"RV Report";
        CustomReportLayout.Insert(false);
        Report.RunModal(Report::"RV Report", false);
    end;

    [Test]
    procedure ReportLayoutSelectionRow()
    var
        ReportLayoutSelection: Record "Report Layout Selection";
    begin
        ReportLayoutSelection."Report ID" := Report::"RV Report";
        ReportLayoutSelection."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(ReportLayoutSelection."Company Name"));
        ReportLayoutSelection.Type := ReportLayoutSelection.Type::"RDLC (built-in)";
        ReportLayoutSelection.Insert(false);
        Report.RunModal(Report::"RV Report", false);
    end;

    [Test]
    procedure DesignTimeSelectionHeld()
    var
        DesignTimeReportSelection: Codeunit "Design-time Report Selection";
    begin
        DesignTimeReportSelection.SetSelectedLayout('RV1');
        Report.RunModal(Report::"RV Report", false);
        DesignTimeReportSelection.ClearLayoutSelection();
    end;
}

// The platform event GetFilename is not raised: a subscriber the test sees ends the exemption. A codeunit of its own,
// so that no row an earlier test inserts ends it first.
codeunit 50328 "RV Platform Name Var Tests"
{
    Subtype = Test;

    var
        ReportManagement: Codeunit ReportManagement;

    [Test]
    procedure PlatformGetFilenameSubscriber()
    var
        Sub: Codeunit "RV Sub Own Filename";
    begin
        Report.RunModal(Report::"RV Report", false);
        if Sub.Count() <> 0 then
            Error('GetFilename calls: %1', Sub.Count());
    end;
}

// A test that does not see ReportManagement: the run goes on and GetFilename is not raised, as on main.
codeunit 50327 "RV Platform Name Tests"
{
    Subtype = Test;

    [Test]
    procedure PlatformGetFilenameSubscriber()
    var
        Sub: Codeunit "RV Sub Own Filename";
    begin
        Report.RunModal(Report::"RV Report", false);
        if Sub.Count() <> 0 then
            Error('GetFilename calls: %1', Sub.Count());
    end;
}

report 50301 "RV Word Report"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = 'src/w.docx';

    dataset
    {
        dataitem(Row; "RV Row")
        {
            column(No; "No.") { }
        }
    }
}

report 50302 "RV Excel Report"
{
    UsageCategory = None;
    DefaultLayout = Excel;
    ExcelLayout = 'src/x.xlsx';

    dataset
    {
        dataitem(Row; "RV Row")
        {
            column(No; "No.") { }
        }
    }
}

codeunit 50301 "RV PrinterName Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToForwardOfPrinterName()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub PrinterName";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50302 "RV PrinterName No Var Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToForwardWithoutReportManagementVariable()
    var
        Sub: Codeunit "RV Sub PrinterName";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50303 "RV PaperTray Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToForwardOfPaperTray()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub PaperTray";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50304 "RV Printers Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToForwardOfSetupPrinters()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub Printers";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50305 "RV Download Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToForwardOfDownload()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub Download";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50306 "RV Filename Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToUnmeasuredForwardFilename()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub Filename";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50307 "RV Filename No Var Tests"
{
    Subtype = Test;

    [Test]
    procedure UnmeasuredForwardWithoutReportManagementVariable()
    var
        Sub: Codeunit "RV Sub Filename";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50308 "RV SelectCode Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToForwardOfSelectLayoutCode()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub SelectCode";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50309 "RV HasCustom Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToForwardOfHasCustomLayout()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub HasCustom";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50321 "RV Own Platform Tests"
{
    Subtype = Test;

    [Test]
    procedure OwnSubscriberToPrinterEvent()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub Own Platform";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50322 "RV Own Layout Tests"
{
    Subtype = Test;

    [Test]
    procedure OwnSubscriberToLayoutEvent()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub Own Layout";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50323 "RV Merger Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToUnmeasuredForwardMerger()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub Merger";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}

codeunit 50324 "RV PrintReady Tests"
{
    Subtype = Test;

    [Test]
    procedure SubscriberToUnmeasuredForwardPrintReady()
    var
        ReportManagement: Codeunit ReportManagement;
        Sub: Codeunit "RV Sub PrintReady";
    begin
        Report.RunModal(Report::"RV Report", false);
    end;
}
