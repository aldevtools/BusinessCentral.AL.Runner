codeunit 71150 "NRX Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NRX Log";
        DL: Codeunit "NRX Dep Log";
        Cancel: Boolean;

    local procedure Seed()
    var
        Row: Record "NRX Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        L.Take();
        DL.Take();
        Cancel := false;
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('OneHandler')]
    procedure One_VariableRunModal()
    var
        Rep: Report "NRX One";
    begin
        Seed();
        Rep.RunModal();
        Check('base open;ext open;base validate;ext after;base pre;ext pre note=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('OneHandler')]
    procedure One_ExtensionProcedureThenRunModal()
    var
        Rep: Report "NRX One";
    begin
        Seed();
        Rep.SetNote('x');
        Rep.RunModal();
        Check('base open;ext open;base validate;ext after;base pre;ext pre note=x;', L.Take());
    end;

    [Test]
    [HandlerFunctions('OneHandler')]
    procedure One_VariableRunRequestPage()
    var
        Rep: Report "NRX One";
    begin
        Seed();
        Rep.RunRequestPage();
        Check('base open;ext open;base validate;ext after;', L.Take());
    end;

    [Test]
    [HandlerFunctions('ErrHandler')]
    procedure Err_BaseValidateRaises()
    begin
        Seed();
        asserterror Report.RunModal(Report::"NRX Err", true);
        Check('boom', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('WritesHandler')]
    procedure Writes_OpenPageSetsOwnVariable()
    begin
        Seed();
        Report.RunModal(Report::"NRX Writes", true);
        Check('ext pre flag=Yes;', L.Take());
    end;

    [Test]
    [HandlerFunctions('AddedValidateHandler')]
    procedure AddedControl_OnValidate()
    begin
        Seed();
        Report.RunModal(Report::"NRX AddedValidate", true);
        Check('ext validate;ext pre own=2;', L.Take());
    end;

    [Test]
    [HandlerFunctions('QueryCloseHandler')]
    procedure Extension_OnQueryClosePage()
    begin
        Seed();
        Report.RunModal(Report::"NRX QueryClose", true);
        Check('ext query close;ext pre;', L.Take());
    end;

    [Test]
    [HandlerFunctions('SavedHandler')]
    procedure Base_SaveValues()
    begin
        Seed();
        Report.RunModal(Report::"NRX Saved", true);
        Check('ext open;ext pre;', L.Take());
    end;

    [Test]
    [HandlerFunctions('BuiltinHandler')]
    procedure Extension_OpenPageCallsBuiltin()
    begin
        Seed();
        Report.RunModal(Report::"NRX Builtin", true);
        Check('EXT OPEN;ext pre;', L.Take());
    end;

    [Test]
    [HandlerFunctions('DepHandler')]
    procedure Extension_OfAnotherApp()
    begin
        Seed();
        Report.RunModal(Report::"NRX Dep Base", true);
        Check('base open;ext open;base pre;ext pre;', DL.Take());
    end;

    [Test]
    [HandlerFunctions('CuMessageHandler,MessageHandler')]
    procedure Extension_OpenPageCallsCodeunitMessage()
    begin
        Seed();
        Report.RunModal(Report::"NRX CuMessage", true);
        Check('message ext open;ext pre;', L.Take());
    end;

    [Test]
    [HandlerFunctions('CuPutHandler')]
    procedure Extension_ProcedureCallsCodeunitOverwrite()
    begin
        Seed();
        Report.RunModal(Report::"NRX CuPut", true);
        Check('ext openext pre;', L.Take());
    end;

    [Test]
    [HandlerFunctions('BaseWritesHandler')]
    procedure Base_OpenPageWritesVariable()
    begin
        Seed();
        Report.RunModal(Report::"NRX BaseWrites", true);
        Check('ext open;ext pre main=5;', L.Take());
    end;

    [Test]
    [HandlerFunctions('BaseProcHandler')]
    procedure Base_OpenPageCallsProcedureThatWrites()
    begin
        Seed();
        Report.RunModal(Report::"NRX BaseProc", true);
        Check('ext open;base pre main=7;ext pre;', L.Take());
    end;

    [MessageHandler]
    procedure MessageHandler(Msg: Text)
    begin
        L.Add('message ' + Msg);
    end;

    [RequestPageHandler]
    procedure CuMessageHandler(var RP: TestRequestPage "NRX CuMessage")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure CuPutHandler(var RP: TestRequestPage "NRX CuPut")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure BaseWritesHandler(var RP: TestRequestPage "NRX BaseWrites")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure BaseProcHandler(var RP: TestRequestPage "NRX BaseProc")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure OneHandler(var RP: TestRequestPage "NRX One")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;


    [RequestPageHandler]
    procedure ErrHandler(var RP: TestRequestPage "NRX Err")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure WritesHandler(var RP: TestRequestPage "NRX Writes")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure AddedValidateHandler(var RP: TestRequestPage "NRX AddedValidate")
    begin
        RP.ExtCtl.SetValue(2);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure QueryCloseHandler(var RP: TestRequestPage "NRX QueryClose")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure SavedHandler(var RP: TestRequestPage "NRX Saved")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure BuiltinHandler(var RP: TestRequestPage "NRX Builtin")
    begin
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure DepHandler(var RP: TestRequestPage "NRX Dep Base")
    begin
        RP.OK().Invoke();
    end;

}

// The shapes the head runs, apart from the refused ones so that no refused test runs before them.
codeunit 71151 "NRX Pinned Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NRX Log";
        DL: Codeunit "NRX Dep Log";
        Cancel: Boolean;

    local procedure Seed()
    var
        Row: Record "NRX Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        L.Take();
        DL.Take();
        Cancel := false;
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('OneHandler')]
    procedure One_StaticRunModal_PinnedOrder()
    begin
        Seed();
        Report.RunModal(Report::"NRX One", true);
        Check('base open;ext open;base validate;ext after;base pre;ext pre note=;', L.Take());
    end;

    [Test]
    [HandlerFunctions('TwoHandler')]
    procedure Two_Cancel_PinnedOrder()
    begin
        Seed();
        Cancel := true;
        Report.Run(Report::"NRX Two");
        Check('base open;ext1 open own=0;ext2 open;base close;ext1 close own=3;ext2 close main=0;', L.Take());
    end;

    [Test]
    [HandlerFunctions('TwoHandler')]
    procedure Two_OK_PinnedOrder()
    begin
        Seed();
        Report.Run(Report::"NRX Two");
        Check('base open;ext1 open own=0;ext2 open;base close;ext1 close own=3;ext2 close main=5;ext1 pre;ext2 pre;', L.Take());
    end;

    [Test]
    [HandlerFunctions('NoCtlHandler')]
    procedure NoBaseControl_ReachesTheRun()
    begin
        Seed();
        Report.Run(Report::"NRX NoCtl");
        Check('base pre noctl=4 base=0;ext pre;', L.Take());
    end;

    [Test]
    [HandlerFunctions('NoCtlHandler')]
    procedure NoBaseControl_RunRequestPage_ParametersText()
    var
        Parameters: Text;
    begin
        Seed();
        Parameters := Report.RunRequestPage(Report::"NRX NoCtl");
        if StrPos(Parameters, '<Field name="BaseVal">0</Field><Field name="NoCtlVal">4</Field>') = 0 then
            Error('parameters: %1', Parameters);
    end;

    [RequestPageHandler]
    procedure OneHandler(var RP: TestRequestPage "NRX One")
    begin
        RP.F1.SetValue(true);
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TwoHandler(var RP: TestRequestPage "NRX Two")
    begin
        RP.ExtOwn.SetValue(3);
        if Cancel then
            RP.Cancel().Invoke()
        else begin
            RP.MainCtl.SetValue(5);
            RP.OK().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure NoCtlHandler(var RP: TestRequestPage "NRX NoCtl")
    begin
        RP.ExtNoCtl.SetValue(4);
        RP.OK().Invoke();
    end;
}

// OnInitReport quits before the request page would open; in its own codeunit so that no refused test runs before it.
codeunit 71152 "NRX Quit Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Quit_VariableRunOpensNoPage()
    var
        L: Codeunit "NRX Log";
        Rep: Report "NRX Quit";
    begin
        L.Take();
        Rep.Run();
        if L.Take() <> 'base init;' then
            Error('the log was not [base init;]');
    end;
}
