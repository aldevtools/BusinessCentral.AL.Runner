codeunit 77191 "NB RS Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB RS Log";
        SetIt: Boolean;

    [Test]
    [HandlerFunctions('ImportHandler')]
    procedure ReporterPageLeftOpen()
    begin
        Log.Start(1, true, false);
        Report.Run(Report::"NB RS Import");
        AssertLog('A true;query Cancel  true;');
    end;

    [Test]
    [HandlerFunctions('ImportOkHandler')]
    procedure ReporterPageOk()
    begin
        Log.Start(1, true, false);
        Report.Run(Report::"NB RS Import");
        AssertLog('query OK  false;ok;run;');
    end;

    [Test]
    [HandlerFunctions('RowsHandler')]
    procedure OneRowSetLeftOpen()
    begin
        Log.Start(1, true, false);
        SetIt := true;
        Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel 1 typed;close typed;');
    end;

    [Test]
    [HandlerFunctions('RowsHandler')]
    procedure OneRowSetVetoed()
    begin
        Log.Start(1, false, false);
        SetIt := true;
        Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel 1 typed;run typed;');
        if GetLastErrorCode() <> 'FormCloseNotAllowed' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('RowsHandler')]
    procedure NoRowLeftOpen()
    begin
        Log.Start(0, true, false);
        Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel  ;close ;');
    end;

    [Test]
    [HandlerFunctions('RowsHandler')]
    procedure SeveralRowsLeftOpen()
    begin
        Log.Start(3, true, false);
        Report.Run(Report::"NB RS Rows");
    end;

    [Test]
    [HandlerFunctions('RowsHandler')]
    procedure QueryCloseRaises()
    begin
        Log.Start(1, true, true);
        Report.Run(Report::"NB RS Rows");
    end;

    [Test]
    [HandlerFunctions('NoRowHandler')]
    procedure SectionVariableWithoutRow()
    begin
        Report.Run(Report::"NB RS No Row");
    end;

    [Test]
    [HandlerFunctions('CodeHandler')]
    procedure SectionCodeVariable()
    begin
        Report.Run(Report::"NB RS Code");
    end;

    [RequestPageHandler]
    procedure ImportHandler(var Page: TestRequestPage "NB RS Import")
    begin
        Log.Add(Page.CodeCtl.Value() + ' ' + Format(Page.FlagCtl.AsBoolean(), 0, 9));
    end;

    [RequestPageHandler]
    procedure ImportOkHandler(var Page: TestRequestPage "NB RS Import")
    begin
        Page.FlagCtl.SetValue(false);
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure RowsHandler(var Page: TestRequestPage "NB RS Rows")
    begin
        if SetIt then
            Page.DescrCtl.SetValue('typed');
    end;

    [RequestPageHandler]
    procedure NoRowHandler(var Page: TestRequestPage "NB RS No Row")
    begin
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure CodeHandler(var Page: TestRequestPage "NB RS Code")
    begin
        Page.OK().Invoke();
    end;

    local procedure AssertLog(Expected: Text)
    begin
        if Log.Joined() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.Joined());
    end;
}
