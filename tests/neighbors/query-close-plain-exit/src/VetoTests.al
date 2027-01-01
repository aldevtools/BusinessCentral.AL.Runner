codeunit 61091 "QPV Tests"
{
    Subtype = Test;

    var
        State: Codeunit "QPE State";
        Code: Text;

    [Test]
    [HandlerFunctions('Leave')]
    procedure VariableRun_Leave()
    var
        Rep: Report "QPV Report";
    begin
        Start('', '');
        Rep.Run();
        Vetoed('Q;Pre;R;R;Post;');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Run_Clear_Leave()
    begin
        Start('clear', '');
        Report.Run(Report::"QPV Report");
        Vetoed('Q;Pre;R;R;Post;');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure RunModalWindowRecord_Leave()
    var
        Number: Record Integer;
    begin
        Start('', '');
        Report.RunModal(Report::"QPV Report", true, false, Number);
        Vetoed('Q;Pre;R;R;Post;');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Substituted_Leave()
    var
        Substitute: Codeunit "QPV Substitute";
    begin
        Start('', '');
        BindSubscription(Substitute);
        Report.Run(Report::"QPV Source");
        Vetoed('Q;Pre;R;R;Post;');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Params_Leave()
    var
        Text: Text;
    begin
        Start('', '');
        Text := Report.RunRequestPage(Report::"QPV Report");
        Vetoed('Q;Pre;R;R;Post;');
        NoOptions(Text, 'VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Params_Clear_Leave()
    var
        Text: Text;
    begin
        Start('clear', '');
        Text := Report.RunRequestPage(Report::"QPV Report");
        Vetoed('Q;Pre;R;R;Post;');
        NoOptions(Text, 'VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>');
    end;

    [Test]
    [HandlerFunctions('PressOK')]
    procedure Params_OK()
    var
        Text: Text;
    begin
        Start('', '');
        Text := Report.RunRequestPage(Report::"QPV Report");
        Vetoed('Q;Q;Pre;R;R;Post;');
        NoOptions(Text, '</ReportParameters>');
    end;

    [Test]
    [HandlerFunctions('Leave')]
    procedure Params_Seeded_Leave()
    var
        Text: Text;
    begin
        Start('', '');
        Text := Report.RunRequestPage(Report::"QPV Report",
            '<?xml version="1.0" standalone="yes"?><ReportParameters name="QPV Report" id="61020"><DataItems><DataItem name="Num">VERSION(1) SORTING(Field1) WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
        Vetoed('Q;Pre;R;Post;');
        NoOptions(Text, 'WHERE(Field1=1(2))</DataItem></DataItems></ReportParameters>');
    end;

    [Test]
    [HandlerFunctions('LeaveNoItems')]
    procedure Params_NoItems_Leave()
    var
        Text: Text;
    begin
        Start('', '');
        Text := Report.RunRequestPage(Report::"QPV No Items");
        Vetoed('');
        NoOptions(Text, '<ReportParameters name="QPV No Items" id="61021" />');
    end;

    [Test]
    [HandlerFunctions('Raise')]
    procedure Variable_Error()
    var
        Rep: Report "QPV Report";
    begin
        Start('', '');
        asserterror Rep.Run();
        Raised('Q;');
    end;

    [Test]
    [HandlerFunctions('Raise')]
    procedure Params_Error()
    var
        Text: Text;
    begin
        Start('', '');
        asserterror Text := Report.RunRequestPage(Report::"QPV Report");
        Raised('Q;');
    end;

    [Test]
    [HandlerFunctions('LeaveExt')]
    procedure Ext_No_Leave()
    begin
        Start('', 'no');
        Report.Run(Report::"QPV Ext Report");
        Vetoed('X;Pre;');
    end;

    [Test]
    [HandlerFunctions('LeaveExt')]
    procedure Ext_Params_No_Leave()
    var
        Text: Text;
    begin
        Start('', 'no');
        Text := Report.RunRequestPage(Report::"QPV Ext Report");
        Vetoed('X;Pre;');
        NoOptions(Text, '<ReportParameters name="QPV Ext Report" id="61022" />');
    end;

    [Test]
    [HandlerFunctions('LeaveExt')]
    procedure Ext_Yes_Leave()
    begin
        Start('', 'yes');
        Report.RunModal(Report::"QPV Ext Report");
        Check('X;C;');
    end;

    [Test]
    [HandlerFunctions('RaiseExt')]
    procedure Ext_No_Error()
    begin
        Start('', 'no');
        asserterror Report.Run(Report::"QPV Ext Report");
        Raised('X;');
    end;

    [Test]
    [HandlerFunctions('RaiseExt')]
    procedure Ext_Yes_Error()
    begin
        Start('', 'yes');
        asserterror Report.Run(Report::"QPV Ext Report");
        Raised('X;C;');
    end;

    // The trigger raises at the platform's close after the handler's own error: not measured, refused as on main.
    [Test]
    [HandlerFunctions('RaiseExt')]
    procedure Ext_Raises_Error()
    begin
        Start('', 'raise');
        asserterror Report.Run(Report::"QPV Ext Report");
        Raised('X;');
    end;

    [Test]
    [HandlerFunctions('OkThenRaiseExt')]
    procedure Ext_RaisesAtOk_Error()
    begin
        Start('', 'raise');
        asserterror Report.Run(Report::"QPV Ext Report");
        Raised('X;');
    end;

    // Main answers Yes here, which BC does not: the head refuses.
    [Test]
    [HandlerFunctions('LeavePrinting')]
    procedure Printing_Clear_Leave()
    begin
        Start('', '');
        Report.Run(Report::"QPV Printing");
        Check('Q;');
    end;

    local procedure Start(PageForm: Text; ExtForm: Text)
    begin
        ClearLastError();
        State.Start(PageForm, ExtForm);
    end;

    local procedure Vetoed(Expected: Text)
    begin
        if GetLastErrorCode() <> 'FormCloseNotAllowed' then
            Error('code %1, trace %2', GetLastErrorCode(), State.GetTrace());
        Check(Expected);
    end;

    local procedure Raised(Expected: Text)
    begin
        if GetLastErrorText() <> 'boom' then
            Error('text %1, trace %2', GetLastErrorText(), State.GetTrace());
        Check(Expected);
    end;

    local procedure NoOptions(Parameters: Text; Ending: Text)
    begin
        if (StrPos(Parameters, Ending) = 0) or (StrPos(Parameters, '<Options>') <> 0) then
            Error('parameters %1', Parameters);
    end;

    local procedure Check(Expected: Text)
    begin
        if State.GetTrace() <> Expected then
            Error('expected %1, got %2', Expected, State.GetTrace());
    end;

    [RequestPageHandler]
    procedure Leave(var R: TestRequestPage "QPV Report")
    begin
    end;

    [RequestPageHandler]
    procedure PressOK(var R: TestRequestPage "QPV Report")
    begin
        R.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure Raise(var R: TestRequestPage "QPV Report")
    begin
        Error('boom');
    end;

    [RequestPageHandler]
    procedure LeaveNoItems(var R: TestRequestPage "QPV No Items")
    begin
    end;

    [RequestPageHandler]
    procedure LeaveExt(var R: TestRequestPage "QPV Ext Report")
    begin
    end;

    [RequestPageHandler]
    procedure RaiseExt(var R: TestRequestPage "QPV Ext Report")
    begin
        Error('boom');
    end;

    [RequestPageHandler]
    procedure OkThenRaiseExt(var R: TestRequestPage "QPV Ext Report")
    begin
        R.OK().Invoke();
        Error('boom');
    end;

    [RequestPageHandler]
    procedure LeavePrinting(var R: TestRequestPage "QPV Printing")
    begin
    end;
}
