// Neighbors of the request page whose OnQueryClosePage answers false (runner issue 8194, corpus PR 2319).
// A refused shape is not run, on main and on the head alike.
// Observe form: the expected texts are empty on purpose. Run on a local BC (observe.sh --app-dir of this folder, BC 27.5, 28.5 and 29.0,
// 2026-12-16) every test fails with the text of what BC did; the 37 outcomes are the same on the three majors. The assert form of
// the same shapes with BC's values is in ../8194-reqpage-queryclose-review-r1 and -review-r2 (passes on all three majors).
codeunit 78501 "NB QCP Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('HOne')]
    procedure Served_Error_Validate() // the handler raises the OnValidate error, QCP answers false
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"NB QCP One");
        Log.Check('error', 'Validation error for Field: EndingDateField,  Message = ''You must specify an ending date.''', GetLastErrorText());
        Log.Check('code', 'TestValidation', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:Cancel', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure Served_Error_Direct() // the handler raises its own error, QCP answers false
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('direct-error');
        asserterror Report.Run(Report::"NB QCP One");
        Log.Check('error', 'Handler failed on purpose.', GetLastErrorText());
        Log.Check('code', 'Dialog', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:Cancel', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure Served_Ok() // OK vetoed, the handler returns
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure Served_Cancel() // Cancel vetoed, the handler returns
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('cancel');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure Served_CaughtThenOk() // a SetValue that raised and was caught, a valid SetValue, OK vetoed
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('caught-then-ok');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure OkWithoutSetValue() // OK vetoed with no SetValue before it
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok-only');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure ValidTwiceThenOk() // two valid SetValues, OK vetoed
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('valid-twice-ok');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnValidate > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure ReadThenOk() // a SetValue, a read of the field, OK vetoed
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('read-then-ok');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > 1/1/2026 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure OkThenRead() // OK vetoed, then a read of the field
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok-then-read');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:OK > 1/1/2026 > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure CaughtTwiceThenOk() // two SetValues that raised and were caught, a valid SetValue, OK vetoed
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('caught-twice-ok');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnValidate > OnValidate > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure ErrorWithoutCall() // the handler raises with no call on the page
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('error-only');
        asserterror Report.Run(Report::"NB QCP One");
        Log.Check('error', 'Handler failed on purpose.', GetLastErrorText());
        Log.Check('code', 'Dialog', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnQueryClosePage:Cancel', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure ReadThenError() // a read of the field, then the handler raises
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('read-then-error');
        asserterror Report.Run(Report::"NB QCP One");
        Log.Check('error', 'Handler failed on purpose.', GetLastErrorText());
        Log.Check('code', 'Dialog', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler >  > OnQueryClosePage:Cancel', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure TwoSetValuesThenError() // two valid SetValues, then the handler raises
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('two-setvalues-error');
        asserterror Report.Run(Report::"NB QCP One");
        Log.Check('error', 'Handler failed on purpose.', GetLastErrorText());
        Log.Check('code', 'Dialog', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnValidate > OnQueryClosePage:Cancel', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure OkTwice() // OK invoked twice, both vetoed (a repeat of the measured step)
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok-twice');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:OK > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure OkThenSetValue() // a SetValue after the veto, then the handler returns
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok-then-setvalue');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:OK > OnValidate > SetValue returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure OkThenError() // the handler raises after the veto
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok-then-error');
        asserterror Report.Run(Report::"NB QCP One");
        Log.Check('error', 'Handler failed on purpose.', GetLastErrorText());
        Log.Check('code', 'Dialog', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:OK > OnQueryClosePage:Cancel', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure LeaveOpen() // the handler leaves the page open (corpus:"LT Y42 Rq Left Open"/RqOpen_QueryCloseAnswersFalse)
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('leave-open');
        Report.Run(Report::"NB QCP One");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > handler returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure RefusedThenError() // a refused entry stays and the handler raises its own error
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('refused-then-error');
        asserterror Report.Run(Report::"NB QCP One");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HNotPO')]
    procedure NotPO_Error() // a report that is not processing-only
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP NotPO";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"NB QCP NotPO");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HNotPO')]
    procedure NotPO_Ok() // a report that is not processing-only
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP NotPO";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.Run(Report::"NB QCP NotPO");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure Two_Error() // two request page fields
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Two";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"NB QCP Two");
        Log.Check('error', 'Validation error for Field: EndingDateField,  Message = ''You must specify an ending date.''', GetLastErrorText());
        Log.Check('code', 'TestValidation', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:Cancel', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HTwo')]
    procedure Two_Ok() // two request page fields
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Two";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.Run(Report::"NB QCP Two");
        Log.Check('error', 'The page cannot be closed at this time.', GetLastErrorText());
        Log.Check('code', 'FormCloseNotAllowed', GetLastErrorCode());
        Log.Check('events', 'OnOpenPage > handler > OnValidate > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport > OnPostReport', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HSave')]
    procedure Save_Error() // SaveValues
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Save";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"NB QCP Save");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HSave')]
    procedure Save_Ok() // SaveValues
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Save";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.Run(Report::"NB QCP Save");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HExt')]
    procedure Ext_Error() // a request page extension with a trigger
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Ext";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"NB QCP Ext");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HExt')]
    procedure Ext_Ok() // a request page extension with a trigger
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Ext";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.Run(Report::"NB QCP Ext");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HSub')]
    procedure Sub_Error() // a subscriber to an event of the report
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Sub";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"NB QCP Sub");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HSub')]
    procedure Sub_Ok() // a subscriber to an event of the report
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP Sub";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.Run(Report::"NB QCP Sub");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure RunModal_Error() // static RunModal
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.RunModal(Report::"NB QCP One");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure RunModal_Ok() // static RunModal
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.RunModal(Report::"NB QCP One");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure Variable_Error() // Run on a report variable
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Rpt.Run();
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure Variable_Ok() // Run on a report variable
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok');
        Rpt.Run();
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure RunWindow_Error() // static Run with RequestWindow true
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Report.Run(Report::"NB QCP One", true);
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure RunWindow_Ok() // static Run with RequestWindow true
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok');
        Report.Run(Report::"NB QCP One", true);
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure RunRequestPage_Error() // RunRequestPage
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('validate-error');
        asserterror Result := Report.RunRequestPage(Report::"NB QCP One");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure RunRequestPage_Ok() // RunRequestPage
    var
        Log: Codeunit "NB QCP Log";
        Rpt: Report "NB QCP One";
        Result: Text;
    begin
        Log.Reset('ok');
        Result := Report.RunRequestPage(Report::"NB QCP One");
        Log.Check('error', '', GetLastErrorText());
        Log.Check('events', '', Log.GetEvents());
    end;

    [Test]
    [HandlerFunctions('HOne')]
    procedure QueryClosePageRaises() // OnQueryClosePage raises when the handler invokes OK
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Reset('ok');
        Log.RaiseInQueryClose();
        Report.Run(Report::"NB QCP One");
        Log.Check('events', '', Log.GetEvents());
    end;

    [RequestPageHandler]
    procedure HOne(var RP: TestRequestPage "NB QCP One")
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'validate-error':
                RP.EndingDateField.SetValue(0D);
            'direct-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'refused-then-error':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    Error('Handler failed on purpose.');
                end;
            'ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-twice':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-then-setvalue':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    Log.Add('SetValue returned');
                end;
            'ok-then-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Error('Handler failed on purpose.');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    ClearLastError();
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-only':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'valid-twice-ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'read-then-ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    Log.Add(Format(RP.EndingDateField.Value()));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-then-read':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add(Format(RP.EndingDateField.Value()));
                end;
            'caught-twice-ok':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    ClearLastError();
                    asserterror RP.EndingDateField.SetValue(0D);
                    ClearLastError();
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'error-only':
                Error('Handler failed on purpose.');
            'read-then-error':
                begin
                    Log.Add(Format(RP.EndingDateField.Value()));
                    Error('Handler failed on purpose.');
                end;
            'two-setvalues-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    Error('Handler failed on purpose.');
                end;
            'leave-open':
                Log.Add('handler returned');
        end;
    end;

    [RequestPageHandler]
    procedure HNotPO(var RP: TestRequestPage "NB QCP NotPO")
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'validate-error':
                RP.EndingDateField.SetValue(0D);
            'direct-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'refused-then-error':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    Error('Handler failed on purpose.');
                end;
            'ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-twice':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-then-setvalue':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    Log.Add('SetValue returned');
                end;
            'ok-then-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Error('Handler failed on purpose.');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                Log.Add('handler returned');
        end;
    end;

    [RequestPageHandler]
    procedure HTwo(var RP: TestRequestPage "NB QCP Two")
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'validate-error':
                RP.EndingDateField.SetValue(0D);
            'direct-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'refused-then-error':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    Error('Handler failed on purpose.');
                end;
            'ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-twice':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-then-setvalue':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    Log.Add('SetValue returned');
                end;
            'ok-then-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Error('Handler failed on purpose.');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                Log.Add('handler returned');
        end;
    end;

    [RequestPageHandler]
    procedure HSave(var RP: TestRequestPage "NB QCP Save")
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'validate-error':
                RP.EndingDateField.SetValue(0D);
            'direct-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'refused-then-error':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    Error('Handler failed on purpose.');
                end;
            'ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-twice':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-then-setvalue':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    Log.Add('SetValue returned');
                end;
            'ok-then-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Error('Handler failed on purpose.');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                Log.Add('handler returned');
        end;
    end;

    [RequestPageHandler]
    procedure HExt(var RP: TestRequestPage "NB QCP Ext")
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'validate-error':
                RP.EndingDateField.SetValue(0D);
            'direct-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'refused-then-error':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    Error('Handler failed on purpose.');
                end;
            'ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-twice':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-then-setvalue':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    Log.Add('SetValue returned');
                end;
            'ok-then-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Error('Handler failed on purpose.');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                Log.Add('handler returned');
        end;
    end;

    [RequestPageHandler]
    procedure HSub(var RP: TestRequestPage "NB QCP Sub")
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'validate-error':
                RP.EndingDateField.SetValue(0D);
            'direct-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    Error('Handler failed on purpose.');
                end;
            'refused-then-error':
                begin
                    asserterror RP.EndingDateField.SetValue(0D);
                    Error('Handler failed on purpose.');
                end;
            'ok':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-twice':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-then-setvalue':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    RP.EndingDateField.SetValue(DMY2Date(1, 2, 2026));
                    Log.Add('SetValue returned');
                end;
            'ok-then-error':
                begin
                    RP.EndingDateField.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Error('Handler failed on purpose.');
                end;
            'cancel':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                Log.Add('handler returned');
        end;
    end;
}
