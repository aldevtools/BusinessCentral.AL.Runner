codeunit 76418 "MOA T 76418"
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
    procedure B_cb_page_agcr_read()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(5, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h agcr2 goto2 r0=2/No act1 agcr2 shown h2 r1=2/No row2 agcr3 row3 enumdone r3=3/No qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 m' +
            'o=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
    local procedure Try0(var P: TestPage "MOA P17")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P17")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76419 "MOA T 76419"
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
    procedure B_cb_page_agcr_mark()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(5, '2,3', 'mark');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h agcr2 goto2 r0=2/No act1 agcr2 unmark2 shown h2 r1=2/No row2 agcr3 row3 enumdone r3=3/No qc:LookupOK close ok hend ans=LookupOK cur=3 cur' +
            'mark=1 mo=1 count=1 rows=3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
    local procedure Try0(var P: TestPage "MOA P17")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P17")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76429 "MOA T 76429"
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
    procedure B_cb_page_agcr_filter()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(5, '2,3', 'filter');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h agcr2 goto2 r0=2/No act1 agcr2 filter shown h2 r1=2/No row2 agcr2 row2 enumdone r3=2/No qc:LookupOK close ok hend ans=LookupOK cur=2 curm' +
            'ark=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
    local procedure Try0(var P: TestPage "MOA P17")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P17")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76434 "MOA T 76434"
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
    procedure B_cb_page_agcr_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h r0=1/No act1 agcr0 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:LookupCancel close ans=' +
            'LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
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
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76435 "MOA T 76435"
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
    procedure B_cb_page_agcr_m1set()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h val11 set1 r0=1/Yes act1 agcr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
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
    local procedure Try0(var P: TestPage "MOA P17")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76436 "MOA T 76436"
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
    procedure B_trig_none_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P12";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open h r0=1/No act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:LookupCancel close ans=LookupCancel' +
            ' cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P12")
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
    local procedure TryRead(var P: TestPage "MOA P12")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P12")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P12")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76439 "MOA T 76439"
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
    procedure B_trig_agcr_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h r0=1/No act1 agcr0 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:LookupCancel close ans=' +
            'LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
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
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76515 "MOA T 76515"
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
    procedure B_trig_agcr_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h val11 set1 r0=1/Yes act1 agcr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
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
    local procedure Try0(var P: TestPage "MOA P17")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76516 "MOA T 76516"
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
    procedure B_trig_agcr_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P17";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agcr1 h val11 set1 agcr2 val21 set2 agcr1 agcr2 agcr3 val31 set3 r0=3/Yes act1 agcr3 shown h2 r1=3/Yes qc:LookupOK close ok hend ans=LookupOK cur' +
            '=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P17")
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
    local procedure Try0(var P: TestPage "MOA P17")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P17")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P17")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P17")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P17")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P17")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76517 "MOA T 76517"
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
    procedure B_trig_both_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P18";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 agr1 agcr1 h r0=1/No agr1 act1 agcr0 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the pa' +
            'ge. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P18")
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
    local procedure TryRead(var P: TestPage "MOA P18")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P18")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P18")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76518 "MOA T 76518"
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
    procedure B_trig_both_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P18";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 agr1 agcr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 agr1 agcr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK' +
            ' cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P18")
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
    local procedure Try0(var P: TestPage "MOA P18")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P18")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P18")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P18")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76519 "MOA T 76519"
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
    procedure B_trig_both_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P18";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 agr1 agcr1 h val11 set1 agr2 agr2 agcr2 val21 set2 agr1 agr1 agcr1 agr2 agr2 agcr2 agr3 agr3 agcr3 val31 set3 r0=3/Yes a' +
            'gr3 act1 agr3 agr3 agr2 agr1 agr3 agr3 agcr3 shown h2 r1=3/Yes qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P18")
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
    local procedure Try0(var P: TestPage "MOA P18")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P18")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P18")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P18")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P18")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P18")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76521 "MOA T 76521"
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
    procedure B_part_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P19";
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
    procedure HH(var P: TestPage "MOA P19")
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
    local procedure TryRead(var P: TestPage "MOA P19")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P19")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P19")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76522 "MOA T 76522"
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
    procedure B_part_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P19";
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
    procedure HH(var P: TestPage "MOA P19")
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
    local procedure Try0(var P: TestPage "MOA P19")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P19")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P19")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P19")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76523 "MOA T 76523"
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
    procedure B_part_m3()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P19";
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
    procedure HH(var P: TestPage "MOA P19")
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
    local procedure Try0(var P: TestPage "MOA P19")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P19")
    begin
        P.GoToKey(2);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P19")
    begin
        P.GoToKey(3);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P19")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P19")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P19")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76524 "MOA T 76524"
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
    procedure B_part_m1_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P19";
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
    procedure HH(var P: TestPage "MOA P19")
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
    local procedure Try0(var P: TestPage "MOA P19")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P19")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P19")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P19")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P19")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76529 "MOA T 76529"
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
    procedure B_op_first_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ 0 first r3=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. ' +
            'hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('first') else Log.Add('first!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.First(), 0, 2));
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76544 "MOA T 76544"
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
    procedure B_op_first_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes 1 first r3=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=' +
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
        if Try3(P) then Log.Add('first') else Log.Add('first!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.First(), 0, 2));
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76545 "MOA T 76545"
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
    procedure B_op_first_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes 1 first r3=1/Yes q' +
            'c:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('first') else Log.Add('first!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.First(), 0, 2));
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76547 "MOA T 76547"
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
    procedure B_op_next_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ 0 next r3=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. h' +
            'end qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('next') else Log.Add('next!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.Next(), 0, 2));
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76548 "MOA T 76548"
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
    procedure B_op_next_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes 0 next r3=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1' +
            ' curmark=1 mo=1 count=1 rows=1;');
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
        if Try3(P) then Log.Add('next') else Log.Add('next!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.Next(), 0, 2));
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76549 "MOA T 76549"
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
    procedure B_op_next_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes 0 next r3=3/Yes ag' +
            'r3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('next') else Log.Add('next!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.Next(), 0, 2));
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76551 "MOA T 76551"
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
    procedure B_op_last_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ 0 last r3=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. h' +
            'end qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('last') else Log.Add('last!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.Last(), 0, 2));
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76552 "MOA T 76552"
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
    procedure B_op_last_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes 1 last r3=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1' +
            ' curmark=1 mo=1 count=1 rows=1;');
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
        if Try3(P) then Log.Add('last') else Log.Add('last!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.Last(), 0, 2));
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76553 "MOA T 76553"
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
    procedure B_op_last_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes 1 last r3=3/Yes ag' +
            'r3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('last') else Log.Add('last!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.Last(), 0, 2));
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76554 "MOA T 76554"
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
    procedure B_op_gomarked_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ 0 gomarked r3=/ ok!TestActionNotFound:The built-in action = OK is not found on the pag' +
            'e. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('gomarked') else Log.Add('gomarked!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.GoToKey(2), 0, 2));
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76555 "MOA T 76555"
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
    procedure B_op_gomarked_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes 1 gomarked r3=1/Yes qc:LookupOK close ok hend ans=LookupOK c' +
            'ur=1 curmark=1 mo=1 count=1 rows=1;');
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
        if Try3(P) then Log.Add('gomarked') else Log.Add('gomarked!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.GoToKey(1), 0, 2));
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76556 "MOA T 76556"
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
    procedure B_op_gomarked_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes 1 gomarked r3=3/Ye' +
            's agr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('gomarked') else Log.Add('gomarked!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.GoToKey(3), 0, 2));
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76557 "MOA T 76557"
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
    procedure B_op_gounmarked_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ 0 gounmarked r3=/ ok!TestActionNotFound:The built-in action = OK is not found on the p' +
            'age. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('gounmarked') else Log.Add('gounmarked!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.GoToKey(4), 0, 2));
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76558 "MOA T 76558"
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
    procedure B_op_gounmarked_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes 0 gounmarked r3=1/Yes qc:LookupOK close ok hend ans=LookupOK' +
            ' cur=1 curmark=1 mo=1 count=1 rows=1;');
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
        if Try3(P) then Log.Add('gounmarked') else Log.Add('gounmarked!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.GoToKey(4), 0, 2));
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76560 "MOA T 76560"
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
    procedure B_op_gounmarked_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes 0 gounmarked r3=3/' +
            'Yes agr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('gounmarked') else Log.Add('gounmarked!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        Log.Add(Format(P.GoToKey(4), 0, 2));
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76562 "MOA T 76562"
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
    procedure B_op_new_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ new!DB:ClientInsertDenied:New method failed because Insert is not allowed. Page = PRB ' +
            'P0, Id = 50501. r3=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:LookupCancel close ans=LookupCancel cur=0 curmar' +
            'k=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('new') else Log.Add('new!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.New();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76563 "MOA T 76563"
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
    procedure B_op_new_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes new!DB:ClientInsertDenied:New method failed because Insert i' +
            's not allowed. Page = PRB P0, Id = 50501. r3=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 rows=1;');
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
        if Try3(P) then Log.Add('new') else Log.Add('new!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.New();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76564 "MOA T 76564"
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
    procedure B_op_new_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes new!DB:ClientInser' +
            'tDenied:New method failed because Insert is not allowed. Page = PRB P0, Id = 50501. r3=3/Yes agr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark' +
            '=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('new') else Log.Add('new!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.New();
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76565 "MOA T 76565"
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
    procedure B_op_newset_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ newset!DB:ClientInsertDenied:New method failed because Insert is not allowed. Page = P' +
            'RB P0, Id = 50501. r2=/ val01 write!TestRowNotFound:The row does not exist on the TestPage. r3=/ ok!TestActionNotFound:The built-in action = OK is not' +
            ' found on the page. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=1 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('newset') else Log.Add('newset!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r2=' + Seen) else Log.Add('r2!' + GetLastErrorCode());
        if Try3(P) then Log.Add('write') else Log.Add('write!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.New();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76566 "MOA T 76566"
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
    procedure B_op_newset_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes newset!DB:ClientInsertDenied:New method failed because Inser' +
            't is not allowed. Page = PRB P0, Id = 50501. r2=1/Yes val11 write r3=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 rows=1;');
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
        if Try3(P) then Log.Add('newset') else Log.Add('newset!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r2=' + Seen) else Log.Add('r2!' + GetLastErrorCode());
        if Try4(P) then Log.Add('write') else Log.Add('write!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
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
        P.New();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76567 "MOA T 76567"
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
    procedure B_op_newset_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes newset!DB:ClientIn' +
            'sertDenied:New method failed because Insert is not allowed. Page = PRB P0, Id = 50501. r2=3/Yes agr3 val31 write r3=3/Yes qc:LookupOK close ok hend an' +
            's=LookupOK cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('newset') else Log.Add('newset!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r2=' + Seen) else Log.Add('r2!' + GetLastErrorCode());
        if Try6(P) then Log.Add('write') else Log.Add('write!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try7(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.New();
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try7(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76568 "MOA T 76568"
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
    procedure B_op_setmark_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ val00 setmark!TestRowNotFound:The row does not exist on the TestPage. r3=/ ok!TestActi' +
            'onNotFound:The built-in action = OK is not found on the page. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('setmark') else Log.Add('setmark!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Mark.SetValue(false);
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76569 "MOA T 76569"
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
    procedure B_op_setmark_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes val10 setmark r3=1/No qc:LookupOK close ok hend ans=LookupOK' +
            ' cur=1 curmark=0 mo=1 count=0 rows=');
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
        if Try3(P) then Log.Add('setmark') else Log.Add('setmark!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Mark.SetValue(false);
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76570 "MOA T 76570"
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
    procedure B_op_setmark_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 val30 setmark' +
            ' r3=3/No qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=0 mo=1 count=2 rows=1;2;');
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
        if Try5(P) then Log.Add('setmark') else Log.Add('setmark!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Mark.SetValue(false);
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76571 "MOA T 76571"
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
    procedure B_op_toggle_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ act0 agr1 agr2 agr3 agr4 agr1 toggle r3=1/No qc:LookupOK close ok hend ans=LookupOK cu' +
            'r=1 curmark=0 mo=0 count=4 rows=1;2;3;4;');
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
        if Try2(P) then Log.Add('toggle') else Log.Add('toggle!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76572 "MOA T 76572"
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
    procedure B_op_toggle_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes agr1 act0 agr1 agr1 agr2 agr3 agr4 agr1 toggle r3=1/Yes qc:L' +
            'ookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=0 count=4 rows=1;2;3;4;');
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
        if Try3(P) then Log.Add('toggle') else Log.Add('toggle!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76573 "MOA T 76573"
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
    procedure B_op_toggle_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 agr3 act0 agr' +
            '3 agr3 agr4 agr3 agr2 agr1 toggle r3=3/Yes agr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=0 count=4 rows=1;2;3;4;');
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
        if Try5(P) then Log.Add('toggle') else Log.Add('toggle!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try6(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try6(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76574 "MOA T 76574"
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
    procedure B_op_cancel_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ qc:LookupCancel close cancel hend ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('cancel') else Log.Add('cancel!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Cancel().Invoke();
    end;
}

codeunit 76575 "MOA T 76575"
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
    procedure B_op_cancel_m1()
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

codeunit 76576 "MOA T 76576"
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
    procedure B_op_cancel_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes agr3 act1 agr3 agr3 agr2 agr1 shown h2 r1=3/Yes agr3 agr3 qc:Looku' +
            'pCancel close cancel hend ans=LookupCancel cur=3 curmark=1 mo=1 count=3 rows=1;2;3;');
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
        if Try5(P) then Log.Add('cancel') else Log.Add('cancel!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.Cancel().Invoke();
    end;
}

codeunit 76577 "MOA T 76577"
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
    procedure B_op_new_ins_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P8";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ new r3=0/ qc:LookupOK close ok hend ans=LookupOK cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P8")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('new') else Log.Add('new!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try3(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P8")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P8")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P8")
    begin
        P.New();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P8")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76578 "MOA T 76578"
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
    procedure B_op_new_ins_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P8";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes new r3=0/Yes qc:LookupOK close ok hend ans=LookupOK cur=0 cu' +
            'rmark=0 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P8")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('new') else Log.Add('new!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P8")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P8")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P8")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P8")
    begin
        P.New();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P8")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76579 "MOA T 76579"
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
    procedure B_op_newset_ins_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P8";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ newset r2=0/ val01 write r3=0/Yes qc:LookupOK close ok hend ans=LookupOK cur=0 curmark' +
            '=1 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P8")
    begin
        Log.Add('h');
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try1(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('newset') else Log.Add('newset!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r2=' + Seen) else Log.Add('r2!' + GetLastErrorCode());
        if Try3(P) then Log.Add('write') else Log.Add('write!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try4(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P8")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P8")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P8")
    begin
        P.New();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P8")
    begin
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P8")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76588 "MOA T 76588"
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
    procedure B_op_newset_ins_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P8";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes agr1 act1 agr1 agr1 shown h2 r1=1/Yes newset r2=0/Yes val01 write r3=0/Yes qc:LookupOK close ok he' +
            'nd ans=LookupOK cur=0 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P8")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        if Try2(P) then Log.Add('shown') else Log.Add('shown!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try3(P) then Log.Add('newset') else Log.Add('newset!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r2=' + Seen) else Log.Add('r2!' + GetLastErrorCode());
        if Try4(P) then Log.Add('write') else Log.Add('write!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r3=' + Seen) else Log.Add('r3!' + GetLastErrorCode());
        if Try5(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
    end;

    [TryFunction]
    local procedure Try0(var P: TestPage "MOA P8")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P8")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P8")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P8")
    begin
        P.New();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P8")
    begin
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure Try5(var P: TestPage "MOA P8")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76589 "MOA T 76589"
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
    procedure B_act_updf_m0()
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
        P.ShowUpdF.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76610 "MOA T 76610"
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
    procedure B_act_updf_m1()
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
        P.ShowUpdF.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76611 "MOA T 76611"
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
    procedure B_act_updt_m0()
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
        P.ShowUpdT.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76612 "MOA T 76612"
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
    procedure B_act_updt_m1()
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
        P.ShowUpdT.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P0")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76613 "MOA T 76613"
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
    procedure B_ctl_agr_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes h2 r1=1/Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=0 count=4 rows=1;2;3;4;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.OK().Invoke();
    end;
}

codeunit 76614 "MOA T 76614"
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
    procedure B_ctl_agr_m3()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 agr2 val21 set2 agr3 val31 set3 r0=3/Yes h2 r1=3/Yes qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1' +
            ' mo=0 count=4 rows=1;2;3;4;');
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
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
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
        P.OK().Invoke();
    end;
}

codeunit 76636 "MOA T 76636"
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
    procedure B_ctl_oe_m1()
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
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
        Log.Add('hend');
        Log.Add('end');
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes h2 r1=1/Yes qc:OK close ok hend end');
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
        P.OK().Invoke();
    end;
}

codeunit 76637 "MOA T 76637"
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
    procedure B_ctl_vm_m1()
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
            'open agr1 agr2 agr3 agr4 agr1 h val11 set1 r0=1/Yes h2 r1=1/Yes qc:OK close ok hend ans=OK cur=1 curmark=1 mo=0 count=4 rows=1;2;3;4;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('set1') else Log.Add('set1!' + GetLastErrorCode() + ':' + GetLastErrorText());
        if TryRead(P) then Log.Add('r0=' + Seen) else Log.Add('r0!' + GetLastErrorCode());
        Log.Add('h2');
        if TryRead(P) then Log.Add('r1=' + Seen) else Log.Add('r1!' + GetLastErrorCode());
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.OK().Invoke();
    end;
}

