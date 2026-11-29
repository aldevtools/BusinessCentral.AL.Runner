codeunit 97246 "NBW Tests"
{
    Subtype = Test;

    // The Boolean form as Pdf; the answer and the last error as 'false, <code>/<text>'.
    local procedure Saved(Site: Integer; Kind: Integer; HandlerMode: Integer; PrintersFail: Boolean; Expected: Text)
    var
        Mode: Codeunit "NBW Mode";
        TempRow: Record "NBW Row" temporary;
        OutS: OutStream;
        Got: Text;
    begin
        Mode.Set(Site, Kind, HandlerMode, PrintersFail);
        ClearLastError();
        TempRow.Data.CreateOutStream(OutS);
        if Report.SaveAs(Report::"NBW Word Rpt", '', ReportFormat::Pdf, OutS) then
            Got := 'true'
        else
            Got := 'false, ' + GetLastErrorCode() + '/' + GetLastErrorText();
        Mode.Set(0, 0, 0, false);
        if Got <> Expected then
            Error('expected %1 but was %2', Expected, Got);
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_StaticRunRequestPage_HandlerError_PdfBoolean_Measured()
    begin
        Saved(1, 2, 1, false, 'false, Dialog/W1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_StaticRunRequestPage_SetupPrintersError_PdfBoolean_Measured()
    begin
        Saved(1, 2, 0, true, 'false, TestWrapped/One or more errors occurred while closing the page.\\W3');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPage_HandlerError_XmlStatement_Measured()
    var
        Mode: Codeunit "NBW Mode";
        Got: Text;
    begin
        Mode.Set(1, 1, 1, false);
        ClearLastError();
        if Codeunit.Run(Codeunit::"NBW Statement") then
            Got := 'returned'
        else
            Got := 'raised ' + GetLastErrorCode() + '/' + GetLastErrorText();
        Mode.Set(0, 0, 0, false);
        if Got <> 'raised Dialog/W1' then
            Error('expected raised Dialog/W1 but was %1', Got);
    end;

    [Test]
    [HandlerFunctions('OtherReport')]
    procedure Word_StaticRunRequestPage_ReportHandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(1, 2, 0, false, 'false, Dialog/W1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_StaticRunRequestPageInOnPostReport_HandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(4, 2, 1, false, 'false, Dialog/W1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_StaticRunRequestPageInOnPostReport_SetupPrintersError_PdfBoolean_NotMeasured()
    begin
        Saved(4, 2, 0, true, 'false, TestWrapped/One or more errors occurred while closing the page.\\W3');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_StaticRunRequestPageThenTriggerError_PdfBoolean_NotMeasured()
    begin
        Saved(1, 3, 0, false, 'false, Dialog/W2');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPageAfterANestedSaveAs_HandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(1, 4, 1, false, 'false, Dialog/W1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_RunRequestPageInANestedSaveAs_HandlerError_PdfBoolean_NotMeasured()
    begin
        Saved(1, 5, 1, false, 'false, Dialog/W1');
    end;

    [RequestPageHandler]
    procedure OtherPage(var RP: TestRequestPage "NBW Other Rpt")
    var
        Mode: Codeunit "NBW Mode";
    begin
        case Mode.GetHandlerMode() of
            1:
                Error('W1');
            2:
                RP.Cancel().Invoke();
            else
                RP.OK().Invoke();
        end;
    end;

    [ReportHandler]
    procedure OtherReport(var Rpt: Report "NBW Other Rpt")
    begin
        Error('W1');
    end;
}

// The static RunRequestPage outside any report, with the SetupPrinters subscriber failing: its own codeunit, so that a refused
// test of the SaveAs codeunit does not hold these back.
codeunit 97248 "NBW Top Tests"
{
    Subtype = Test;

    local procedure TopLevel(HandlerMode: Integer; Expected: Text)
    var
        Mode: Codeunit "NBW Mode";
        Got: Text;
    begin
        Mode.Set(0, 0, HandlerMode, true);
        ClearLastError();
        if TryStatic() then
            Got := 'returned'
        else
            Got := 'raised ' + GetLastErrorCode() + '/' + GetLastErrorText();
        Mode.Set(0, 0, 0, false);
        if Got <> Expected then
            Error('expected %1 but was %2', Expected, Got);
    end;

    [TryFunction]
    local procedure TryStatic()
    var
        Mode: Codeunit "NBW Mode";
        Params: Text;
    begin
        Params := Mode.RunStatic();
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersError_Measured()
    begin
        TopLevel(0, 'raised TestWrapped/One or more errors occurred while closing the page.\\W3');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersErrorAndHandlerError_NotMeasured()
    begin
        // Not measured: the subscriber's error comes out unwrapped, before the page opens (main's answer, kept).
        TopLevel(1, 'raised Dialog/W3');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersErrorAndCancel_NotMeasured()
    begin
        // Not measured: the subscriber's error comes out unwrapped (main's answer, kept).
        TopLevel(2, 'raised Dialog/W3');
    end;

    [RequestPageHandler]
    procedure OtherPage(var RP: TestRequestPage "NBW Other Rpt")
    var
        Mode: Codeunit "NBW Mode";
    begin
        case Mode.GetHandlerMode() of
            1:
                Error('W1');
            2:
                RP.Cancel().Invoke();
            else
                RP.OK().Invoke();
        end;
    end;
}
