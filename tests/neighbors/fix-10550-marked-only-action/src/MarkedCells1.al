codeunit 75965 "MOA T 75965"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vl_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:Looku' +
            'pCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75966 "MOA T 75966"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vl_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 ' +
            'count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75967 "MOA T 75967"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vl_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 qc:LookupOK c' +
            'lose ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75968 "MOA T 75968"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vl_m1_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes row1 enumdone r3=1/Yes qc:LookupOK close ok hend ans=LookupO' +
            'K cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75969 "MOA T 75969"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vl_m0_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ enumdone r3=/ ok!TestActionNotFound:The built-in action = OK is not found on the page.' +
            ' hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75974 "MOA T 75974"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vl_m1_cancel()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes agr1 qc:LookupCancel close cancel hend ans=LookupCancel cur=' +
            '1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('cancel') else Log.Add('cancel!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 75975 "MOA T 75975"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vm_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 agr1 shown h2 r1=/ qc:OK close ok hend ans=OK cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75976 "MOA T 75976"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vm_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:OK close ok hend ans=OK cur=1 curmark=1 mo=1 count=1 rows' +
            '=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75977 "MOA T 75977"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vm_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 qc:OK close o' +
            'k hend ans=OK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75978 "MOA T 75978"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vm_m1_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes row1 enumdone r3=1/Yes qc:OK close ok hend ans=OK cur=1 curm' +
            'ark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75979 "MOA T 75979"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vm_m0_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 agr1 shown h2 r1=/ enumdone r3=/ qc:OK close ok hend ans=OK cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75988 "MOA T 75988"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vm_m1_cancel()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes cancel!TestActionNotFound:The built-in action = Cancel is no' +
            't found on the page. hend qc:OK close ans=OK cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('cancel') else Log.Add('cancel!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 75989 "MOA T 75989"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_oe_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenEdit();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 agr1 shown h2 r1=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75994 "MOA T 75994"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_oe_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75995 "MOA T 75995"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_oe_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 qc:OK close o' +
            'k hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75996 "MOA T 75996"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_oe_m1_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes row1 enumdone r3=1/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75997 "MOA T 75997"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_oe_m0_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenEdit();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 agr1 shown h2 r1=/ enumdone r3=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 75998 "MOA T 75998"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_oe_m1_cancel()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('cancel') else Log.Add('cancel!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes cancel!TestActionNotFound:The built-in action = Cancel is no' +
            't found on the page. hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 75999 "MOA T 75999"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_ov_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenView();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76006 "MOA T 76006"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_ov_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenView();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76007 "MOA T 76007"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_ov_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenView();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 qc:OK close o' +
            'k hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76008 "MOA T 76008"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_ov_m1_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenView();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes row1 enumdone r3=1/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76009 "MOA T 76009"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_ov_m0_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenView();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ enumdone r3=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76125 "MOA T 76125"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_route_ov_m1_cancel()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        P.OpenView();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('cancel') else Log.Add('cancel!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes cancel!TestActionNotFound:The built-in action = Cancel is no' +
            't found on the page. hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 76126 "MOA T 76126"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vr_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.Run();
        Log.Add('ran');
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 agr1 shown h2 r1=/ qc:OK close ok hend ran cur=0 curmark=0 mo=0 count=0 rows=');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76127 "MOA T 76127"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vr_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.Run();
        Log.Add('ran');
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:OK close ok hend ran cur=0 curmark=0 mo=0 count=0 rows=');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76128 "MOA T 76128"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vr_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.Run();
        Log.Add('ran');
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 qc:OK close o' +
            'k hend ran cur=0 curmark=0 mo=0 count=0 rows=');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76129 "MOA T 76129"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vr_m1_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.Run();
        Log.Add('ran');
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes row1 enumdone r3=1/Yes qc:OK close ok hend ran cur=0 curmark' +
            '=0 mo=0 count=0 rows=');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76135 "MOA T 76135"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vr_m0_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.Run();
        Log.Add('ran');
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 agr1 shown h2 r1=/ enumdone r3=/ qc:OK close ok hend ran cur=0 curmark=0 mo=0 count=0 rows=');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76139 "MOA T 76139"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_route_vr_m1_cancel()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(4, '', 'read');
        Sel.Run();
        Log.Add('ran');
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes cancel!TestActionNotFound:The built-in action = Cancel is no' +
            't found on the page. hend qc:OK close ran cur=0 curmark=0 mo=0 count=0 rows=');
        Observer.Verify();
    end;

    [PageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('cancel') else Log.Add('cancel!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P0")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.Cancel().Invoke();
    end;
}

codeunit 76144 "MOA T 76144"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_S_vl_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P1";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:Looku' +
            'pCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P1")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76148 "MOA T 76148"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_S_vl_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P1";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 ' +
            'count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P1")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P1")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76149 "MOA T 76149"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_S_vl_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P1";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 qc:LookupOK c' +
            'lose ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P1")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P1")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P1")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76150 "MOA T 76150"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_S_oe_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P1";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76151 "MOA T 76151"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_S_oe_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P1";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P1")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76152 "MOA T 76152"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_S_oe_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P1";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 qc:OK close o' +
            'k hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P1")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P1")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76153 "MOA T 76153"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_S_vl_m3_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P1";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes row1 row2 row3 enu' +
            'mdone r3=3/Yes agr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P1")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P1")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P1")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P1")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76154 "MOA T 76154"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_S_vl_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P1";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h goto3 r0=3/Yes agr3 agr3 act1 agr3 agr3 agr2 shown h2 r1=3/Yes agr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curma' +
            'rk=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P1")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto3') else Log.Add('goto3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P1")
    begin
        P.GoToKey(3);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76155 "MOA T 76155"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_S_vl_unmarked()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P1";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 agr2 agr2 agr3 agr2 shown h2 r1=2/Yes qc:LookupOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 co' +
            'unt=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P1")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P1")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P1")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P1")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76156 "MOA T 76156"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_CD_vl_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P2";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=C1001/No agr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:L' +
            'ookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P2")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76157 "MOA T 76157"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_CD_vl_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P2";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=C1001/Yes agr1 act1 agr1 agr1 shown h2 r1=C1001/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark' +
            '=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P2")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1001');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76158 "MOA T 76158"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_CD_vl_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P2";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=C1003/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=C1003/Yes agr3 qc:Lo' +
            'okupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P2")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1001');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1002');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1003');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76159 "MOA T 76159"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_CD_oe_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P2";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=C1001/No agr1 act1 shown h2 r1=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76161 "MOA T 76161"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_CD_oe_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P2";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=C1001/Yes agr1 act1 agr1 agr1 shown h2 r1=C1001/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1001');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76162 "MOA T 76162"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_CD_oe_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P2";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=C1003/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=C1003/Yes agr3 qc:OK' +
            ' close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1001');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1002');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1003');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76163 "MOA T 76163"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_CD_vl_m3_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P2";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=C1003/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=C1003/Yes rowC1001 r' +
            'owC1002 rowC1003 enumdone r3=C1003/Yes agr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P2")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1001');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1002');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1003');
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P2")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76164 "MOA T 76164"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_CD_vl_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P2";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h goto3 r0=C1003/Yes agr3 agr3 act1 agr3 agr3 agr2 shown h2 r1=C1003/Yes agr3 qc:LookupOK close ok hend ans=LookupOK cur' +
            '=3 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P2")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto3') else Log.Add('goto3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P2")
    begin
        P.GoToKey('C1003');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76165 "MOA T 76165"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_CD_vl_unmarked()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P2";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            CodeRow.Code := 'C' + Format(1000 + I);
            CodeRow.No := I;
            CodeRow.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=C1001/No agr1 act1 agr2 agr2 agr3 agr2 shown h2 r1=C1002/Yes qc:LookupOK close ok hend ans=LookupOK cur=2 curmark=1' +
            ' mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P2")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P2")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P2")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P2")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76166 "MOA T 76166"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_K2_vl_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P3";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h r0=4/No agr4 act1 agr3 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hen' +
            'd qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P3")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76167 "MOA T 76167"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_K2_vl_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P3";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 r0=1/Yes agr1 act1 agr1 agr1 agr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 ' +
            'curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P3")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P3")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76168 "MOA T 76168"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_K2_vl_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P3";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr3 agr2 agr1 agr3 shown h2 r1=3/Ye' +
            's qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=3;2;1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P3")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P3")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P3")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76169 "MOA T 76169"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_K2_oe_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P3";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h r0=4/No agr4 act1 agr3 shown h2 r1=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76213 "MOA T 76213"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_K2_oe_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P3";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 r0=1/Yes agr1 act1 agr1 agr1 agr1 shown h2 r1=1/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P3")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76214 "MOA T 76214"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_K2_oe_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P3";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr3 agr2 agr1 agr3 shown h2 r1=3/Ye' +
            's qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P3")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P3")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76215 "MOA T 76215"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_K2_vl_m3_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P3";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr3 agr2 agr1 agr3 shown h2 r1=3/Ye' +
            's row3 row2 row1 enumdone r3=1/Yes agr1 qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=3 rows=3;2;1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P3")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P3")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P3")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P3")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76216 "MOA T 76216"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_K2_vl_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P3";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h goto3 r0=3/Yes agr3 agr3 act1 agr3 agr3 agr3 agr2 agr3 shown h2 r1=3/Yes qc:LookupOK close ok hend ans=LookupOK c' +
            'ur=3 curmark=1 mo=1 count=2 rows=3;2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P3")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto3') else Log.Add('goto3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P3")
    begin
        P.GoToKey(3);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76217 "MOA T 76217"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_K2_vl_unmarked()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P3";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr4 agr3 agr2 agr1 agr4 h r0=4/No agr4 act1 agr3 agr3 agr3 agr2 agr3 shown h2 r1=3/Yes qc:LookupOK close ok hend ans=LookupOK cur=3 curmark' +
            '=1 mo=1 count=2 rows=3;2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P3")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P3")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P3")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P3")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76218 "MOA T 76218"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_DESC_vl_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P4";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h r0=4/No agr4 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:Looku' +
            'pCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P4")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76219 "MOA T 76219"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_DESC_vl_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P4";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 ' +
            'mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P4")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P4")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76221 "MOA T 76221"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_DESC_vl_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P4";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 agr3 shown h2 r1=3/Yes qc:Looku' +
            'pOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=3;2;1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P4")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P4")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P4")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76222 "MOA T 76222"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_DESC_oe_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P4";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h r0=4/No agr4 act1 shown h2 r1=/ qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76223 "MOA T 76223"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_DESC_oe_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P4";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:OK close ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P4")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76224 "MOA T 76224"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    procedure B_src_DESC_oe_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        P: TestPage "MOA P4";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 agr3 shown h2 r1=3/Yes qc:OK cl' +
            'ose ok hend end');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P4")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P4")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76225 "MOA T 76225"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_DESC_vl_m3_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P4";
    begin
        Log.Reset(4, '', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h agr1 val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 agr3 shown h2 r1=3/Yes row3 row' +
            '2 row1 enumdone r3=1/Yes agr1 qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=3 rows=3;2;1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P4")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try1(P) then Log.Add('set2') else Log.Add('set2!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if Try2(P) then Log.Add('set3') else Log.Add('set3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try4(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try5(P) then Log.Add('enumdone') else Log.Add('enumdone!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P4")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P4")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P4")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76226 "MOA T 76226"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_DESC_vl_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P4";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h goto3 r0=3/Yes agr3 agr3 act1 agr3 agr3 agr2 agr3 shown h2 r1=3/Yes qc:LookupOK close ok hend ans=LookupOK cur=3 curma' +
            'rk=1 mo=1 count=2 rows=3;2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P4")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto3') else Log.Add('goto3!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P4")
    begin
        P.GoToKey(3);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76227 "MOA T 76227"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_src_DESC_vl_unmarked()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P4";
    begin
        Log.Reset(4, '2,3', 'read');
        Row.DeleteAll();
        CodeRow.DeleteAll();
        for I := 1 to 4 do begin
            Row.No := I;
            Row.Alt := 1000 - I;
            Row.Insert();
        end;
        Commit();
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Row.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr4 agr3 agr2 agr1 agr4 h r0=4/No agr4 act1 agr3 agr3 agr2 agr3 shown h2 r1=3/Yes qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 co' +
            'unt=2 rows=3;2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P4")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P4")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P4")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P4")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76228 "MOA T 76228"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_prop_i0_d0_e0_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P5";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:Looku' +
            'pCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P5")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P5")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P5")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P5")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76229 "MOA T 76229"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_prop_i0_d0_e0_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P5";
    begin
        Log.Reset(4, '1', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 row' +
            's=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P5")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P5")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P5")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P5")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76230 "MOA T 76230"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_prop_i0_d1_e1_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P6";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:Looku' +
            'pCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P6")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P6")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P6")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P6")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76231 "MOA T 76231"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "MOA Log";
        Answer: Action;
        Seen: Text;
        I: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure B_prop_i0_d1_e1_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P6";
    begin
        Log.Reset(4, '1', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 row' +
            's=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P6")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P6")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P6")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P6")
    begin
        P.OK().Invoke();
    end;
}

