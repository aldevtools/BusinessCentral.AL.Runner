codeunit 76232 "MOA T 76232"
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
    procedure B_prop_i0_d1_e0_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P7";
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
    procedure HH(var P: TestPage "MOA P7")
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
    local procedure TryRead(var P: TestPage "MOA P7")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P7")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P7")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76233 "MOA T 76233"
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
    procedure B_prop_i0_d1_e0_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P7";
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
    procedure HH(var P: TestPage "MOA P7")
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
    local procedure TryRead(var P: TestPage "MOA P7")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P7")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P7")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76234 "MOA T 76234"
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
    procedure B_prop_i1_d0_e1_m0()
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
            'open agr1 agr2 agr3 agr4 agr1 h r0=1/No agr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:Looku' +
            'pCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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
        if Try2(P) then Log.Add('ok') else Log.Add('ok!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.OK().Invoke();
    end;
}

codeunit 76235 "MOA T 76235"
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
    procedure B_prop_i1_d0_e1_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P8";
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
    procedure HH(var P: TestPage "MOA P8")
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
        P.OK().Invoke();
    end;
}

codeunit 76236 "MOA T 76236"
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
    procedure B_prop_i1_d0_e0_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P9";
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
    procedure HH(var P: TestPage "MOA P9")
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
    local procedure TryRead(var P: TestPage "MOA P9")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P9")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P9")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76237 "MOA T 76237"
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
    procedure B_prop_i1_d0_e0_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P9";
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
    procedure HH(var P: TestPage "MOA P9")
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
    local procedure TryRead(var P: TestPage "MOA P9")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P9")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P9")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76238 "MOA T 76238"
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
    procedure B_prop_i1_d1_e1_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P10";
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
    procedure HH(var P: TestPage "MOA P10")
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
    local procedure TryRead(var P: TestPage "MOA P10")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P10")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P10")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76270 "MOA T 76270"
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
    procedure B_prop_i1_d1_e1_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P10";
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
    procedure HH(var P: TestPage "MOA P10")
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
    local procedure TryRead(var P: TestPage "MOA P10")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P10")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P10")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76272 "MOA T 76272"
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
    procedure B_prop_i1_d1_e0_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P11";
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
    procedure HH(var P: TestPage "MOA P11")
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
    local procedure TryRead(var P: TestPage "MOA P11")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P11")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P11")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76288 "MOA T 76288"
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
    procedure B_prop_i1_d1_e0_m1()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P11";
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
    procedure HH(var P: TestPage "MOA P11")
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
    local procedure TryRead(var P: TestPage "MOA P11")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P11")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P11")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76289 "MOA T 76289"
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
    procedure B_cnt1_first()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(6, '2', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr1 h goto2 r0=2/Yes agr2 agr2 act1 agr2 agr2 shown h2 r1=2/Yes qc:LookupOK close ok hend ans=LookupOK cur=2 curma' +
            'rk=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(2);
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

codeunit 76295 "MOA T 76295"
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
    procedure B_cnt1_first_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(6, '2', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr1 h goto2 r0=2/Yes agr2 agr2 act1 agr2 agr2 shown h2 r1=2/Yes row2 enumdone r3=2/Yes qc:LookupOK close ok hend a' +
            'ns=LookupOK cur=2 curmark=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76308 "MOA T 76308"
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
    procedure B_cnt1_unm()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(6, '2', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr1 h r0=1/No agr1 act1 agr2 agr2 shown h2 r1=2/Yes qc:LookupOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 co' +
            'unt=1 rows=2;');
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

codeunit 76309 "MOA T 76309"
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
    procedure B_cnt1_unm_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(6, '2', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr1 h r0=1/No agr1 act1 agr2 agr2 shown h2 r1=2/Yes row2 enumdone r3=2/Yes qc:LookupOK close ok hend ans=LookupOK ' +
            'cur=2 curmark=1 mo=1 count=1 rows=2;');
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

codeunit 76311 "MOA T 76311"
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
    procedure B_cnt2_first()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(7, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 h goto2 r0=2/Yes agr2 agr2 act1 agr2 agr2 agr3 agr2 shown h2 r1=2/Yes qc:LookupOK close ok hend ans=Looku' +
            'pOK cur=2 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(2);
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

codeunit 76312 "MOA T 76312"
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
    procedure B_cnt2_first_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(7, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 h goto2 r0=2/Yes agr2 agr2 act1 agr2 agr2 agr3 agr2 shown h2 r1=2/Yes row2 row3 enumdone r3=3/Yes agr3 qc' +
            ':LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76313 "MOA T 76313"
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
    procedure B_cnt2_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(7, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 h goto3 r0=3/Yes agr3 agr3 act1 agr3 agr3 agr2 shown h2 r1=3/Yes agr3 qc:LookupOK close ok hend ans=Looku' +
            'pOK cur=3 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(3);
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

codeunit 76314 "MOA T 76314"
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
    procedure B_cnt2_later_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(7, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 h goto3 r0=3/Yes agr3 agr3 act1 agr3 agr3 agr2 shown h2 r1=3/Yes row2 row3 enumdone r3=3/Yes agr3 qc:Look' +
            'upOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto3') else Log.Add('goto3!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(3);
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

codeunit 76315 "MOA T 76315"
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
    procedure B_cnt2_unm()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(7, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 h r0=1/No agr1 act1 agr2 agr2 agr3 agr2 shown h2 r1=2/Yes qc:LookupOK close ok hend ans=LookupOK cur=2 cu' +
            'rmark=1 mo=1 count=2 rows=2;3;');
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

codeunit 76316 "MOA T 76316"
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
    procedure B_cnt2_unm_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(7, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr1 h r0=1/No agr1 act1 agr2 agr2 agr3 agr2 shown h2 r1=2/Yes row2 row3 enumdone r3=3/Yes agr3 qc:LookupOK cl' +
            'ose ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=2 rows=2;3;');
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

codeunit 76318 "MOA T 76318"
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
    procedure B_cnt19_first()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(24, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr2 shown h2 r1=2/Yes qc:LookupOK c' +
            'lose ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=19 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(2);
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

codeunit 76319 "MOA T 76319"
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
    procedure B_cnt19_first_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(24, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr2 shown h2 r1=2/Yes row2 row3 row' +
            '4 row5 row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 enumdone r3=20/Yes agr20 qc:LookupOK close ok hend ans=Lo' +
            'okupOK cur=20 curmark=1 mo=1 count=19 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76320 "MOA T 76320"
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
    procedure B_cnt19_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(24, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 goto20 r0=20/Yes agr20 agr20 act1 agr20 agr20 agr19 agr18 agr17 agr16 agr15 agr14 agr13 agr12 agr11 agr10 agr9 agr8 agr7 agr6 agr5 agr4 agr3 ' +
            'agr2 shown h2 r1=20/Yes agr20 qc:LookupOK close ok hend ans=LookupOK cur=20 curmark=1 mo=1 count=19 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19' +
            ';20;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto20') else Log.Add('goto20!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(20);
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

codeunit 76321 "MOA T 76321"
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
    procedure B_cnt19_later_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(24, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 goto20 r0=20/Yes agr20 agr20 act1 agr20 agr20 agr19 agr18 agr17 agr16 agr15 agr14 agr13 agr12 agr11 agr10 agr9 agr8 agr7 agr6 agr5 agr4 agr3 ' +
            'agr2 shown h2 r1=20/Yes row2 row3 row4 row5 row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 enumdone r3=20/Yes a' +
            'gr20 qc:LookupOK close ok hend ans=LookupOK cur=20 curmark=1 mo=1 count=19 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto20') else Log.Add('goto20!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(20);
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

codeunit 76322 "MOA T 76322"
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
    procedure B_cnt19_unm()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(24, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr2 shown h2 r1=2/Yes qc:LookupOK close ok hend' +
            ' ans=LookupOK cur=2 curmark=1 mo=1 count=19 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;');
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

codeunit 76323 "MOA T 76323"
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
    procedure B_cnt19_unm_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(24, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr2 shown h2 r1=2/Yes row2 row3 row4 row5 row6 ' +
            'row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 enumdone r3=20/Yes agr20 qc:LookupOK close ok hend ans=LookupOK cur=2' +
            '0 curmark=1 mo=1 count=19 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;');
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

codeunit 76325 "MOA T 76325"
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
    procedure B_cnt20_first()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(25, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes qc:Look' +
            'upOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=20 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(2);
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

codeunit 76326 "MOA T 76326"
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
    procedure B_cnt20_first_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(25, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes row2 ro' +
            'w3 row4 row5 row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 row21 enumdone r3=21/Yes agr21 qc:LookupOK close ok' +
            ' hend ans=LookupOK cur=21 curmark=1 mo=1 count=20 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76327 "MOA T 76327"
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
    procedure B_cnt20_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(25, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 agr25 goto21 r0=21/Yes agr21 agr21 act1 agr21 agr21 agr20 agr19 agr18 agr17 agr16 agr15 agr14 agr13 agr12 agr11 agr10 agr9 agr8 agr7 agr6 agr' +
            '5 agr4 agr3 agr2 shown h2 r1=21/Yes agr21 qc:LookupOK close ok hend ans=LookupOK cur=21 curmark=1 mo=1 count=20 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15' +
            ';16;17;18;19;20;21;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto21') else Log.Add('goto21!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(21);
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

codeunit 76328 "MOA T 76328"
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
    procedure B_cnt20_later_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(25, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 agr25 goto21 r0=21/Yes agr21 agr21 act1 agr21 agr21 agr20 agr19 agr18 agr17 agr16 agr15 agr14 agr13 agr12 agr11 agr10 agr9 agr8 agr7 agr6 agr' +
            '5 agr4 agr3 agr2 shown h2 r1=21/Yes row2 row3 row4 row5 row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 row21 en' +
            'umdone r3=21/Yes agr21 qc:LookupOK close ok hend ans=LookupOK cur=21 curmark=1 mo=1 count=20 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto21') else Log.Add('goto21!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(21);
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

codeunit 76329 "MOA T 76329"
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
    procedure B_cnt20_unm()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(25, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes qc:LookupOK close o' +
            'k hend ans=LookupOK cur=2 curmark=1 mo=1 count=20 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;');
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

codeunit 76337 "MOA T 76337"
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
    procedure B_cnt20_unm_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(25, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes row2 row3 row4 row5' +
            ' row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 row21 enumdone r3=21/Yes agr21 qc:LookupOK close ok hend ans=Lo' +
            'okupOK cur=21 curmark=1 mo=1 count=20 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;');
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

codeunit 76339 "MOA T 76339"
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
    procedure B_cnt21_first()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(26, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes qc:Look' +
            'upOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=21 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(2);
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

codeunit 76346 "MOA T 76346"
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
    procedure B_cnt21_first_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(26, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes row2 ro' +
            'w3 row4 row5 row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 agr20 agr21 agr22 row21 row22 enumdone r3=22/Yes qc' +
            ':LookupOK close ok hend ans=LookupOK cur=22 curmark=1 mo=1 count=21 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76347 "MOA T 76347"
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
    procedure B_cnt21_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(26, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 agr25 agr26 goto22 r0=22/Yes agr22 agr22 act1 agr22 agr22 agr21 agr20 agr19 agr18 agr17 agr16 agr15 agr14 agr13 agr12 agr11 agr10 agr9 agr8 a' +
            'gr7 agr6 agr5 agr4 agr3 agr2 shown h2 r1=22/Yes agr22 qc:LookupOK close ok hend ans=LookupOK cur=22 curmark=1 mo=1 count=21 rows=2;3;4;5;6;7;8;9;10;11' +
            ';12;13;14;15;16;17;18;19;20;21;22;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto22') else Log.Add('goto22!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(22);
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

codeunit 76348 "MOA T 76348"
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
    procedure B_cnt21_later_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(26, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 agr25 agr26 goto22 r0=22/Yes agr22 agr22 act1 agr22 agr22 agr21 agr20 agr19 agr18 agr17 agr16 agr15 agr14 agr13 agr12 agr11 agr10 agr9 agr8 a' +
            'gr7 agr6 agr5 agr4 agr3 agr2 shown h2 r1=22/Yes row2 row3 row4 row5 row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 ro' +
            'w20 row21 row22 enumdone r3=22/Yes agr22 qc:LookupOK close ok hend ans=LookupOK cur=22 curmark=1 mo=1 count=21 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;' +
            '16;17;18;19;20;21;22;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto22') else Log.Add('goto22!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(22);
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

codeunit 76349 "MOA T 76349"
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
    procedure B_cnt21_unm()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(26, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes qc:LookupOK close o' +
            'k hend ans=LookupOK cur=2 curmark=1 mo=1 count=21 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;');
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

codeunit 76350 "MOA T 76350"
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
    procedure B_cnt21_unm_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(26, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes row2 row3 row4 row5' +
            ' row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 agr20 agr21 agr22 row21 row22 enumdone r3=22/Yes qc:LookupOK cl' +
            'ose ok hend ans=LookupOK cur=22 curmark=1 mo=1 count=21 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;');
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

codeunit 76352 "MOA T 76352"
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
    procedure B_cnt60_first()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(65, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes qc:Look' +
            'upOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=60 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;23;24;25;26;27;28;29;30;31;3' +
            '2;33;34;35;36;37;38;39;40;41;42;43;44;45;46;47;48;49;50;51;52;53;54;55;56;57;58;59;60;61;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto2') else Log.Add('goto2!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(2);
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

codeunit 76353 "MOA T 76353"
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
    procedure B_cnt60_first_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(65, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h goto2 r0=2/Yes agr2 agr2 ac' +
            't1 agr2 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes row2 ro' +
            'w3 row4 row5 row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 agr20 agr21 agr22 agr23 agr24 agr25 agr26 agr27 agr' +
            '28 agr29 agr30 agr31 agr32 agr33 agr34 agr35 agr36 agr37 agr38 agr39 agr40 agr41 row21 row22 row23 row24 row25 row26 row27 row28 row29 row30 row31 row' +
            '32 row33 row34 row35 row36 row37 row38 row39 row40 agr40 agr41 agr42 agr43 agr44 agr45 agr46 agr47 agr48 agr49 agr50 agr51 agr52 agr53 agr54 agr55 agr' +
            '56 agr57 agr58 agr59 agr60 agr61 row41 row42 row43 row44 row45 row46 row47 row48 row49 row50 row51 row52 row53 row54 row55 row56 row57 row58 row59 row' +
            '60 agr60 agr61 row61 enumdone r3=61/Yes agr61 qc:LookupOK close ok hend ans=LookupOK cur=61 curmark=1 mo=1 count=60 rows=2;3;4;5;6;7;8;9;10;11;12;13;1' +
            '4;15;16;17;18;19;20;21;22;23;24;25;26;27;28;29;30;31;32;33;34;35;36;37;38;39;40;41;42;43;44;45;46;47;48;49;50;51;52;53;54;55;56;57;58;59;60;61;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76354 "MOA T 76354"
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
    procedure B_cnt60_later()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(65, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 agr25 agr26 agr27 agr28 agr29 agr30 agr31 agr32 agr33 agr34 agr35 agr36 agr37 agr38 agr39 agr40 agr39 agr40 agr41 agr42 agr43 agr44 agr45 agr' +
            '46 agr47 agr48 agr49 agr50 agr51 agr52 agr53 agr54 agr55 agr56 agr57 agr58 agr59 agr60 agr59 agr60 agr61 agr62 agr63 agr64 agr65 goto61 r0=61/Yes agr6' +
            '1 agr61 act1 agr61 agr61 agr60 agr59 agr58 agr57 agr56 agr55 agr54 agr53 agr52 agr51 agr50 agr49 agr48 agr47 agr46 agr45 agr44 agr43 agr42 agr41 shown' +
            ' h2 r1=61/Yes agr61 qc:LookupOK close ok hend ans=LookupOK cur=61 curmark=1 mo=1 count=60 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;' +
            '23;24;25;26;27;28;29;30;31;32;33;34;35;36;37;38;39;40;41;42;43;44;45;46;47;48;49;50;51;52;53;54;55;56;57;58;59;60;61;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto61') else Log.Add('goto61!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(61);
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

codeunit 76355 "MOA T 76355"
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
    procedure B_cnt60_later_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(65, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h agr19 agr20 agr21 agr22 agr' +
            '23 agr24 agr25 agr26 agr27 agr28 agr29 agr30 agr31 agr32 agr33 agr34 agr35 agr36 agr37 agr38 agr39 agr40 agr39 agr40 agr41 agr42 agr43 agr44 agr45 agr' +
            '46 agr47 agr48 agr49 agr50 agr51 agr52 agr53 agr54 agr55 agr56 agr57 agr58 agr59 agr60 agr59 agr60 agr61 agr62 agr63 agr64 agr65 goto61 r0=61/Yes agr6' +
            '1 agr61 act1 agr61 agr61 agr60 agr59 agr58 agr57 agr56 agr55 agr54 agr53 agr52 agr51 agr50 agr49 agr48 agr47 agr46 agr45 agr44 agr43 agr42 agr41 shown' +
            ' h2 r1=61/Yes agr61 agr41 agr40 agr39 agr38 agr37 agr36 agr35 agr34 agr33 agr32 agr31 agr30 agr29 agr28 agr27 agr26 agr25 agr24 agr23 agr22 agr21 agr2' +
            '0 agr19 agr18 agr17 agr16 agr15 agr14 agr13 agr12 agr11 agr10 agr9 agr8 agr7 agr6 agr5 agr4 agr3 agr2 row2 row3 row4 row5 row6 row7 row8 row9 row10 ro' +
            'w11 row12 row13 row14 row15 row16 row17 row18 row19 row20 row21 row22 row23 row24 row25 row26 row27 row28 row29 row30 row31 row32 row33 row34 row35 ro' +
            'w36 row37 row38 row39 row40 row41 row42 row43 row44 row45 row46 row47 row48 row49 row50 row51 row52 row53 row54 row55 row56 row57 row58 row59 row60 ro' +
            'w61 enumdone r3=61/Yes agr61 qc:LookupOK close ok hend ans=LookupOK cur=61 curmark=1 mo=1 count=60 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;' +
            '20;21;22;23;24;25;26;27;28;29;30;31;32;33;34;35;36;37;38;39;40;41;42;43;44;45;46;47;48;49;50;51;52;53;54;55;56;57;58;59;60;61;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
    begin
        Log.Add('h');
        if Try0(P) then Log.Add('goto61') else Log.Add('goto61!' + GetLastErrorCode() + ':' + GetLastErrorText());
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
        P.GoToKey(61);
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

codeunit 76356 "MOA T 76356"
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
    procedure B_cnt60_unm()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(65, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes qc:LookupOK close o' +
            'k hend ans=LookupOK cur=2 curmark=1 mo=1 count=60 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;18;19;20;21;22;23;24;25;26;27;28;29;30;31;32;33;34;35;3' +
            '6;37;38;39;40;41;42;43;44;45;46;47;48;49;50;51;52;53;54;55;56;57;58;59;60;61;');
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

codeunit 76357 "MOA T 76357"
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
    procedure B_cnt60_unm_enum()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(65, '2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr1 h r0=1/No agr1 act1 agr2 agr2' +
            ' agr3 agr4 agr5 agr6 agr7 agr8 agr9 agr10 agr11 agr12 agr13 agr14 agr15 agr16 agr17 agr18 agr19 agr20 agr21 agr2 shown h2 r1=2/Yes row2 row3 row4 row5' +
            ' row6 row7 row8 row9 row10 row11 row12 row13 row14 row15 row16 row17 row18 row19 row20 agr20 agr21 agr22 agr23 agr24 agr25 agr26 agr27 agr28 agr29 agr' +
            '30 agr31 agr32 agr33 agr34 agr35 agr36 agr37 agr38 agr39 agr40 agr41 row21 row22 row23 row24 row25 row26 row27 row28 row29 row30 row31 row32 row33 row' +
            '34 row35 row36 row37 row38 row39 row40 agr40 agr41 agr42 agr43 agr44 agr45 agr46 agr47 agr48 agr49 agr50 agr51 agr52 agr53 agr54 agr55 agr56 agr57 agr' +
            '58 agr59 agr60 agr61 row41 row42 row43 row44 row45 row46 row47 row48 row49 row50 row51 row52 row53 row54 row55 row56 row57 row58 row59 row60 agr60 agr' +
            '61 row61 enumdone r3=61/Yes agr61 qc:LookupOK close ok hend ans=LookupOK cur=61 curmark=1 mo=1 count=60 rows=2;3;4;5;6;7;8;9;10;11;12;13;14;15;16;17;1' +
            '8;19;20;21;22;23;24;25;26;27;28;29;30;31;32;33;34;35;36;37;38;39;40;41;42;43;44;45;46;47;48;49;50;51;52;53;54;55;56;57;58;59;60;61;');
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

codeunit 76365 "MOA T 76365"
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
    procedure B_cnt0_unm()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(5, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr1 h r0=1/No agr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the page. hend qc:' +
            'LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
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

codeunit 76366 "MOA T 76366"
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
    procedure B_cb_ext_none_read()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P13";
    begin
        Log.Reset(5, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open extagr1 extagr2 extagr3 extagr4 extagr5 extagr1 h goto2 r0=2/No extagr2 extagr2 act1 extagr2 extagr2 extagr3 extagr2 shown h2 r1=2/No row2 row3 e' +
            'numdone r3=3/No extagr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P13")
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
    local procedure Try0(var P: TestPage "MOA P13")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P13")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P13")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P13")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P13")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76367 "MOA T 76367"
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
    procedure B_cb_ext_none_mark()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P13";
    begin
        Log.Reset(5, '2,3', 'mark');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open extagr1 extagr2 extagr3 extagr4 extagr5 extagr1 h goto2 r0=2/No extagr2 extagr2 act1 extagr2 unmark2 extagr3 shown h2 r1=3/No row3 enumdone r3=3/' +
            'No qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=1 rows=3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P13")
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
    local procedure Try0(var P: TestPage "MOA P13")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P13")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P13")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P13")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P13")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76368 "MOA T 76368"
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
    procedure B_cb_ext_none_filter()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P13";
    begin
        Log.Reset(5, '2,3', 'filter');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open extagr1 extagr2 extagr3 extagr4 extagr5 extagr1 h goto2 r0=2/No extagr2 extagr2 act1 extagr2 filter extagr2 shown h2 r1=2/No row2 enumdone r3=2/N' +
            'o qc:LookupOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P13")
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
    local procedure Try0(var P: TestPage "MOA P13")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P13")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P13")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P13")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P13")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76369 "MOA T 76369"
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
    procedure B_cb_ext_none_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P13";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open extagr1 extagr2 extagr3 extagr4 extagr1 h r0=1/No extagr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the p' +
            'age. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P13")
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
    local procedure TryRead(var P: TestPage "MOA P13")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P13")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P13")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76370 "MOA T 76370"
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
    procedure B_cb_ext_none_m1set()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P13";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open extagr1 extagr2 extagr3 extagr4 extagr1 h val11 set1 r0=1/Yes extagr1 act1 extagr1 extagr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=Lookup' +
            'OK cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P13")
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
    local procedure Try0(var P: TestPage "MOA P13")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P13")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P13")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P13")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76371 "MOA T 76371"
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
    procedure B_cb_ext_agr_read()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P14";
    begin
        Log.Reset(5, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 extagr1 agr2 extagr2 agr3 extagr3 agr4 extagr4 agr5 extagr5 agr1 extagr1 h goto2 r0=2/Yes agr2 extagr2 agr2 extagr2 act1 agr2 extagr2 agr2 e' +
            'xtagr2 agr3 extagr3 agr2 extagr2 shown h2 r1=2/Yes row2 row3 enumdone r3=3/Yes agr3 extagr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=' +
            '1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P14")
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
    local procedure Try0(var P: TestPage "MOA P14")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P14")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P14")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P14")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P14")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76372 "MOA T 76372"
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
    procedure B_cb_ext_agr_mark()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P14";
    begin
        Log.Reset(5, '2,3', 'mark');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 extagr1 agr2 extagr2 agr3 extagr3 agr4 extagr4 agr5 extagr5 agr1 extagr1 h goto2 r0=2/Yes agr2 extagr2 agr2 extagr2 act1 agr2 extagr2 unmark' +
            '2 agr3 extagr3 shown h2 r1=3/Yes row3 enumdone r3=3/Yes qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=1 rows=3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P14")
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
    local procedure Try0(var P: TestPage "MOA P14")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P14")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P14")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P14")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P14")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76373 "MOA T 76373"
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
    procedure B_cb_ext_agr_filter()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P14";
    begin
        Log.Reset(5, '2,3', 'filter');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 extagr1 agr2 extagr2 agr3 extagr3 agr4 extagr4 agr5 extagr5 agr1 extagr1 h goto2 r0=2/Yes agr2 extagr2 agr2 extagr2 act1 agr2 extagr2 filter' +
            ' agr2 extagr2 shown h2 r1=2/Yes row2 enumdone r3=2/Yes qc:LookupOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P14")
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
    local procedure Try0(var P: TestPage "MOA P14")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P14")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P14")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P14")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P14")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76374 "MOA T 76374"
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
    procedure B_cb_ext_agr_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P14";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 extagr1 agr2 extagr2 agr3 extagr3 agr4 extagr4 agr1 extagr1 h r0=1/No agr1 extagr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in act' +
            'ion = OK is not found on the page. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P14")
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
    local procedure TryRead(var P: TestPage "MOA P14")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P14")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P14")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76375 "MOA T 76375"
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
    procedure B_cb_ext_agr_m1set()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P14";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 extagr1 agr2 extagr2 agr3 extagr3 agr4 extagr4 agr1 extagr1 h val11 set1 r0=1/Yes agr1 extagr1 act1 agr1 extagr1 agr1 extagr1 shown h2 r1=1/' +
            'Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P14")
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
    local procedure Try0(var P: TestPage "MOA P14")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P14")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P14")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P14")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76376 "MOA T 76376"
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
    procedure B_cb_sub_none_read()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P15";
    begin
        Log.Reset(5, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open subagr1 subagr2 subagr3 subagr4 subagr5 subagr1 h goto2 r0=2/No subagr2 subagr2 act1 subagr2 subagr2 subagr3 subagr2 shown h2 r1=2/No row2 row3 e' +
            'numdone r3=3/No subagr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P15")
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
    local procedure Try0(var P: TestPage "MOA P15")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P15")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P15")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P15")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P15")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76377 "MOA T 76377"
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
    procedure B_cb_sub_none_mark()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P15";
    begin
        Log.Reset(5, '2,3', 'mark');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open subagr1 subagr2 subagr3 subagr4 subagr5 subagr1 h goto2 r0=2/No subagr2 subagr2 act1 subagr2 unmark2 subagr3 shown h2 r1=3/No row3 enumdone r3=3/' +
            'No qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=1 rows=3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P15")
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
    local procedure Try0(var P: TestPage "MOA P15")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P15")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P15")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P15")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P15")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76378 "MOA T 76378"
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
    procedure B_cb_sub_none_filter()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P15";
    begin
        Log.Reset(5, '2,3', 'filter');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open subagr1 subagr2 subagr3 subagr4 subagr5 subagr1 h goto2 r0=2/No subagr2 subagr2 act1 subagr2 filter subagr2 shown h2 r1=2/No row2 enumdone r3=2/N' +
            'o qc:LookupOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P15")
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
    local procedure Try0(var P: TestPage "MOA P15")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P15")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P15")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P15")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P15")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76379 "MOA T 76379"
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
    procedure B_cb_sub_none_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P15";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open subagr1 subagr2 subagr3 subagr4 subagr1 h r0=1/No subagr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in action = OK is not found on the p' +
            'age. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P15")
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
    local procedure TryRead(var P: TestPage "MOA P15")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P15")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P15")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76391 "MOA T 76391"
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
    procedure B_cb_sub_none_m1set()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P15";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open subagr1 subagr2 subagr3 subagr4 subagr1 h val11 set1 r0=1/Yes subagr1 act1 subagr1 subagr1 shown h2 r1=1/Yes qc:LookupOK close ok hend ans=Lookup' +
            'OK cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P15")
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
    local procedure Try0(var P: TestPage "MOA P15")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P15")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P15")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P15")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76396 "MOA T 76396"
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
    procedure B_cb_sub_agr_read()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P16";
    begin
        Log.Reset(5, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 subagr1 agr2 subagr2 agr3 subagr3 agr4 subagr4 agr5 subagr5 agr1 subagr1 h goto2 r0=2/Yes agr2 subagr2 agr2 subagr2 act1 agr2 subagr2 agr2 s' +
            'ubagr2 agr3 subagr3 agr2 subagr2 shown h2 r1=2/Yes row2 row3 enumdone r3=3/Yes agr3 subagr3 qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=' +
            '1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P16")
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
    local procedure Try0(var P: TestPage "MOA P16")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P16")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P16")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P16")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P16")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76397 "MOA T 76397"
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
    procedure B_cb_sub_agr_mark()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P16";
    begin
        Log.Reset(5, '2,3', 'mark');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 subagr1 agr2 subagr2 agr3 subagr3 agr4 subagr4 agr5 subagr5 agr1 subagr1 h goto2 r0=2/Yes agr2 subagr2 agr2 subagr2 act1 agr2 subagr2 unmark' +
            '2 agr3 subagr3 shown h2 r1=3/Yes row3 enumdone r3=3/Yes qc:LookupOK close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=1 rows=3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P16")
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
    local procedure Try0(var P: TestPage "MOA P16")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P16")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P16")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P16")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P16")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76398 "MOA T 76398"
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
    procedure B_cb_sub_agr_filter()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P16";
    begin
        Log.Reset(5, '2,3', 'filter');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 subagr1 agr2 subagr2 agr3 subagr3 agr4 subagr4 agr5 subagr5 agr1 subagr1 h goto2 r0=2/Yes agr2 subagr2 agr2 subagr2 act1 agr2 subagr2 filter' +
            ' agr2 subagr2 shown h2 r1=2/Yes row2 enumdone r3=2/Yes qc:LookupOK close ok hend ans=LookupOK cur=2 curmark=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P16")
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
    local procedure Try0(var P: TestPage "MOA P16")
    begin
        P.GoToKey(2);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P16")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P16")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P16")
    begin
        if P.First() then
            repeat
                Log.Add('row' + P.Number.Value());
            until not P.Next();
    end;

    [TryFunction]
    local procedure Try4(var P: TestPage "MOA P16")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76400 "MOA T 76400"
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
    procedure B_cb_sub_agr_m0()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P16";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 subagr1 agr2 subagr2 agr3 subagr3 agr4 subagr4 agr1 subagr1 h r0=1/No agr1 subagr1 act1 shown h2 r1=/ ok!TestActionNotFound:The built-in act' +
            'ion = OK is not found on the page. hend qc:LookupCancel close ans=LookupCancel cur=0 curmark=0 mo=1 count=0 rows=');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P16")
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
    local procedure TryRead(var P: TestPage "MOA P16")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try1(var P: TestPage "MOA P16")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P16")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76401 "MOA T 76401"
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
    procedure B_cb_sub_agr_m1set()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P16";
    begin
        Log.Reset(4, '', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 subagr1 agr2 subagr2 agr3 subagr3 agr4 subagr4 agr1 subagr1 h val11 set1 r0=1/Yes agr1 subagr1 act1 agr1 subagr1 agr1 subagr1 shown h2 r1=1/' +
            'Yes qc:LookupOK close ok hend ans=LookupOK cur=1 curmark=1 mo=1 count=1 rows=1;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P16")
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
    local procedure Try0(var P: TestPage "MOA P16")
    begin
        P.GoToKey(1);
        P.Mark.SetValue(true);
    end;

    [TryFunction]
    local procedure TryRead(var P: TestPage "MOA P16")
    begin
        Seen := P.Number.Value() + '/' + P.Mark.Value();
    end;

    [TryFunction]
    local procedure Try2(var P: TestPage "MOA P16")
    begin
        P.Show.Invoke();
    end;

    [TryFunction]
    local procedure Try3(var P: TestPage "MOA P16")
    begin
        P.OK().Invoke();
    end;
}

codeunit 76402 "MOA T 76402"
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
    procedure B_cb_page_agr_read()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(5, '2,3', 'read');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr1 h goto2 r0=2/Yes agr2 agr2 act1 agr2 agr2 agr3 agr2 shown h2 r1=2/Yes row2 row3 enumdone r3=3/Yes agr3 qc:LookupOK ' +
            'close ok hend ans=LookupOK cur=3 curmark=1 mo=1 count=2 rows=2;3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76408 "MOA T 76408"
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
    procedure B_cb_page_agr_mark()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(5, '2,3', 'mark');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr1 h goto2 r0=2/Yes agr2 agr2 act1 agr2 unmark2 agr3 shown h2 r1=3/Yes row3 enumdone r3=3/Yes qc:LookupOK close ok hen' +
            'd ans=LookupOK cur=3 curmark=1 mo=1 count=1 rows=3;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76415 "MOA T 76415"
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
    procedure B_cb_page_agr_filter()
    var
        Row: Record "MOA Int";
        CodeRow: Record "MOA Code";
        Sel: Page "MOA P0";
    begin
        Log.Reset(5, '2,3', 'filter');
        Sel.LookupMode(true);
        Answer := Sel.RunModal();
        Log.Add('ans=' + Format(Answer));
        Log.Add(Sel.Caller());
        Observer.Observe('log', Log.Get());
        Observer.Expect('log',
            'open agr1 agr2 agr3 agr4 agr5 agr1 h goto2 r0=2/Yes agr2 agr2 act1 agr2 filter agr2 shown h2 r1=2/Yes row2 enumdone r3=2/Yes qc:LookupOK close ok hend' +
            ' ans=LookupOK cur=2 curmark=1 mo=1 count=1 rows=2;');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "MOA P0")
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
    local procedure Try0(var P: TestPage "MOA P0")
    begin
        P.GoToKey(2);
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

codeunit 76416 "MOA T 76416"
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
    procedure B_cb_page_agr_m0()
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

codeunit 76417 "MOA T 76417"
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
    procedure B_cb_page_agr_m1set()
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

