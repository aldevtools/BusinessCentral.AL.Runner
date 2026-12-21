codeunit 78701 "OV Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_ok', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_cancel()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('cancel');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_cancel', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_ok_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok-none');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_ok_none', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=false O=First > OnAfterGetRecord D= T= N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_cancel_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('cancel-none');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_cancel_none', 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=false O=First > OnAfterGetRecord D= T= N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('none');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_none', 'OnOpenPage > handler > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=false O=First > OnAfterGetRecord D= T= N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_leave_open()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('leave-open');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_leave_open', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_ok_then_set()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok-then-set');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_ok_then_set', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnValidate:F1 > OnQueryClosePage:Cancel > OnPreReport D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnAfterGetRecord D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_cancel_then_set()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('cancel-then-set');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_cancel_then_set', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel > Cancel returned > OnValidate:F1 > OnQueryClosePage:Cancel > OnPreReport D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnAfterGetRecord D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_caught_then_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('caught-then-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_caught_then_ok', 'OnOpenPage > handler > OnValidate:F1 > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_set_twice_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('set-twice-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_set_twice_ok', 'OnOpenPage > handler > OnValidate:F1 > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnAfterGetRecord D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_date_only_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('date-only-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_date_only_ok', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T= N=0 C= B=false O=First > OnAfterGetRecord D=2026-01-01 T= N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_text_only_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('text-only-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_text_only_ok', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D= T=abc N=0 C= B=false O=First > OnAfterGetRecord D= T=abc N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_dec_only_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('dec-only-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_dec_only_ok', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=12.5 C= B=false O=First > OnAfterGetRecord D= T= N=12.5 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_code_only_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('code-only-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_code_only_ok', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C=XY B=false O=First > OnAfterGetRecord D= T= N=0 C=XY B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_bool_only_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('bool-only-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_bool_only_ok', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=true O=First > OnAfterGetRecord D= T= N=0 C= B=true O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HVals')]
    procedure Vals_opt_only_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('opt-only-ok');
        Report.Run(Report::"OV Vals");
        Log.Expect('Vals_opt_only_ok', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=false O=Second > OnAfterGetRecord D= T= N=0 C= B=false O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_ok', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_cancel()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('cancel');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_cancel', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_ok_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok-none');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_ok_none', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2025-06-30 T=init N=1.5 C=IN B=true O=First > OnAfterGetRecord D=2025-06-30 T=init N=1.5 C=IN B=true O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_cancel_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('cancel-none');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_cancel_none', 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport D=2025-06-30 T=init N=1.5 C=IN B=true O=First > OnAfterGetRecord D=2025-06-30 T=init N=1.5 C=IN B=true O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('none');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_none', 'OnOpenPage > handler > OnQueryClosePage:Cancel > OnPreReport D=2025-06-30 T=init N=1.5 C=IN B=true O=First > OnAfterGetRecord D=2025-06-30 T=init N=1.5 C=IN B=true O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_leave_open()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('leave-open');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_leave_open', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_ok_then_set()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok-then-set');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_ok_then_set', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnValidate:F1 > OnQueryClosePage:Cancel > OnPreReport D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnAfterGetRecord D=2027-02-02 T=def N=99.25 C=ZZ B=false O=Third > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HValsOpen')]
    procedure ValsOpen_text_only_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('text-only-ok');
        Report.Run(Report::"OV ValsOpen");
        Log.Expect('ValsOpen_text_only_ok', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2025-06-30 T=abc N=1.5 C=IN B=true O=First > OnAfterGetRecord D=2025-06-30 T=abc N=1.5 C=IN B=true O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HFilter')]
    procedure Filter_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok');
        Report.Run(Report::"OV Filter");
        Log.Expect('Filter_ok', 'OnOpenPage > handler > OnValidate:F1 > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second filter[] > OnAfterGetRecord:1 D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord:2 D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnAfterGetRecord:3 D=2026-01-01 T=abc N=12.5 C=XY B=true O=Second > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HFilter')]
    procedure Filter_ok_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok-none');
        Report.Run(Report::"OV Filter");
        Log.Expect('Filter_ok_none', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=false O=First filter[] > OnAfterGetRecord:1 D= T= N=0 C= B=false O=First > OnAfterGetRecord:2 D= T= N=0 C= B=false O=First > OnAfterGetRecord:3 D= T= N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HFilter')]
    procedure Filter_cancel_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('cancel-none');
        Report.Run(Report::"OV Filter");
        Log.Expect('Filter_cancel_none', 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=false O=First filter[] > OnAfterGetRecord:1 D= T= N=0 C= B=false O=First > OnAfterGetRecord:2 D= T= N=0 C= B=false O=First > OnAfterGetRecord:3 D= T= N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HFilter')]
    procedure Filter_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('none');
        Report.Run(Report::"OV Filter");
        Log.Expect('Filter_none', 'OnOpenPage > handler > OnQueryClosePage:Cancel > OnPreReport D= T= N=0 C= B=false O=First filter[] > OnAfterGetRecord:1 D= T= N=0 C= B=false O=First > OnAfterGetRecord:2 D= T= N=0 C= B=false O=First > OnAfterGetRecord:3 D= T= N=0 C= B=false O=First > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HOther')]
    procedure Other_ok()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok');
        Report.Run(Report::"OV Other");
        Log.Expect('Other_ok', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport C=5 S=2026-01-01T12:00:00Z > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HOther')]
    procedure Other_ok_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('ok-none');
        Report.Run(Report::"OV Other");
        Log.Expect('Other_ok_none', 'OnOpenPage > handler > OnQueryClosePage:OK > OK returned > OnQueryClosePage:Cancel > OnPreReport C=0 S= > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [Test]
    [HandlerFunctions('HOther')]
    procedure Other_cancel_none()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Reset('cancel-none');
        Report.Run(Report::"OV Other");
        Log.Expect('Other_cancel_none', 'OnOpenPage > handler > OnQueryClosePage:Cancel > Cancel returned > OnQueryClosePage:Cancel > OnPreReport C=0 S= > OnPostReport', 'FormCloseNotAllowed', 'The page cannot be closed at this time.');
    end;

    [RequestPageHandler]
    procedure HVals(var RP: TestRequestPage "OV Vals")
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'ok-none':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel-none':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                end;
            'ok-then-set':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                end;
            'cancel-then-set':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'set-twice-ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'date-only-ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-only-ok':
                begin
                    RP.F2.SetValue('abc');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'dec-only-ok':
                begin
                    RP.F3.SetValue(12.5);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'code-only-ok':
                begin
                    RP.F4.SetValue('XY');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'bool-only-ok':
                begin
                    RP.F5.SetValue(true);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'int-ok':
                begin
                    RP.F1.SetValue(5);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'opt-only-ok':
                begin
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HValsOpen(var RP: TestRequestPage "OV ValsOpen")
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'ok-none':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel-none':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                end;
            'ok-then-set':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                end;
            'cancel-then-set':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'set-twice-ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'date-only-ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-only-ok':
                begin
                    RP.F2.SetValue('abc');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'dec-only-ok':
                begin
                    RP.F3.SetValue(12.5);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'code-only-ok':
                begin
                    RP.F4.SetValue('XY');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'bool-only-ok':
                begin
                    RP.F5.SetValue(true);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'int-ok':
                begin
                    RP.F1.SetValue(5);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'opt-only-ok':
                begin
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HFilter(var RP: TestRequestPage "OV Filter")
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'ok-none':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel-none':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
            'leave-open':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                end;
            'ok-then-set':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                end;
            'cancel-then-set':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                end;
            'caught-then-ok':
                begin
                    asserterror RP.F1.SetValue(0D);
                    ClearLastError();
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'set-twice-ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.F2.SetValue('abc');
                    RP.F3.SetValue(12.5);
                    RP.F4.SetValue('XY');
                    RP.F5.SetValue(true);
                    RP.F6.SetValue('Second');
                    RP.F1.SetValue(DMY2Date(2, 2, 2027));
                    RP.F2.SetValue('def');
                    RP.F3.SetValue(99.25);
                    RP.F4.SetValue('ZZ');
                    RP.F5.SetValue(false);
                    RP.F6.SetValue('Third');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'date-only-ok':
                begin
                    RP.F1.SetValue(DMY2Date(1, 1, 2026));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'text-only-ok':
                begin
                    RP.F2.SetValue('abc');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'dec-only-ok':
                begin
                    RP.F3.SetValue(12.5);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'code-only-ok':
                begin
                    RP.F4.SetValue('XY');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'bool-only-ok':
                begin
                    RP.F5.SetValue(true);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'int-ok':
                begin
                    RP.F1.SetValue(5);
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'opt-only-ok':
                begin
                    RP.F6.SetValue('Second');
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
        end;
    end;

    [RequestPageHandler]
    procedure HOther(var RP: TestRequestPage "OV Other")
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('handler');
        case Log.Mode() of
            'ok':
                begin
                    RP.F1.SetValue(5);
                    RP.F2.SetValue(CreateDateTime(DMY2Date(1, 1, 2026), 120000T));
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'ok-none':
                begin
                    RP.OK().Invoke();
                    Log.Add('OK returned');
                end;
            'cancel-none':
                begin
                    RP.Cancel().Invoke();
                    Log.Add('Cancel returned');
                end;
        end;
    end;
}
