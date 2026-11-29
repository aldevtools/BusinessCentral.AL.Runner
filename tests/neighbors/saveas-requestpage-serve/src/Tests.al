codeunit 97224 "NBQ Tests"
{
    Subtype = Test;

    local procedure Saved(Mode: Integer; Expected: Text)
    var
        Holder: Codeunit "NBQ Holder";
        TempRow: Record "NBQ Row" temporary;
        OutS: OutStream;
    begin
        Holder.Prepare(Mode);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        if Report.SaveAs(Report::"NBQ Word Rpt", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs answered true');
        if GetLastErrorCode() + '/' + GetLastErrorText() <> Expected then
            Error('expected %1 but was %2/%3', Expected, GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPageOfAClearedUsedVariable_HandlerError_PdfBoolean_Measured()
    begin
        Saved(1, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_SecondRunRequestPageOfAVariable_HandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(2, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPageAfterRunModal_PdfBoolean_NotMeasured()
    begin
        Saved(3, 'ObjectHasAlreadyBeenRun/The object has been run. Use the function CLEAR(Report).');
    end;

    [RequestPageHandler]
    procedure OtherPage(var RP: TestRequestPage "NBQ Other Rpt")
    var
        Holder: Codeunit "NBQ Holder";
    begin
        if Holder.GetHandlerFails() then
            Error('Q1');
        RP.OK().Invoke();
    end;
}
