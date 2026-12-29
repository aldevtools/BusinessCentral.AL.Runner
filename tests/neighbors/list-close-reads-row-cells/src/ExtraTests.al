codeunit 78447 "CRD Extra Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Host: Record "CRD Host";
        Observer: Codeunit "Probe Observer"; // global: a `_More` test reads the rest of a cut observation from it
        Log: Codeunit "CRD Log";
        i: Integer;

    [Test]
    [HandlerFunctions('List_Lookup_OpenOnly_Cancel_Handler')]
    procedure List_Lookup_OpenOnly_Cancel()
    var
        P: TestPage "CRD List G";
        Pg: Page "CRD List G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.LookupMode(true);
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; calls=; at=A; close=GA QA XA');
    end;

    [ModalPageHandler]
    procedure List_Lookup_OpenOnly_Cancel_Handler(var P: TestPage "CRD List G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('List_Lookup_OpenOnly_OK_Handler')]
    procedure List_Lookup_OpenOnly_OK()
    var
        P: TestPage "CRD List G";
        Pg: Page "CRD List G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.LookupMode(true);
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; calls=; at=A; close=QA XA');
    end;

    [ModalPageHandler]
    procedure List_Lookup_OpenOnly_OK_Handler(var P: TestPage "CRD List G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('List_Lookup_Both_OpenOnly_Cancel_Handler')]
    procedure List_Lookup_Both_OpenOnly_Cancel()
    var
        P: TestPage "CRD List B";
        Pg: Page "CRD List B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.LookupMode(true);
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; calls=; at=A; close=GA CA QA XA');
    end;

    [ModalPageHandler]
    procedure List_Lookup_Both_OpenOnly_Cancel_Handler(var P: TestPage "CRD List B")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('List_Lookup_Both_Next_Cancel_Handler')]
    procedure List_Lookup_Both_Next_Cancel()
    var
        P: TestPage "CRD List B";
        Pg: Page "CRD List B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.LookupMode(true);
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; next=Yes; calls=GB GB CB; at=B; close=GB CB QB XB');
    end;

    [ModalPageHandler]
    procedure List_Lookup_Both_Next_Cancel_Handler(var P: TestPage "CRD List B")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Cancel().Invoke();
    end;

    local procedure Seed()
    begin
        Observer.Discard();
        Row.DeleteAll();
        Host.DeleteAll();
        AddRow('A', 'H1');
        AddRow('B', 'H1');
        AddRow('C', 'H1');
        AddHost('H1');
        AddHost('H2');
        Log.Take();
    end;

    local procedure AddRow(No: Code[10]; HostNo: Code[10])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := 'n' + No;
        Row."Host No." := HostNo;
        Row.Insert();
    end;

    local procedure AddHost(No: Code[10])
    begin
        Host.Init();
        Host."No." := No;
        Host.Insert();
    end;
}
