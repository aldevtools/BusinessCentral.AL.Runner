codeunit 78441 "CRD Types Tests"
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
    procedure Dialog_Get_Next_Close()
    var
        P: TestPage "CRD Dialog G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [Test]
    [HandlerFunctions('Dialog_Get_Next_OK_Handler')]
    procedure Dialog_Get_Next_OK()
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
    procedure Dialog_Get_Next_OK_Handler(var P: TestPage "CRD Dialog G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    procedure Dialog_Both_Next_Close()
    var
        P: TestPage "CRD Dialog B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; next=Yes; calls=GB GB CB; at=B; close=QB XB');
    end;

    [Test]
    procedure Doc_Get_Next_Close()
    var
        P: TestPage "CRD Doc G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [Test]
    [HandlerFunctions('Doc_Get_Next_OK_Handler')]
    procedure Doc_Get_Next_OK()
    var
        P: TestPage "CRD Doc G";
        Pg: Page "CRD Doc G";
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
    procedure Doc_Get_Next_OK_Handler(var P: TestPage "CRD Doc G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    procedure Doc_Both_Next_Close()
    var
        P: TestPage "CRD Doc B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; next=Yes; calls=GB GB CB; at=B; close=QB XB');
    end;

    [Test]
    procedure ListPlus_Get_Next_Close()
    var
        P: TestPage "CRD ListPlus G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [Test]
    [HandlerFunctions('ListPlus_Get_Next_OK_Handler')]
    procedure ListPlus_Get_Next_OK()
    var
        P: TestPage "CRD ListPlus G";
        Pg: Page "CRD ListPlus G";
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
    procedure ListPlus_Get_Next_OK_Handler(var P: TestPage "CRD ListPlus G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    procedure ListPlus_Both_Next_Close()
    var
        P: TestPage "CRD ListPlus B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; next=Yes; calls=GB GB CB; at=B; close=QB XB');
    end;

    [Test]
    procedure Card_Get_Next_Close()
    var
        P: TestPage "CRD Card G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [Test]
    [HandlerFunctions('Card_Get_Next_OK_Handler')]
    procedure Card_Get_Next_OK()
    var
        P: TestPage "CRD Card G";
        Pg: Page "CRD Card G";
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
    procedure Card_Get_Next_OK_Handler(var P: TestPage "CRD Card G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    procedure Card_Both_Next_Close()
    var
        P: TestPage "CRD Card B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; next=Yes; calls=GB GB CB; at=B; close=QB XB');
    end;

    [Test]
    procedure Nav_Get_Next_Close()
    var
        P: TestPage "CRD Nav G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [Test]
    [HandlerFunctions('Nav_Get_Next_OK_Handler')]
    procedure Nav_Get_Next_OK()
    var
        P: TestPage "CRD Nav G";
        Pg: Page "CRD Nav G";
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
    procedure Nav_Get_Next_OK_Handler(var P: TestPage "CRD Nav G")
    begin
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.OK().Invoke();
    end;

    [Test]
    procedure Nav_Both_Next_Close()
    var
        P: TestPage "CRD Nav B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; next=Yes; calls=GB GB CB; at=B; close=QB XB');
    end;

    [Test]
    procedure Confirm_Get_Next_Close()
    var
        P: TestPage "CRD Confirm G";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; next=Yes; calls=; at=B; close=GB QB XB');
    end;

    [Test]
    procedure Confirm_Both_Next_Close()
    var
        P: TestPage "CRD Confirm B";
    begin
        Seed();
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA GA CA; next=Yes; calls=GB GB CB; at=B; close=QB XB');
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
