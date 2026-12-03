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

    // The static RunRequestPage, with the SetupPrinters subscriber failing, in the OnPreReport of a report saved inside the
    // SaveAs report's OnPreReport: not a position the cells measure, so main's answer is kept.
    [Test]
    [HandlerFunctions('OtherPage')]
    procedure Word_StaticRunRequestPageInANestedSaveAs_SetupPrintersError_PdfBoolean_NotMeasured()
    begin
        Saved(1, 6, 0, true, 'false, Dialog/W3');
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

    // The TryFunction is called right from the test method, as in the cell (SaveAsReqPage_StaticTopLevel_SetupPrintersError).
    local procedure Got(Returned: Boolean): Text
    begin
        if Returned then
            exit('returned');
        exit('raised ' + GetLastErrorCode() + '/' + GetLastErrorText());
    end;

    local procedure Check(Got: Text; Expected: Text)
    var
        Mode: Codeunit "NBW Mode";
    begin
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
    var
        Mode: Codeunit "NBW Mode";
    begin
        Mode.Set(0, 0, 0, true);
        ClearLastError();
        Check(Got(TryStatic()), 'raised TestWrapped/One or more errors occurred while closing the page.\\W3');
    end;

    // A TestField error in the subscriber: only the literal Error the cells raise is held, so this one comes out at once,
    // before the page opens, as on main (the handler is not called).
    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersTestFieldError_NotMeasured()
    var
        Mode: Codeunit "NBW Mode";
        Got: Text;
        Params: Text;
    begin
        Mode.Set(0, 0, 0, true);
        Mode.SetPrintersTestField();
        ClearLastError();
        if TryStatic() then
            Got := 'returned'
        else
            Got := 'raised ' + GetLastErrorCode() + ', handler calls ' + Format(Mode.GetHandlerCalls());
        Mode.Set(0, 0, 0, false);
        // One call with the subscriber quiet, so that the bound handler runs once in every runtime.
        Params := Mode.RunStatic();
        if Got <> 'raised TestField, handler calls 0' then
            Error('expected raised TestField, handler calls 0 but was %1', Got);
    end;

    // The same call under asserterror in the test method, a caller the cells measure (SaveAsReqPage_StaticTopLevel_
    // SetupPrintersError_AssertError): wrapped, after the handler ran.
    [Test]
    [HandlerFunctions('OtherPage')]
    procedure AssertError_StaticRunRequestPage_SetupPrintersError_Measured()
    var
        Mode: Codeunit "NBW Mode";
        Got: Text;
    begin
        Mode.Set(0, 0, 0, true);
        ClearLastError();
        asserterror Mode.RunStatic();
        Got := GetLastErrorCode() + '/' + GetLastErrorText() + ', handler calls ' + Format(Mode.GetHandlerCalls());
        Check(Got, 'TestWrapped/One or more errors occurred while closing the page.\\W3, handler calls 1');
    end;

    // The same call inside a guarded Codeunit.Run whose OnRun calls it, a caller the cells measure
    // (SaveAsReqPage_StaticTopLevel_SetupPrintersError_CodeunitRun): wrapped.
    [Test]
    [HandlerFunctions('OtherPage')]
    procedure CodeunitRun_StaticRunRequestPage_SetupPrintersError_Measured()
    var
        Mode: Codeunit "NBW Mode";
    begin
        Mode.Set(0, 0, 0, true);
        ClearLastError();
        Check(Got(Codeunit.Run(Codeunit::"NBW Top Run")), 'raised TestWrapped/One or more errors occurred while closing the page.\\W3');
    end;

    // The handler raises its own error (it comes out, not wrapped) or cancels (the subscriber's error comes out wrapped), as
    // the cells measure (SaveAsReqPage_StaticTopLevel_SetupPrintersErrorHandlerError and _SetupPrintersErrorCancel).
    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersErrorAndHandlerError_Measured()
    var
        Mode: Codeunit "NBW Mode";
    begin
        Mode.Set(0, 0, 1, true);
        ClearLastError();
        Check(Got(TryStatic()), 'raised Dialog/W1');
    end;

    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersErrorAndCancel_Measured()
    var
        Mode: Codeunit "NBW Mode";
    begin
        Mode.Set(0, 0, 2, true);
        ClearLastError();
        Check(Got(TryStatic()), 'raised TestWrapped/One or more errors occurred while closing the page.\\W3');
    end;

    // The TryFunction called from a local procedure of the test codeunit, as the cells call it (`TopLevelTry`): measured.
    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersError_TryFromHelper_Measured()
    var
        Mode: Codeunit "NBW Mode";
    begin
        Mode.Set(0, 0, 0, true);
        ClearLastError();
        Check(Helper(), 'raised TestWrapped/One or more errors occurred while closing the page.\\W3');
    end;

    local procedure Helper(): Text
    begin
        exit(Got(TryStatic()));
    end;

    // The TryFunction and its caller in a codeunit that is not a test codeunit: not a caller the cells measure, so main's
    // answer is kept, the error before the page opens (the handler is not called).
    [Test]
    [HandlerFunctions('OtherPage')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersError_TryInNormalCodeunit_NotMeasured()
    var
        Mode: Codeunit "NBW Mode";
        Got: Text;
        Params: Text;
    begin
        Mode.Set(0, 0, 0, true);
        ClearLastError();
        Got := Mode.CatchStatic() + ', handler calls ' + Format(Mode.GetHandlerCalls());
        Mode.Set(0, 0, 0, false);
        // One call with the subscriber quiet, so that the bound handler runs once in every runtime.
        Params := Mode.RunStatic();
        Check(Got, 'raised Dialog/W3, handler calls 0');
    end;

    // The measured cell's binding plus a [ReportHandler] for the other report, the only fact that differs. A [ReportHandler] and
    // a [RequestPageHandler] for one report in one test are refused (which one answers is not pinned), on main as on head.
    [Test]
    [HandlerFunctions('OtherPage,QuietReport')]
    procedure TopLevel_StaticRunRequestPage_SetupPrintersError_ReportHandler_NotMeasured()
    var
        Mode: Codeunit "NBW Mode";
        Answer: Text;
        Params: Text;
    begin
        Mode.Set(0, 0, 0, true);
        ClearLastError();
        Answer := Got(TryStatic());
        Mode.Set(0, 0, 0, false);
        // One call with the subscriber quiet, so that the bound handler runs once in every runtime.
        Params := Mode.RunStatic();
        Check(Answer, 'raised Dialog/W3');
    end;

    [ReportHandler]
    procedure QuietReport(var Rpt: Report "NBW Other Rpt")
    begin
    end;

    [RequestPageHandler]
    procedure OtherPage(var RP: TestRequestPage "NBW Other Rpt")
    var
        Mode: Codeunit "NBW Mode";
    begin
        Mode.CountHandler();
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
