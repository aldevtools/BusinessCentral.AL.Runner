// The shapes main answers run first: a refused test of main flags the tests that follow it.
codeunit 50119 "NB Request Main Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Ctl: Codeunit "NB Ctl";
        Change: Text;
        CloseWith: Text;

    [Test]
    [HandlerFunctions('TempHandler')]
    procedure Temp_Untouched_OK()
    begin
        Run(Report::"NB Temp", '', 'None', 'OK', 'open;query stored/stored;pre stored;');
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
    procedure Db_Veto_OK()
    begin
        Run(Report::"NB Db", 'veto', 'Set', 'OK', 'open;modify typed;query typed/stored;pre typed;');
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
