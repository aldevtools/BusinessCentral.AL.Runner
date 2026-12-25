codeunit 50121 "NB Global Row Tests"
{
    Subtype = Test;

    var
        Ctl: Codeunit "NB Ctl";
        Change: Text;
        CloseWith: Text;

    [Test]
    [HandlerFunctions('GlobalHandler')]
    procedure Global_Set_OK()
    begin
        Seed('', 'Set', 'OK');
        Report.Run(Report::"NB RGlobal");
        Check('open;tableModify;global typed was stored;database 50103;query typed;');
    end;

    [Test]
    [HandlerFunctions('GlobalHandler')]
    procedure Global_Set_Cancel()
    begin
        Seed('', 'Set', 'Cancel');
        Report.Run(Report::"NB RGlobal");
        Check('open;tableModify;global typed was stored;database 50103;query typed;');
    end;

    [Test]
    [HandlerFunctions('NoDbHandler')]
    procedure NoDbEvents_Set_OK()
    begin
        Seed('', 'Set', 'OK');
        Report.Run(Report::"NB RNoDbEvents");
        Check('open;tableModify;global typed was stored;query typed;');
    end;

    [Test]
    [HandlerFunctions('GlobalHandler')]
    procedure Global_Nested_OK()
    begin
        Seed('nested', 'Set', 'OK');
        Report.Run(Report::"NB RGlobal");
        Check('open;tableModify;tableModify;database 50105;global typed was stored;database 50103;query typed;');
    end;

    [Test]
    [HandlerFunctions('GlobalHandler')]
    procedure Global_SetBackError_OK()
    begin
        Seed('globalError', 'Back', 'OK');
        Report.Run(Report::"NB RGlobal");
        Check('?');
    end;

    [Test]
    [HandlerFunctions('DbBareHandler')]
    procedure DbBare_SetBack_OK()
    begin
        Seed('', 'Back', 'OK');
        Report.Run(Report::"NB RDbBare");
        Check('open;query stored;');
    end;

    [Test]
    [HandlerFunctions('TempBareHandler')]
    procedure TempBare_SetBack_OK()
    begin
        Seed('', 'Back', 'OK');
        Report.Run(Report::"NB RTempBare");
        Check('open;query stored;');
    end;

    [Test]
    procedure Card_Set_Close()
    var
        P: TestPage "NB Card";
    begin
        Seed('', 'Set', 'OK');
        P.OpenEdit();
        P.DescrCtl.SetValue('typed');
        P.Close();
        Check('tableModify;database 50103;');
    end;

    [RequestPageHandler]
    procedure GlobalHandler(var RP: TestRequestPage "NB RGlobal")
    begin
        RP.DescrCtl.SetValue('typed');
        if Change = 'Back' then
            RP.DescrCtl.SetValue('stored');
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure NoDbHandler(var RP: TestRequestPage "NB RNoDbEvents")
    begin
        RP.DescrCtl.SetValue('typed');
        if Change = 'Back' then
            RP.DescrCtl.SetValue('stored');
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure DbBareHandler(var RP: TestRequestPage "NB RDbBare")
    begin
        RP.DescrCtl.SetValue('typed');
        if Change = 'Back' then
            RP.DescrCtl.SetValue('stored');
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TempBareHandler(var RP: TestRequestPage "NB RTempBare")
    begin
        RP.DescrCtl.SetValue('typed');
        if Change = 'Back' then
            RP.DescrCtl.SetValue('stored');
        if CloseWith = 'OK' then
            RP.OK().Invoke()
        else
            RP.Cancel().Invoke();
    end;

    local procedure Seed(Flag: Text; NewChange: Text; NewClose: Text)
    var
        G: Record "NB Global";
        N: Record "NB NoDbEvents";
        O: Record "NB Other";
        B: Record "NB Bare";
    begin
        G.DeleteAll();
        N.DeleteAll();
        O.DeleteAll();
        B.DeleteAll();
        G.Id := 1;
        G.Descr := 'stored';
        G.Insert();
        N.Id := 1;
        N.Descr := 'stored';
        N.Insert();
        O.Id := 1;
        O.Descr := 'stored';
        O.Insert();
        B.Id := 1;
        B.Descr := 'stored';
        B.Insert();
        Commit();
        Change := NewChange;
        CloseWith := NewClose;
        Ctl.Reset(Flag);
    end;

    // '?': the runner must refuse the shape before the comparison.
    local procedure Check(Expected: Text)
    begin
        if Ctl.Trace() <> Expected then
            Error('expected %1 but was %2', Expected, Ctl.Trace());
    end;
}
