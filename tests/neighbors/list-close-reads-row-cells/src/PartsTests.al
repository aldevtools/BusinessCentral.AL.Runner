codeunit 78444 "CRD Parts Tests"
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
    procedure CardPart_Next()
    var
        P: TestPage "CRD CardPart Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; calls=; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure CardPart_Next_OK()
    var
        P: TestPage "CRD CardPart Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.OK().Invoke();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; calls=; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure CardHost_PartNext()
    var
        P: TestPage "CRD Card Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; calls=; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure CardHost_PartPastEnd()
    var
        P: TestPage "CRD Card Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; part next=Yes; part next=Yes; calls=; at=; close=qH1 xH1');
    end;

    [Test]
    procedure CardHost_PartPastEnd_First()
    var
        P: TestPage "CRD Card Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('part next', Format(P.Lines.Next()));
        P.Lines.First();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; part next=Yes; part next=Yes; calls=; at=A; close=GA qH1 xH1');
    end;

    [Test]
    procedure ListPlusHost_PartNext()
    var
        P: TestPage "CRD ListPlus Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; calls=; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure SheetHost_PartNext()
    var
        P: TestPage "CRD Sheet Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=gH1 gH2 gH1 GA GB GC GA; part next=Yes; calls=; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure SheetHost_HostNext_PartNext()
    var
        P: TestPage "CRD Sheet Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=gH1 gH2 gH1 GA GB GC GA; next=Yes; part next=Yes; calls=GD GE GD; at=E; close=GE gH2 qH2 xH2');
    end;

    [Test]
    procedure TwoParts_FirstNext()
    var
        P: TestPage "CRD Two Parts";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA HA HB HC HA; part next=Yes; calls=; at=B; at=A; close=GB qH1 xH1');
    end;

    [Test]
    procedure TwoParts_SecondNext()
    var
        P: TestPage "CRD Two Parts";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('more next', Format(P.More.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA HA HB HC HA; more next=Yes; calls=; at=A; at=B; close=HB qH1 xH1');
    end;

    [Test]
    procedure TwoParts_BothNext()
    var
        P: TestPage "CRD Two Parts";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('more next', Format(P.More.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA HA HB HC HA; part next=Yes; more next=Yes; calls=; at=B; at=B; close=HB GB qH1 xH1');
    end;

    [Test]
    procedure TwoParts_BothNext_Swapped()
    var
        P: TestPage "CRD Two Parts";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('more next', Format(P.More.Next()));
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA HA HB HC HA; more next=Yes; part next=Yes; calls=; at=B; at=B; close=HB GB qH1 xH1');
    end;

    local procedure Seed()
    begin
        Observer.Discard();
        Row.DeleteAll();
        Host.DeleteAll();
        AddRow('A', 'H1');
        AddRow('B', 'H1');
        AddRow('C', 'H1');
        AddRow('D', 'H2');
        AddRow('E', 'H2');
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
