// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveaspdf-method
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-object
// Scope: OnPrem (the SaveAs file forms Report.SaveAsPdf, SaveAsXml, SaveAsExcel, SaveAsWord and SaveAsHtml have Scope OnPrem; so has TemporaryPath)
// Fixtures used: Probe Observer (69160)
// local object: the table 98162, the codeunit 98163, the reports 98164-98167 and the test codeunit 98170 of this file.
// Probe (al-runtime issues 6924 and 10990, a partner suite): follow-up of ColumnSourceErrorsArgs.al and ColumnSourceErrorsFormats.al in the
//   Cloud app, which measured an error raised while a column source is evaluated as Report.SaveAs into a stream. This file measures the
//   file forms of the same save: the static Report.SaveAs<Format>(ReportId, FileName) and the same call on a report variable
//   (Rep.SaveAs<Format>(FileName)), for the formats Pdf, Xml, Excel, Word and Html, on a report without a layout, an RDLC report
//   without a layout file, an RDLC report with a layout file and a processing-only report; each as a statement and as Ok := ... in a TryFunction.
//   Cells File_<Report>_<Format>_<Static|Var>.
// Result (measured on BC 27.5, 28.5 and 29.0, all alike): the file forms answer like the stream form of ColumnSourceErrorsFormats.al:
//   Xml raises the column error for a report without a layout, an RDLC report without a file and an RDLC report with a file; Pdf,
//   Excel and Word raise the column error for the report with a file and ReportNoLayout for the first two; Html raises
//   ReportUnsupportedFormat for the report with a file and ReportNoLayout for the first two; a processing-only report raises ReportProcessingOnly for every
//   format; no file is written. As a statement the call raises; Ok := ... answers false and leaves the error as the last error.
// BC versions: 27-29

table 98162 "RPT ColErr File Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Mode; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 98163 "RPT ColErr File Meth"
{
    procedure Fail(Mode: Integer; No: Integer): Text
    begin
        if Mode = 2 then
            Error('Literal failure');
        exit('Value ' + Format(No));
    end;
}

report 98164 "RPT ColErr File NoLayout"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr File Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr File Meth";
}

report 98165 "RPT ColErr File RdlcNoFile"
{
    DefaultLayout = RDLC;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr File Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr File Meth";
}

report 98166 "RPT ColErr File ProcOnly"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr File Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr File Meth";
}

report 98167 "RPT ColErr File RdlcFile"
{
    RDLCLayout = './reports/RceColErrFile.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr File Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Fail(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr File Meth";
}

codeunit 98170 "RPT ColErr File Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Initialize(Mode: Integer)
    var
        Row: Record "RPT ColErr File Row";
    begin
        Row.DeleteAll();
        Observer.Discard();
        Row.Init();
        Row.Id := 1;
        Row.Mode := Mode;
        Row.Insert();
    end;

    local procedure FileName(Ext: Text): Text
    var
        Name: Text;
    begin
        Name := TemporaryPath() + 'RptColErrFile.' + Ext;
        if File.Exists(Name) then
            File.Erase(Name);
        exit(Name);
    end;

    local procedure Tail(Name: Text; Done: Boolean; Target: Text)
    begin
        Observer.Observe(Name + '|try', Format(Done));
        Observer.ObserveError(Name);
        Observer.Observe(Name + '|file', Format(File.Exists(Target)));
        if File.Exists(Target) then
            File.Erase(Target);
    end;

    [TryFunction]
    local procedure TryStatic_NoLayout_Pdf(Target: Text)
    begin
        Report.SaveAsPdf(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_NoLayout_Pdf(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsPdf(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryVar_NoLayout_Pdf(Target: Text)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Rep.SaveAsPdf(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_NoLayout_Pdf(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Ok := Rep.SaveAsPdf(Target);
    end;



    [TryFunction]
    local procedure TryStatic_NoLayout_Xml(Target: Text)
    begin
        Report.SaveAsXml(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_NoLayout_Xml(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsXml(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryVar_NoLayout_Xml(Target: Text)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Rep.SaveAsXml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_NoLayout_Xml(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Ok := Rep.SaveAsXml(Target);
    end;



    [TryFunction]
    local procedure TryStatic_NoLayout_Excel(Target: Text)
    begin
        Report.SaveAsExcel(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_NoLayout_Excel(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsExcel(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryVar_NoLayout_Excel(Target: Text)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Rep.SaveAsExcel(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_NoLayout_Excel(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Ok := Rep.SaveAsExcel(Target);
    end;



    [TryFunction]
    local procedure TryStatic_NoLayout_Word(Target: Text)
    begin
        Report.SaveAsWord(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_NoLayout_Word(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsWord(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryVar_NoLayout_Word(Target: Text)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Rep.SaveAsWord(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_NoLayout_Word(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Ok := Rep.SaveAsWord(Target);
    end;



    [TryFunction]
    local procedure TryStatic_NoLayout_Html(Target: Text)
    begin
        Report.SaveAsHtml(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_NoLayout_Html(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsHtml(Report::"RPT ColErr File NoLayout", Target);
    end;

    [TryFunction]
    local procedure TryVar_NoLayout_Html(Target: Text)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Rep.SaveAsHtml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_NoLayout_Html(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File NoLayout";
    begin
        Ok := Rep.SaveAsHtml(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcNoFile_Pdf(Target: Text)
    begin
        Report.SaveAsPdf(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcNoFile_Pdf(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsPdf(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcNoFile_Pdf(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Rep.SaveAsPdf(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcNoFile_Pdf(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Ok := Rep.SaveAsPdf(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcNoFile_Xml(Target: Text)
    begin
        Report.SaveAsXml(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcNoFile_Xml(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsXml(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcNoFile_Xml(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Rep.SaveAsXml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcNoFile_Xml(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Ok := Rep.SaveAsXml(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcNoFile_Excel(Target: Text)
    begin
        Report.SaveAsExcel(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcNoFile_Excel(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsExcel(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcNoFile_Excel(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Rep.SaveAsExcel(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcNoFile_Excel(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Ok := Rep.SaveAsExcel(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcNoFile_Word(Target: Text)
    begin
        Report.SaveAsWord(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcNoFile_Word(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsWord(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcNoFile_Word(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Rep.SaveAsWord(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcNoFile_Word(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Ok := Rep.SaveAsWord(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcNoFile_Html(Target: Text)
    begin
        Report.SaveAsHtml(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcNoFile_Html(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsHtml(Report::"RPT ColErr File RdlcNoFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcNoFile_Html(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Rep.SaveAsHtml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcNoFile_Html(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcNoFile";
    begin
        Ok := Rep.SaveAsHtml(Target);
    end;



    [TryFunction]
    local procedure TryStatic_ProcOnly_Pdf(Target: Text)
    begin
        Report.SaveAsPdf(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_ProcOnly_Pdf(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsPdf(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryVar_ProcOnly_Pdf(Target: Text)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Rep.SaveAsPdf(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_ProcOnly_Pdf(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Ok := Rep.SaveAsPdf(Target);
    end;



    [TryFunction]
    local procedure TryStatic_ProcOnly_Xml(Target: Text)
    begin
        Report.SaveAsXml(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_ProcOnly_Xml(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsXml(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryVar_ProcOnly_Xml(Target: Text)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Rep.SaveAsXml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_ProcOnly_Xml(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Ok := Rep.SaveAsXml(Target);
    end;



    [TryFunction]
    local procedure TryStatic_ProcOnly_Excel(Target: Text)
    begin
        Report.SaveAsExcel(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_ProcOnly_Excel(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsExcel(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryVar_ProcOnly_Excel(Target: Text)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Rep.SaveAsExcel(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_ProcOnly_Excel(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Ok := Rep.SaveAsExcel(Target);
    end;



    [TryFunction]
    local procedure TryStatic_ProcOnly_Word(Target: Text)
    begin
        Report.SaveAsWord(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_ProcOnly_Word(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsWord(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryVar_ProcOnly_Word(Target: Text)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Rep.SaveAsWord(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_ProcOnly_Word(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Ok := Rep.SaveAsWord(Target);
    end;



    [TryFunction]
    local procedure TryStatic_ProcOnly_Html(Target: Text)
    begin
        Report.SaveAsHtml(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_ProcOnly_Html(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsHtml(Report::"RPT ColErr File ProcOnly", Target);
    end;

    [TryFunction]
    local procedure TryVar_ProcOnly_Html(Target: Text)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Rep.SaveAsHtml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_ProcOnly_Html(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File ProcOnly";
    begin
        Ok := Rep.SaveAsHtml(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcFile_Pdf(Target: Text)
    begin
        Report.SaveAsPdf(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcFile_Pdf(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsPdf(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcFile_Pdf(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Rep.SaveAsPdf(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcFile_Pdf(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Ok := Rep.SaveAsPdf(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcFile_Xml(Target: Text)
    begin
        Report.SaveAsXml(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcFile_Xml(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsXml(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcFile_Xml(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Rep.SaveAsXml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcFile_Xml(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Ok := Rep.SaveAsXml(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcFile_Excel(Target: Text)
    begin
        Report.SaveAsExcel(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcFile_Excel(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsExcel(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcFile_Excel(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Rep.SaveAsExcel(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcFile_Excel(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Ok := Rep.SaveAsExcel(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcFile_Word(Target: Text)
    begin
        Report.SaveAsWord(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcFile_Word(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsWord(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcFile_Word(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Rep.SaveAsWord(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcFile_Word(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Ok := Rep.SaveAsWord(Target);
    end;



    [TryFunction]
    local procedure TryStatic_RdlcFile_Html(Target: Text)
    begin
        Report.SaveAsHtml(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryStaticOk_RdlcFile_Html(Target: Text; var Ok: Boolean)
    begin
        Ok := Report.SaveAsHtml(Report::"RPT ColErr File RdlcFile", Target);
    end;

    [TryFunction]
    local procedure TryVar_RdlcFile_Html(Target: Text)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Rep.SaveAsHtml(Target);
    end;

    [TryFunction]
    local procedure TryVarOk_RdlcFile_Html(Target: Text; var Ok: Boolean)
    var
        Rep: Report "RPT ColErr File RdlcFile";
    begin
        Ok := Rep.SaveAsHtml(Target);
    end;



























    [Test]
    procedure File_NoLayout_Pdf_Static()
    // CLAIM: Report.SaveAsPdf(ReportId, FileName) of the report RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryStatic_NoLayout_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_NoLayout_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Pdf_Var()
    // CLAIM: SaveAsPdf(FileName) on a report variable of RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryVar_NoLayout_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_NoLayout_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Excel_Static()
    // CLAIM: Report.SaveAsExcel(ReportId, FileName) of the report RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryStatic_NoLayout_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_NoLayout_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Excel_Var()
    // CLAIM: SaveAsExcel(FileName) on a report variable of RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryVar_NoLayout_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_NoLayout_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Word_Static()
    // CLAIM: Report.SaveAsWord(ReportId, FileName) of the report RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryStatic_NoLayout_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_NoLayout_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Word_Var()
    // CLAIM: SaveAsWord(FileName) on a report variable of RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryVar_NoLayout_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_NoLayout_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Html_Static()
    // CLAIM: Report.SaveAsHtml(ReportId, FileName) of the report RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryStatic_NoLayout_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_NoLayout_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Html_Var()
    // CLAIM: SaveAsHtml(FileName) on a report variable of RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryVar_NoLayout_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_NoLayout_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98164 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Pdf_Static()
    // CLAIM: Report.SaveAsPdf(ReportId, FileName) of the report RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryStatic_ProcOnly_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_ProcOnly_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Pdf_Var()
    // CLAIM: SaveAsPdf(FileName) on a report variable of RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryVar_ProcOnly_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_ProcOnly_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Pdf_Static()
    // CLAIM: Report.SaveAsPdf(ReportId, FileName) of the report RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcFile_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcFile_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Pdf_Var()
    // CLAIM: SaveAsPdf(FileName) on a report variable of RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryVar_RdlcFile_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcFile_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Excel_Static()
    // CLAIM: Report.SaveAsExcel(ReportId, FileName) of the report RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcFile_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcFile_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Excel_Var()
    // CLAIM: SaveAsExcel(FileName) on a report variable of RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryVar_RdlcFile_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcFile_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Word_Static()
    // CLAIM: Report.SaveAsWord(ReportId, FileName) of the report RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcFile_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcFile_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Word_Var()
    // CLAIM: SaveAsWord(FileName) on a report variable of RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryVar_RdlcFile_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcFile_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Xml_Static()
    // CLAIM: Report.SaveAsXml(ReportId, FileName) of the report RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryStatic_NoLayout_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_NoLayout_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_NoLayout_Xml_Var()
    // CLAIM: SaveAsXml(FileName) on a report variable of RPT ColErr File NoLayout (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryVar_NoLayout_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_NoLayout_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Pdf_Static()
    // CLAIM: Report.SaveAsPdf(ReportId, FileName) of the report RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcNoFile_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcNoFile_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Pdf_Var()
    // CLAIM: SaveAsPdf(FileName) on a report variable of RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('pdf');
        ClearLastError();
        Tail('stmt', TryVar_RdlcNoFile_Pdf(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcNoFile_Pdf(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Xml_Static()
    // CLAIM: Report.SaveAsXml(ReportId, FileName) of the report RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcNoFile_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcNoFile_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Xml_Var()
    // CLAIM: SaveAsXml(FileName) on a report variable of RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryVar_RdlcNoFile_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcNoFile_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Excel_Static()
    // CLAIM: Report.SaveAsExcel(ReportId, FileName) of the report RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcNoFile_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcNoFile_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Excel_Var()
    // CLAIM: SaveAsExcel(FileName) on a report variable of RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryVar_RdlcNoFile_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcNoFile_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Word_Static()
    // CLAIM: Report.SaveAsWord(ReportId, FileName) of the report RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcNoFile_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcNoFile_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Word_Var()
    // CLAIM: SaveAsWord(FileName) on a report variable of RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryVar_RdlcNoFile_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcNoFile_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Html_Static()
    // CLAIM: Report.SaveAsHtml(ReportId, FileName) of the report RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcNoFile_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcNoFile_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcNoFile_Html_Var()
    // CLAIM: SaveAsHtml(FileName) on a report variable of RPT ColErr File RdlcNoFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryVar_RdlcNoFile_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcNoFile_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('stmt|code', 'ReportNoLayout');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98165 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.');
        Observer.Expect('bool|code', 'ReportNoLayout');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Xml_Static()
    // CLAIM: Report.SaveAsXml(ReportId, FileName) of the report RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryStatic_ProcOnly_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_ProcOnly_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Xml_Var()
    // CLAIM: SaveAsXml(FileName) on a report variable of RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryVar_ProcOnly_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_ProcOnly_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Excel_Static()
    // CLAIM: Report.SaveAsExcel(ReportId, FileName) of the report RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryStatic_ProcOnly_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_ProcOnly_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Excel_Var()
    // CLAIM: SaveAsExcel(FileName) on a report variable of RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xlsx');
        ClearLastError();
        Tail('stmt', TryVar_ProcOnly_Excel(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_ProcOnly_Excel(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Word_Static()
    // CLAIM: Report.SaveAsWord(ReportId, FileName) of the report RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryStatic_ProcOnly_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_ProcOnly_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Word_Var()
    // CLAIM: SaveAsWord(FileName) on a report variable of RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('docx');
        ClearLastError();
        Tail('stmt', TryVar_ProcOnly_Word(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_ProcOnly_Word(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Html_Static()
    // CLAIM: Report.SaveAsHtml(ReportId, FileName) of the report RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryStatic_ProcOnly_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_ProcOnly_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_ProcOnly_Html_Var()
    // CLAIM: SaveAsHtml(FileName) on a report variable of RPT ColErr File ProcOnly (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryVar_ProcOnly_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_ProcOnly_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('stmt|code', 'ReportProcessingOnly');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'Report 98166 is a processing-only report. Output cannot be rendered and saved to a file.');
        Observer.Expect('bool|code', 'ReportProcessingOnly');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Xml_Static()
    // CLAIM: Report.SaveAsXml(ReportId, FileName) of the report RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcFile_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcFile_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Xml_Var()
    // CLAIM: SaveAsXml(FileName) on a report variable of RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('xml');
        ClearLastError();
        Tail('stmt', TryVar_RdlcFile_Xml(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcFile_Xml(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Literal failure');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Html_Static()
    // CLAIM: Report.SaveAsHtml(ReportId, FileName) of the report RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryStatic_RdlcFile_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryStaticOk_RdlcFile_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('stmt|code', 'ReportUnsupportedFormat');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('bool|code', 'ReportUnsupportedFormat');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure File_RdlcFile_Html_Var()
    // CLAIM: SaveAsHtml(FileName) on a report variable of RPT ColErr File RdlcFile (its column source raises Error with a text) leaves the observed result, as a statement and as Ok := ... in a TryFunction.
    var
        Target: Text;
        Ok: Boolean;
    begin
        Initialize(2);
        Target := FileName('html');
        ClearLastError();
        Tail('stmt', TryVar_RdlcFile_Html(Target), Target);
        ClearLastError();
        Tail('bool', TryVarOk_RdlcFile_Html(Target, Ok), Target);
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('stmt|code', 'ReportUnsupportedFormat');
        Observer.Expect('stmt|file', 'No');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('bool|code', 'ReportUnsupportedFormat');
        Observer.Expect('bool|file', 'No');
        Observer.Expect('bool|ok', 'No');
        Observer.Verify();
    end;
}
