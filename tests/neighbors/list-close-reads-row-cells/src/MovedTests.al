codeunit 78445 "CRD Moved Tests"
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
    procedure Moved_OpenOnly()
    var
        P: TestPage "CRD Moved Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GB GC GB GA; calls=; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure Moved_HostAction()
    var
        P: TestPage "CRD Moved Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        P.Nop.Invoke();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GB GC GB GA; calls=GB GB GC GB GA; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure Moved_PartAction()
    var
        P: TestPage "CRD Moved Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        P.Lines.Nop.Invoke();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GB GC GB GA; calls=GB GB GB GB GC GB GA; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure Moved_PartAction_PartNext()
    var
        P: TestPage "CRD Moved Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        P.Lines.Nop.Invoke();
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GB GC GB GA; part next=Yes; calls=GB GB GB GB GC GB GA; at=C; close=GC qH1 xH1');
    end;

    [Test]
    procedure Moved_PartNext_HostAction()
    var
        P: TestPage "CRD Moved Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        P.Nop.Invoke();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GB GC GB GA; part next=Yes; calls=GC GC GB GA; at=C; close=GC qH1 xH1');
    end;

    [Test]
    procedure Moved_PartGoToKeyMissing()
    var
        P: TestPage "CRD Moved Host";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('key', Format(P.Lines.GoToKey('Z')));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GB GC GB GA; key=No; calls=; at=B; close=GB qH1 xH1');
    end;

    [Test]
    procedure MovedTwo_OpenOnly()
    var
        P: TestPage "CRD Moved Two";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GB GC GB GA HB HC HB HA; calls=; at=B; at=B; close=HB GB qH1 xH1');
    end;

    [Test]
    procedure MovedTwo_FirstNext()
    var
        P: TestPage "CRD Moved Two";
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
        Observer.Check('open=GB GC GB GA HB HC HB HA; part next=Yes; calls=; at=C; at=B; close=HB GC qH1 xH1');
    end;

    [Test]
    procedure MovedTwo_BothNext()
    var
        P: TestPage "CRD Moved Two";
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
        Observer.Check('open=GB GC GB GA HB HC HB HA; part next=Yes; more next=Yes; calls=; at=C; at=C; close=HC GC qH1 xH1');
    end;

    [Test]
    procedure Free_NextNext()
    var
        P: TestPage "CRD Free Host";
    begin
        Seed();
        Host.DeleteAll();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('part next', Format(P.Lines.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; part next=Yes; calls=; at=C; close=GC q x');
    end;

    [Test]
    procedure Free_LastPreviousPrevious()
    var
        P: TestPage "CRD Free Host";
    begin
        Seed();
        Host.DeleteAll();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        P.Lines.Last();
        P.Lines.Previous();
        P.Lines.Previous();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; calls=; at=A; close=GA q x');
    end;

    [Test]
    procedure Free_GoToKey()
    var
        P: TestPage "CRD Free Host";
    begin
        Seed();
        Host.DeleteAll();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('key', Format(P.Lines.GoToKey('B')));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; key=Yes; calls=; at=B; close=GB q x');
    end;

    [Test]
    procedure Free_Next_HostAction()
    var
        P: TestPage "CRD Free Host";
    begin
        Seed();
        Host.DeleteAll();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        P.Nop.Invoke();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; calls=GB GB GC GB GA; at=B; close=GB q x');
    end;

    [Test]
    procedure Free_Next_PartAction()
    var
        P: TestPage "CRD Free Host";
    begin
        Seed();
        Host.DeleteAll();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('part next', Format(P.Lines.Next()));
        P.Lines.Nop.Invoke();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GC GA; part next=Yes; calls=GB GB GB GB GC GB GA; at=B; close=GB q x');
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
