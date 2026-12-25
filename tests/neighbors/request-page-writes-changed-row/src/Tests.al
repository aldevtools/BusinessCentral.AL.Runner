codeunit 50120 "NB Request Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Ctl: Codeunit "NB Ctl";
        Change: Text;
        CloseWith: Text;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_Set_OK()
    begin
        Run(Report::"NB Temp", '', 'Set', 'OK', 'open;modify typed;query typed/typed;pre typed;');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_Set_Cancel()
    begin
        Run(Report::"NB Temp", '', 'Set', 'Cancel', 'open;modify typed;query typed/typed;');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_SetBack_OK()
    begin
        Run(Report::"NB Temp", '', 'Back', 'OK', 'open;modify stored;query stored/stored;pre stored;');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_Untouched_OK()
    begin
        Run(Report::"NB Temp", '', 'None', 'OK', 'open;query stored/stored;pre stored;');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_Veto_OK()
    begin
        Run(Report::"NB Temp", 'veto', 'Set', 'OK', 'open;modify typed;query typed/stored;pre typed;');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_Veto_Cancel()
    begin
        Run(Report::"NB Temp", 'veto', 'Set', 'Cancel', 'open;modify typed;query stored/stored;');
    end;

    [Test]
    [HandlerFunctions('DbHandler')]
    procedure Db_Set_OK()
    begin
        Run(Report::"NB Db", '', 'Set', 'OK', 'open;modify typed;query typed/typed;pre typed;');
    end;

    [Test]
    [HandlerFunctions('DbHandler')]
    procedure Db_Set_Cancel()
    begin
        Run(Report::"NB Db", '', 'Set', 'Cancel', 'open;modify typed;query typed/typed;');
    end;

    [Test]
    [HandlerFunctions('DbHandler')]
    procedure Db_SetBack_OK()
    begin
        Run(Report::"NB Db", '', 'Back', 'OK', 'open;modify stored;query stored/stored;pre stored;');
    end;

    [Test]
    [HandlerFunctions('DbHandler')]
    procedure Db_Veto_OK()
    begin
        Run(Report::"NB Db", 'veto', 'Set', 'OK', 'open;modify typed;query typed/stored;pre typed;');
    end;

    [Test]
    [HandlerFunctions('DbHandler')]
    procedure Db_Veto_Cancel()
    begin
        Run(Report::"NB Db", 'veto', 'Set', 'Cancel', 'open;modify typed;query stored/stored;');
    end;

    [Test]
    [HandlerFunctions('TempCodedHandler')]
    procedure TempCoded_Set_OK()
    begin
        Run(Report::"NB TempCoded", '', 'Set', 'OK', 'open;modify typed;tableModify;query typed/typed;pre typed;');
    end;

    [Test]
    [HandlerFunctions('TempCodedHandler')]
    procedure TempCoded_SetBack_Cancel()
    begin
        Run(Report::"NB TempCoded", '', 'Back', 'Cancel', 'open;modify stored;tableModify;query stored/stored;');
    end;

    [Test]
    [HandlerFunctions('DbCodedHandler')]
    procedure DbCoded_Set_Cancel()
    begin
        Run(Report::"NB DbCoded", '', 'Set', 'Cancel', 'open;modify typed;tableModify;query typed/typed;');
    end;

    [Test]
    [HandlerFunctions('DbCodedHandler')]
    procedure DbCoded_SetBack_OK()
    begin
        Run(Report::"NB DbCoded", '', 'Back', 'OK', 'open;modify stored;tableModify;query stored/stored;pre stored;');
    end;

    [Test]
    [HandlerFunctions('DbCodedHandler')]
    procedure DbCoded_Veto_OK()
    begin
        Run(Report::"NB DbCoded", 'veto', 'Set', 'OK', 'open;modify typed;query typed/stored;pre typed;');
    end;

    [Test]
    [HandlerFunctions('TempLockedHandler')]
    procedure TempLocked_Set_OK()
    begin
        Run(Report::"NB TempLocked", '', 'Set', 'OK', 'open;query typed/stored;pre typed;');
    end;

    [Test]
    [HandlerFunctions('TempLockedHandler')]
    procedure TempLocked_Set_Cancel()
    begin
        Run(Report::"NB TempLocked", '', 'Set', 'Cancel', 'open;query stored/stored;');
    end;

    [Test]
    [HandlerFunctions('DbLockedHandler')]
    procedure DbLocked_Set_OK()
    begin
        Run(Report::"NB DbLocked", '', 'Set', 'OK', 'open;query typed/stored;pre typed;');
    end;

    [Test]
    [HandlerFunctions('DbLockedHandler')]
    procedure DbLocked_Set_Cancel()
    begin
        Run(Report::"NB DbLocked", '', 'Set', 'Cancel', 'open;query stored/stored;');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_EditByCode_OK()
    begin
        Run(Report::"NB Temp", '', 'Var', 'OK', '?');
    end;

    [Test]
    [HandlerFunctions('DbHandler')]
    procedure Db_EditByCode_OK()
    begin
        Run(Report::"NB Db", '', 'Var', 'OK', 'open;modify code;query code/code;pre code;');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_KeySet_OK()
    begin
        Run(Report::"NB Temp", '', 'Key', 'OK', '?');
    end;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_PageError_OK()
    begin
        Run(Report::"NB Temp", 'pageError', 'Set', 'OK', '?');
    end;

    [Test]
    [HandlerFunctions('DbCodedHandler')]
    procedure DbCoded_TableError_OK()
    begin
        Run(Report::"NB DbCoded", 'tableError', 'Set', 'OK', '?');
    end;

    [RequestPageHandler]
    procedure TempHandler(var RP: TestRequestPage "NB Temp")
    begin
        case Change of
            'Set':
                RP.DescrCtl.SetValue('typed');
            'Back':
                begin
                    RP.DescrCtl.SetValue('typed');
                    RP.DescrCtl.SetValue('stored');
                end;
            'Var':
                RP.VarCtl.SetValue('typed');
            'Key':
                RP.KeyCtl.SetValue(2);
        end;
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure DbHandler(var RP: TestRequestPage "NB Db")
    begin
        case Change of
            'Set':
                RP.DescrCtl.SetValue('typed');
            'Back':
                begin
                    RP.DescrCtl.SetValue('typed');
                    RP.DescrCtl.SetValue('stored');
                end;
            'Var':
                RP.VarCtl.SetValue('typed');
            'Key':
                RP.KeyCtl.SetValue(2);
        end;
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TempCodedHandler(var RP: TestRequestPage "NB TempCoded")
    begin
        case Change of
            'Set':
                RP.DescrCtl.SetValue('typed');
            'Back':
                begin
                    RP.DescrCtl.SetValue('typed');
                    RP.DescrCtl.SetValue('stored');
                end;
            'Var':
                RP.VarCtl.SetValue('typed');
            'Key':
                RP.KeyCtl.SetValue(2);
        end;
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure DbCodedHandler(var RP: TestRequestPage "NB DbCoded")
    begin
        case Change of
            'Set':
                RP.DescrCtl.SetValue('typed');
            'Back':
                begin
                    RP.DescrCtl.SetValue('typed');
                    RP.DescrCtl.SetValue('stored');
                end;
            'Var':
                RP.VarCtl.SetValue('typed');
            'Key':
                RP.KeyCtl.SetValue(2);
        end;
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TempLockedHandler(var RP: TestRequestPage "NB TempLocked")
    begin
        case Change of
            'Set':
                RP.DescrCtl.SetValue('typed');
            'Back':
                begin
                    RP.DescrCtl.SetValue('typed');
                    RP.DescrCtl.SetValue('stored');
                end;
            'Var':
                RP.VarCtl.SetValue('typed');
            'Key':
                RP.KeyCtl.SetValue(2);
        end;
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure DbLockedHandler(var RP: TestRequestPage "NB DbLocked")
    begin
        case Change of
            'Set':
                RP.DescrCtl.SetValue('typed');
            'Back':
                begin
                    RP.DescrCtl.SetValue('typed');
                    RP.DescrCtl.SetValue('stored');
                end;
            'Var':
                RP.VarCtl.SetValue('typed');
            'Key':
                RP.KeyCtl.SetValue(2);
        end;
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    // '?': the shape is not measured; the runner must refuse it before the comparison.
    local procedure Run(ReportId: Integer; Flag: Text; NewChange: Text; NewClose: Text; Expected: Text)
    var
        Plain: Record "NB Plain";
        Coded: Record "NB Coded";
    begin
        Plain.DeleteAll();
        Coded.DeleteAll();
        Plain.Id := 1;
        Plain.Descr := 'stored';
        Plain.Insert();
        Coded.Id := 1;
        Coded.Descr := 'stored';
        Coded.Insert();
        Commit();
        Change := NewChange;
        CloseWith := NewClose;
        Ctl.Reset(Flag);
        Report.Run(ReportId);
        if Ctl.Trace() <> Expected then
            Error('expected %1 but was %2', Expected, Ctl.Trace());
    end;
}
