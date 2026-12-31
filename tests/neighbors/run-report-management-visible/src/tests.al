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

    [Test]
    [HandlerFunctions('Request')]
    procedure RunModalTwiceWithRecordPagePrint()
    var
        Row: Record "RV Row";
    begin
        Report.RunModal(Report::"RV Report", true, false, Row);
        Report.RunModal(Report::"RV Report", true, false, Row);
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

    [RequestPageHandler]
    procedure Request(var Page: TestRequestPage "RV Report")
    begin
        Page.Print().Invoke();
    end;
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
