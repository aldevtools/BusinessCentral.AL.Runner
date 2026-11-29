codeunit 97204 "NBR Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Word_RunRequestPageOfAnEarlierReportError_PdfBoolean_NotMeasured()
    var
        Holder: Codeunit "NBR Holder";
        TempRow: Record "NBR Row" temporary;
        OutS: OutStream;
    begin
        Holder.FirstUse();
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        if Report.SaveAs(Report::"NBR Word Rpt", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs answered true');
        if GetLastErrorCode() + '/' + GetLastErrorText() <> 'Dialog/R1' then
            Error('expected Dialog/R1 but was %1/%2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure Word_OnPreReportError_PdfBoolean_Control()
    var
        TempRow: Record "NBR Row" temporary;
        OutS: OutStream;
    begin
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        if Report.SaveAs(Report::"NBR Word Plain Rpt", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs answered true');
        if GetLastErrorCode() + '/' + GetLastErrorText() <> 'Dialog/R2' then
            Error('expected Dialog/R2 but was %1/%2', GetLastErrorCode(), GetLastErrorText());
    end;

    [RequestPageHandler]
    procedure PageHandler(var Page: TestRequestPage "NBR Page Fails Rpt")
    begin
        Error('R1');
    end;
}
