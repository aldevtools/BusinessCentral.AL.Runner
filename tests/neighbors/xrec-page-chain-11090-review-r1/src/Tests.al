codeunit 52150 "NR11090 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NR11090 Log";

    local procedure Start()
    var
        Loc: Record Location;
    begin
        Loc.SetFilter(Code, 'XPC*');
        Loc.DeleteAll(false);
        Log.Reset();
    end;

    local procedure Done(Expected: Text)
    var
        Loc: Record Location;
        T: Text;
        Got: Text;
    begin
        Loc.SetFilter(Code, 'XPC*');
        if Loc.FindSet() then
            repeat
                T += Loc.Code + '|' + Loc.Name + '|' + Format(Loc."NR11090 Chain") + Format(Loc."NR11090 Chain X") + Format(Loc."NR11090 Chain H") + Format(Loc."NR11090 Chain N") + Format(Loc."NR11090 Chain S") + ' ; ';
            until Loc.Next() = 0;
        Got := StrSubstNo('OBS %1 STORED %2', Log.Dump(), T);
        if DelChr(Got, '>', ' ') <> Expected then
            Error('got %1, BC 28.5 gave %2', Got, Expected);
    end;

    local procedure CardInsert(Mode: Text)
    var
        Card: TestPage "NR11090 Card";
    begin
        Start();
        Log.SetMode(Mode);
        Card.OpenNew();
        Card.Code.SetValue('XPC1');
        Card.Close();
    end;

    local procedure DirectInsert(Mode: Text)
    var
        R: Record Location;
    begin
        Start();
        R.Init();
        R.Code := 'XPC1';
        R.Validate(R.Name, 'CALLER');
        Log.SetMode(Mode);
        R.Insert(true);
    end;

    local procedure DirectDelete(Mode: Text)
    var
        R: Record Location;
    begin
        Start();
        R.Init();
        R.Code := 'XPC1';
        R.Name := 'SEED';
        R.Insert(false);
        R.Get('XPC1');
        Log.SetMode(Mode);
        R.Delete(true);
    end;

    [Test]
    procedure Card_v_read()
    begin
        CardInsert('v:read');
        Done('');
    end;

    [Test]
    procedure Card_v_copy()
    begin
        CardInsert('v:copy');
        Done('');
    end;

    [Test]
    procedure Card_v_write()
    begin
        CardInsert('v:write');
        Done('');
    end;

    [Test]
    procedure Card_v_getfilters()
    begin
        CardInsert('v:getfilters');
        Done('');
    end;

    [Test]
    procedure Card_v_getposition()
    begin
        CardInsert('v:getposition');
        Done('');
    end;

    [Test]
    procedure Card_v_find()
    begin
        CardInsert('v:find');
        Done('');
    end;

    [Test]
    procedure Card_v_setrange()
    begin
        CardInsert('v:setrange');
        Done('');
    end;

    [Test]
    procedure Card_v_init()
    begin
        CardInsert('v:init');
        Done('');
    end;

    [Test]
    procedure Card_v_assignx()
    begin
        CardInsert('v:assignx');
        Done('');
    end;

    [Test]
    procedure Card_v_sub()
    begin
        CardInsert('v:sub');
        Done('');
    end;

    [Test]
    procedure Card_vc_write()
    begin
        CardInsert('vc:write');
        Done('');
    end;

    [Test]
    procedure Card_vc_assignx()
    begin
        CardInsert('vc:assignx');
        Done('');
    end;

    [Test]
    procedure Card_vc_init()
    begin
        CardInsert('vc:init');
        Done('');
    end;

    [Test]
    procedure Card_t_modify()
    begin
        CardInsert('t:modify');
        Done('');
    end;

    [Test]
    procedure Card_t_get()
    begin
        CardInsert('t:get');
        Done('');
    end;

    [Test]
    procedure Card_t_init()
    begin
        CardInsert('t:init');
        Done('');
    end;

    [Test]
    procedure Card_t_setrange()
    begin
        CardInsert('t:setrange');
        Done('');
    end;

    [Test]
    procedure Card_t_assign()
    begin
        CardInsert('t:assign');
        Done('');
    end;

    [Test]
    procedure Card_tv_modify()
    begin
        CardInsert('tv:modify');
        Done('');
    end;

    [Test]
    procedure Card_tv_get()
    begin
        CardInsert('tv:get');
        Done('');
    end;

    [Test]
    procedure Card_tv_init()
    begin
        CardInsert('tv:init');
        Done('');
    end;

    [Test]
    procedure Card_tv_setrange()
    begin
        CardInsert('tv:setrange');
        Done('');
    end;

    [Test]
    procedure Card_tv_assign()
    begin
        CardInsert('tv:assign');
        Done('');
    end;

    [Test]
    procedure Card_c_modify()
    begin
        CardInsert('c:modify');
        Done('');
    end;

    [Test]
    procedure Card_c_get()
    begin
        CardInsert('c:get');
        Done('');
    end;

    [Test]
    procedure Card_c_init()
    begin
        CardInsert('c:init');
        Done('');
    end;

    [Test]
    procedure Card_c_setrange()
    begin
        CardInsert('c:setrange');
        Done('');
    end;

    [Test]
    procedure Card_c_assign()
    begin
        CardInsert('c:assign');
        Done('');
    end;

    [Test]
    procedure Card_h_1()
    begin
        CardInsert('h:1');
        Done('');
    end;

    [Test]
    procedure Card_h_2()
    begin
        CardInsert('h:2');
        Done('');
    end;

    [Test]
    procedure Card_h_local()
    begin
        CardInsert('h:local');
        Done('');
    end;

    [Test]
    procedure Card_h_3()
    begin
        CardInsert('h:3');
        Done('');
    end;

    [Test]
    procedure Card_hv_3()
    begin
        CardInsert('hv:3');
        Done('');
    end;

    [Test]
    procedure Card_m_val()
    begin
        CardInsert('m:val');
        Done('');
    end;

    [Test]
    procedure Card_m_proc()
    begin
        CardInsert('m:proc');
        Done('');
    end;

    [Test]
    procedure Card_m_sub()
    begin
        CardInsert('m:sub');
        Done('');
    end;

    [Test]
    procedure DirectInsert_h_2()
    begin
        DirectInsert('h:2');
        Done('');
    end;

    [Test]
    procedure DirectInsert_h_local()
    begin
        DirectInsert('h:local');
        Done('');
    end;

    [Test]
    procedure DirectInsert_h_3()
    begin
        DirectInsert('h:3');
        Done('');
    end;

    [Test]
    procedure DirectInsert_hv_3()
    begin
        DirectInsert('hv:3');
        Done('');
    end;

    [Test]
    procedure DirectDelete_h_3()
    begin
        DirectDelete('h:3');
        Done('');
    end;
}
