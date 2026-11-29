codeunit 97224 "NBQ Tests"
{
    Subtype = Test;

    local procedure Saved(Mode: Integer; Expected: Text)
    begin
        Cell(Mode, 1, 1, 0, Report::"NBQ Word Rpt", ReportFormat::Pdf, Expected);
    end;

    // The cell's run in the Boolean form: Prepare's mode, the other report, the handler's answer and the trigger error.
    local procedure Cell(Mode: Integer; Which: Integer; HandlerMode: Integer; TriggerError: Integer; Id: Integer; Fmt: ReportFormat; Expected: Text)
    var
        Holder: Codeunit "NBQ Holder";
        TempRow: Record "NBQ Row" temporary;
        OutS: OutStream;
    begin
        Holder.Prepare(Mode, Which, HandlerMode, TriggerError);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        if Report.SaveAs(Id, '', Fmt, OutS) then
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

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPage_HandlerError_PdfStatement_NotMeasured()
    var
        Holder: Codeunit "NBQ Holder";
        TempRow: Record "NBQ Row" temporary;
        OutS: OutStream;
    begin
        Holder.Prepare(1, 1, 1, 0);
        TempRow.Data.CreateOutStream(OutS);
        asserterror Report.SaveAs(Report::"NBQ Word Rpt", '', ReportFormat::Pdf, OutS);
        if GetLastErrorText() <> 'Q1' then
            Error('expected Q1 but was %1', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPage_HandlerError_XmlBoolean_NotMeasured()
    begin
        Cell(1, 1, 1, 0, Report::"NBQ Word Rpt", ReportFormat::Xml, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure WordColumnExt_RunRequestPage_HandlerError_PdfBoolean_NotMeasured()
    begin
        Cell(1, 1, 1, 0, Report::"NBQ Word Ext Rpt", ReportFormat::Pdf, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('OtherReport')]
    procedure Word_RunRequestPage_ReportHandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(1, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPage_CancelThenTriggerError_PdfBoolean_NotMeasured()
    begin
        Cell(1, 1, 2, 1, Report::"NBQ Word Rpt", ReportFormat::Pdf, 'Dialog/Q2');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPageAfterUseRequestPageFalse_HandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(4, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPageAfterSetTableView_HandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(5, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('PlainOtherPage')]
    procedure Word_RunRequestPageOfANotProcessingOnlyReport_HandlerError_PdfBoolean_NotMeasured()
    begin
        Cell(1, 2, 1, 0, Report::"NBQ Word Rpt", ReportFormat::Pdf, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('SavingOtherPage')]
    procedure Word_RunRequestPageOfASaveValuesReport_HandlerError_PdfBoolean_NotMeasured()
    begin
        Cell(1, 3, 1, 0, Report::"NBQ Word Rpt", ReportFormat::Pdf, 'Dialog/Q1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPageInPreReport_OnPostReportError_PdfBoolean_NotMeasured()
    begin
        Cell(1, 1, 0, 2, Report::"NBQ Word Rpt", ReportFormat::Pdf, 'Dialog/Q2');
    end;

    [RequestPageHandler]
    procedure OtherPage(var RP: TestRequestPage "NBQ Other Rpt")
    var
        Holder: Codeunit "NBQ Holder";
    begin
        case Holder.GetHandlerMode() of
            1:
                Error('Q1');
            2:
                RP.Cancel().Invoke();
            else
                RP.OK().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure PlainOtherPage(var RP: TestRequestPage "NBQ Plain Other Rpt")
    var
        Holder: Codeunit "NBQ Holder";
    begin
        case Holder.GetHandlerMode() of
            1:
                Error('Q1');
            2:
                RP.Cancel().Invoke();
            else
                RP.OK().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure SavingOtherPage(var RP: TestRequestPage "NBQ Saving Other Rpt")
    var
        Holder: Codeunit "NBQ Holder";
    begin
        case Holder.GetHandlerMode() of
            1:
                Error('Q1');
            2:
                RP.Cancel().Invoke();
            else
                RP.OK().Invoke();
        end;
    end;

    [ReportHandler]
    procedure OtherReport(var Rpt: Report "NBQ Other Rpt")
    begin
        Error('Q1');
    end;
}
