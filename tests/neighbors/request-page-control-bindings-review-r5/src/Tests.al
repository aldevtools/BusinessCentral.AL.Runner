codeunit 77199 "NB R5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB R5 Log";
        Storing: Boolean;

    [Test]
    [HandlerFunctions('RunHandler,ModalHandler,ExtItemHandler,ExtTriggerHandler,ArrayHandler')]
    procedure T1_Stores()
    var
        ExtVar: Report "NB R5 Ext Item";
    begin
        Storing := true;
        Report.Run(Report::"NB R5 Run");
        Report.RunModal(Report::"NB R5 Modal");
        ExtVar.Run();
        Report.Run(Report::"NB R5 Ext Trigger");
        Report.RunModal(Report::"NB R5 Array");
        Log.Take();
    end;

    [Test]
    [HandlerFunctions('RunHandler')]
    procedure T2_ViewWithoutAndOnRequestPage()
    begin
        Storing := false;
        Log.Take();
        Report.Run(Report::"NB R5 Run", false);
        Expect('<|Id|Yes>', Log.Take());
        Report.Run(Report::"NB R5 Run");
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure T4_TwoDataItemsRunModal()
    begin
        Storing := false;
        Log.Take();
        Report.RunModal(Report::"NB R5 Modal", false);
        Expect('<><>', Log.Take());
        Report.RunModal(Report::"NB R5 Modal");
    end;

    [Test]
    [HandlerFunctions('ExtItemHandler')]
    procedure T5_ExtensionAddsDataItem()
    var
        ExtVar: Report "NB R5 Ext Item";
    begin
        Storing := false;
        ExtVar.Run();
    end;

    [Test]
    [HandlerFunctions('ExtTriggerHandler')]
    procedure T6_ExtensionTrigger()
    begin
        Storing := false;
        Log.Take();
        Report.Run(Report::"NB R5 Ext Trigger", false);
        Expect('<|No|0>', Log.Take());
        Report.Run(Report::"NB R5 Ext Trigger");
    end;

    [Test]
    [HandlerFunctions('ArrayHandler')]
    procedure T7_ArrayElementRunModal()
    begin
        Storing := false;
        Report.RunModal(Report::"NB R5 Array");
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, shown %2', Expected, Actual);
    end;

    [RequestPageHandler]
    procedure RunHandler(var TP: TestRequestPage "NB R5 Run")
    begin
        if Storing then begin
            TP.Item.SetFilter(Name, 'A*');
            TP.OK().Invoke();
        end else begin
            Expect('', TP.Item.GetFilter(Name));
            TP.Cancel().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure ModalHandler(var TP: TestRequestPage "NB R5 Modal")
    begin
        if Storing then begin
            TP.Item.SetFilter(Name, 'A*');
            TP.Item2.SetFilter(Name, 'B*');
            TP.OK().Invoke();
        end else begin
            Expect('', TP.Item.GetFilter(Name) + TP.Item2.GetFilter(Name));
            TP.Cancel().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure ExtItemHandler(var TP: TestRequestPage "NB R5 Ext Item")
    begin
        if Storing then begin
            TP.XTC.SetValue('abc');
            TP.XBC.SetValue(true);
            TP.XIC.SetValue(7);
            TP.OK().Invoke();
        end else begin
            Expect('|No|0', TP.XTC.Value() + '|' + TP.XBC.Value() + '|' + TP.XIC.Value());
            TP.Cancel().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure ExtTriggerHandler(var TP: TestRequestPage "NB R5 Ext Trigger")
    begin
        if Storing then begin
            TP.XTC.SetValue('abc');
            TP.XBC.SetValue(true);
            TP.XIC.SetValue(7);
            TP.OK().Invoke();
        end else begin
            Expect('|No|0', TP.XTC.Value() + '|' + TP.XBC.Value() + '|' + TP.XIC.Value());
            TP.Cancel().Invoke();
        end;
    end;

    [RequestPageHandler]
    procedure ArrayHandler(var TP: TestRequestPage "NB R5 Array")
    begin
        if Storing then begin
            TP.AC.SetValue('abc');
            TP.OK().Invoke();
        end else begin
            Expect('', TP.AC.Value());
            TP.Cancel().Invoke();
        end;
    end;
}
