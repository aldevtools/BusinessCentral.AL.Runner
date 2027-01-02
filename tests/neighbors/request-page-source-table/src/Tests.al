// One test per neighbor row of the area table: a request page with a source table whose handler returns.
codeunit 77191 "NB RS Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB RS Log";

    [Test]
    [HandlerFunctions('ImportHandler')]
    procedure ReporterPageLeftOpen()
    begin
        Log.Start(1, true, false);
        Report.Run(Report::"NB RS Import");
        AssertLog('true;query Cancel  true;');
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
    [HandlerFunctions('SetHandler')]
    procedure OneRowSetLeftOpen()
    begin
        Log.Start(1, true, false);
        Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel 1 typed;close typed;');
    end;

    [Test]
    [HandlerFunctions('SetHandler')]
    procedure OneRowSetVetoed()
    begin
        Log.Start(1, false, false);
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
        AssertLog('query Cancel 1 ;close ;');
    end;

    [Test]
    [HandlerFunctions('RowsHandler')]
    procedure SeveralRowsFilteredToOne()
    begin
        Log.Start(3, true, false);
        Log.FilterToOne();
        Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel 1 ;close ;');
    end;

    [Test]
    [HandlerFunctions('RowsHandler,RaisedMessage')]
    procedure QueryCloseRaises()
    begin
        Log.Start(1, true, true);
        Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel 1 ;message raised;run ;');
        AssertLastErrorCode('Dialog');
    end;

    [Test]
    [HandlerFunctions('RowsOkHandler')]
    procedure OkRefusedThenClosed()
    begin
        Log.Start(1, true, false);
        Log.RefuseOnce();
        Report.Run(Report::"NB RS Rows");
        AssertLog('query OK 1 ;query Cancel 1 ;close ;');
        AssertLastErrorCode('FormCloseNotAllowed');
    end;

    [Test]
    [HandlerFunctions('SetOkHandler')]
    procedure SetBeforeRefusedOk()
    begin
        Log.Start(1, false, false);
        Report.Run(Report::"NB RS Rows");
        AssertLog('query OK 1 typed;query Cancel 1 typed;run typed;');
        AssertLastErrorCode('FormCloseNotAllowed');
    end;

    [Test]
    [HandlerFunctions('SetHandler')]
    procedure SetWithoutRow()
    begin
        Log.Start(0, true, false);
        asserterror Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel  ;close ;');
        AssertLastErrorCode('TestRowNotFound');
    end;

    [Test]
    [HandlerFunctions('SetHandler')]
    procedure SetWithoutRowVetoed()
    begin
        Log.Start(0, false, false);
        asserterror Report.Run(Report::"NB RS Rows");
        AssertLog('query Cancel  ;');
        AssertLastErrorCode('TestRowNotFound');
    end;

    [Test]
    [HandlerFunctions('BlankThenCancelHandler')]
    procedure CancelWithoutRowReadsBlank()
    begin
        Log.Start(0, true, false);
        Report.Run(Report::"NB RS Triggers");
        AssertLog('shown ;query Cancel;');
    end;

    [Test]
    [HandlerFunctions('TriggersHandler')]
    procedure DataItemControlVetoed()
    begin
        Log.Start(1, false, false);
        Report.Run(Report::"NB RS Triggers");
        AssertLog('current;query Cancel;run;');
        AssertLastErrorCode('FormCloseNotAllowed');
    end;

    [Test]
    [HandlerFunctions('NoRowHandler')]
    procedure SectionVariableWithoutRow()
    begin
        Log.Start(0, true, false);
        Report.Run(Report::"NB RS No Row");
        AssertLog('shown [];');
    end;

    // Refused on both sides: it stays after the tests whose rows carry only assumption ids.
    [Test]
    [HandlerFunctions('RowsHandler')]
    procedure WriteAtQueryCloseVetoed()
    begin
        Log.Start(1, false, false);
        Log.WriteAtQueryClose();
        Report.Run(Report::"NB RS Rows");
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
        Log.Add(Format(Page.FlagCtl.AsBoolean(), 0, 9));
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
    end;

    [RequestPageHandler]
    procedure SetHandler(var Page: TestRequestPage "NB RS Rows")
    begin
        Page.DescrCtl.SetValue('typed');
    end;

    [RequestPageHandler]
    procedure RowsOkHandler(var Page: TestRequestPage "NB RS Rows")
    begin
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SetOkHandler(var Page: TestRequestPage "NB RS Rows")
    begin
        Page.DescrCtl.SetValue('typed');
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NoRowHandler(var Page: TestRequestPage "NB RS No Row")
    begin
        Log.Add('shown [' + Page.TxCtl.Value() + ']');
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure CodeHandler(var Page: TestRequestPage "NB RS Code")
    begin
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure BlankThenCancelHandler(var Page: TestRequestPage "NB RS Triggers")
    begin
        Log.Add('shown ' + Page.GlobalCtl.Value());
        Page.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TriggersHandler(var Page: TestRequestPage "NB RS Triggers")
    begin
    end;

    [MessageHandler]
    procedure RaisedMessage(Message: Text[1024])
    begin
        Log.Add('message ' + Message);
    end;

    local procedure AssertLastErrorCode(Expected: Text)
    begin
        if GetLastErrorCode() <> Expected then
            Error('expected code <%1>, got <%2>', Expected, GetLastErrorCode());
    end;

    local procedure AssertLog(Expected: Text)
    begin
        if Log.Joined() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.Joined());
    end;
}
