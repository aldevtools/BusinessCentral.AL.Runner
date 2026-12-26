codeunit 78443 "CRD Cancel Tests"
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
    [HandlerFunctions('List_Lookup_Next_Cancel_Handler')]
    procedure List_Lookup_Next_Cancel()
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
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB GB QB XB');
    end;

    [ModalPageHandler]
    procedure List_Lookup_Next_Cancel_Handler(var P: TestPage "CRD List G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('List_Lookup_Next_OK_Handler')]
    procedure List_Lookup_Next_OK()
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
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [ModalPageHandler]
    procedure List_Lookup_Next_OK_Handler(var P: TestPage "CRD List G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Sheet_Lookup_Next_Cancel_Handler')]
    procedure Sheet_Lookup_Next_Cancel()
    var
        P: TestPage "CRD Sheet G";
        Pg: Page "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.LookupMode(true);
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB GB QB XB');
    end;

    [ModalPageHandler]
    procedure Sheet_Lookup_Next_Cancel_Handler(var P: TestPage "CRD Sheet G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('Sheet_Lookup_Next_OK_Handler')]
    procedure Sheet_Lookup_Next_OK()
    var
        P: TestPage "CRD Sheet G";
        Pg: Page "CRD Sheet G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.LookupMode(true);
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [ModalPageHandler]
    procedure Sheet_Lookup_Next_OK_Handler(var P: TestPage "CRD Sheet G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Dialog_Next_Cancel_Handler')]
    procedure Dialog_Next_Cancel()
    var
        P: TestPage "CRD Dialog G";
        Pg: Page "CRD Dialog G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [ModalPageHandler]
    procedure Dialog_Next_Cancel_Handler(var P: TestPage "CRD Dialog G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('List_Modal_Next_OK_Handler')]
    procedure List_Modal_Next_OK()
    var
        P: TestPage "CRD List G";
        Pg: Page "CRD List G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        Pg.RunModal();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [ModalPageHandler]
    procedure List_Modal_Next_OK_Handler(var P: TestPage "CRD List G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Relation_Next_OK_Handler')]
    procedure Relation_Next_OK()
    var
        L: TestPage "CRD List G";
        P: TestPage "CRD Card Host";
    begin
        Seed();
        L.OpenView();
        L.Close();
        P.OpenEdit();
        Log.Take();
        P."Row No.".Lookup();
        Observer.Observe('close', Log.Take());
        Observer.Observe('value', P."Row No.".Value());
        P.Close();
        Observer.Check('open=GA GB GC; next=Yes; calls=; at=B; close=GB QB XB; value=B');
    end;

    [ModalPageHandler]
    procedure Relation_Next_OK_Handler(var P: TestPage "CRD List G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Relation_Next_Cancel_Handler')]
    procedure Relation_Next_Cancel()
    var
        L: TestPage "CRD List G";
        P: TestPage "CRD Card Host";
    begin
        Seed();
        L.OpenView();
        L.Close();
        P.OpenEdit();
        Log.Take();
        P."Row No.".Lookup();
        Observer.Observe('close', Log.Take());
        Observer.Observe('value', P."Row No.".Value());
        P.Close();
        Observer.Check('open=GA GB GC; next=Yes; calls=; at=B; close=GB QB XB; value=');
    end;

    [ModalPageHandler]
    procedure Relation_Next_Cancel_Handler(var P: TestPage "CRD List G")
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
