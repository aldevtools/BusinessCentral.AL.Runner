table 65909 "NRF HP Pos Row"
{
    fields { field(1; Id; Integer) { } field(2; Grp; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } key(G; Grp) { } }
}
table 65910 "NRF HP Pos TRow"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; Grp; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } key(G; Grp) { } }
}
// The order by Grp is 3, 2, 0, 1: neither end of either key is the row with the blank key in both.
codeunit 65911 "NRF HP Pos Log"
{
    SingleInstance = true;
    var
        T: Text;
        Mv: Text;
        First: Integer;
    procedure Start(NewMove: Text; NewFirst: Integer)
    begin
        T := '';
        Mv := NewMove;
        First := NewFirst;
    end;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Get(): Text begin exit(T); end;
    procedure Move(): Text begin exit(Mv); end;
    procedure FirstId(): Integer begin exit(First); end;
    procedure GrpOf(Id: Integer): Integer
    begin
        case Id of
            0: exit(25);
            1: exit(30);
            2: exit(20);
            3: exit(10);
        end;
    end;
    procedure Fill(var Row: Record "NRF HP Pos Row"; Id: Integer)
    begin
        Row.Id := Id;
        Row.Grp := GrpOf(Id);
    end;
    procedure Fill(var Row: Record "NRF HP Pos TRow"; Id: Integer)
    begin
        Row.Id := Id;
        Row.Grp := GrpOf(Id);
    end;
}
page 65912 "NRF HP Pos S"
{
    PageType = Card;
    SourceTable = "NRF HP Pos Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HP Pos Log";
    begin
        Log.Add(StrSubstNo('open %1/%2', Rec.Id, Rec.Count()));
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('left %1', Rec.Id));
    end;
}
page 65913 "NRF HP Pos ST"
{
    PageType = Card;
    SourceTable = "NRF HP Pos Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HP Pos Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open %1/%2', Rec.Id, Rec.Count()));
        if Rec.IsEmpty() then
            for i := Log.FirstId() to 3 do begin
                Log.Fill(Rec, i);
                Rec.Insert();
            end;
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('left %1', Rec.Id));
    end;
}
page 65914 "NRF HP Pos TT"
{
    PageType = Card;
    SourceTable = "NRF HP Pos TRow";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HP Pos Log";
        i: Integer;
    begin
        Log.Add(StrSubstNo('open %1/%2', Rec.Id, Rec.Count()));
        if Rec.IsEmpty() then
            for i := Log.FirstId() to 3 do begin
                Log.Fill(Rec, i);
                Rec.Insert();
            end;
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('left %1', Rec.Id));
    end;
}
// S: a stored source; ST: SourceTableTemporary; TT: a temporary table. Then the first Id (0: with a row on the blank key), what
// OnOpenPage does (L: FindLast, F: FindFirst, N: no find), what the page is given, and the runs (m: RunModal, r: Run, k: SetTableView).
codeunit 65915 "NRF HP Pos S Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HP Pos Log";
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_v_mm()
    begin
        Variable(0, 'L', 'v', 'mm');
        Check('open 0/4;left 3;shows 0;-;open 0/4;left 3;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_k_mm()
    begin
        Variable(0, 'L', 'k', 'mm');
        Check('open 0/4;left 1;shows 0;-;open 0/4;left 1;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_kf_mm()
    begin
        Variable(0, 'L', 'kf', 'mm');
        Check('open 0/3;left 1;shows 3;-;open 3/3;left 1;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S0L_v1_mr()
    begin
        Variable(0, 'L', 'v1', 'mr');
        Check('open 1/4;left 3;shows 1;-;open 1/4;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_f1_mkm()
    begin
        Variable(0, 'L', 'f1', 'mkm');
        Check('open 1/3;left 3;shows 1;-;open 1/4;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_fb_mm()
    begin
        Variable(0, 'L', 'fb', 'mm');
        Check('open 0/3;left 3;shows 1;-;open 1/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_rf1_mm()
    begin
        Variable(0, 'L', 'rf1', 'mm');
        Check('open 1/4;left 3;shows 1;-;open 1/4;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_s0_m()
    begin
        Static(0, 'L', 's0', 'm');
        Check('open 0/4;left 3;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0L_sf0_m()
    begin
        Static(0, 'L', 'sf0', 'm');
        Check('open 0/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S0L_sg3_r()
    begin
        Static(0, 'L', 'sg3', 'r');
        Check('open 3/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S0N_vp_mr()
    begin
        Variable(0, 'N', 'vp', 'mr');
        Check('open 0/4;left 0;shows 0;-;open 0/4;left 0;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S0N_k_mr()
    begin
        Variable(0, 'N', 'k', 'mr');
        Check('open 0/4;left 0;shows 0;-;open 0/4;left 0;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0N_g_mm()
    begin
        Variable(0, 'N', 'g', 'mm');
        Check('open 0/2;left 0;shows 1;-;open 1/2;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S0N_v1_rr()
    begin
        Variable(0, 'N', 'v1', 'rr');
        Check('open 1/4;left 1;shows 1;-;open 0/4;left 0;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0N_g3_mm()
    begin
        Variable(0, 'N', 'g3', 'mm');
        Check('open 3/2;left 3;shows 2;-;open 2/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S0N_fb_mr()
    begin
        Variable(0, 'N', 'fb', 'mr');
        Check('open 0/3;left 0;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S0N_r1f_rr()
    begin
        Variable(0, 'N', 'r1f', 'rr');
        Check('open 1/3;left 1;shows 1;-;open 0/4;left 0;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0N_s0_m()
    begin
        Static(0, 'N', 's0', 'm');
        Check('open 0/4;left 0;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S0N_sf1_r()
    begin
        Static(0, 'N', 'sf1', 'r');
        Check('open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S0N_sg3_m()
    begin
        Static(0, 'N', 'sg3', 'm');
        Check('open 3/2;left 3;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S1L_v_mr()
    begin
        Variable(1, 'L', 'v', 'mr');
        Check('open 0/3;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S1L_vp_mr()
    begin
        Variable(1, 'L', 'vp', 'mr');
        Check('open 0/3;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1L_f_mm()
    begin
        Variable(1, 'L', 'f', 'mm');
        Check('open 0/3;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1L_b_mm()
    begin
        Variable(1, 'L', 'b', 'mm');
        Check('open 0/3;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S1L_f1_mkr()
    begin
        Variable(1, 'L', 'f1', 'mkr');
        Check('open 1/3;left 3;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S1L_g3_mr()
    begin
        Variable(1, 'L', 'g3', 'mr');
        Check('open 3/2;left 2;shows 2;-;open 2/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1L_k2_mm()
    begin
        Variable(1, 'L', 'k2', 'mm');
        Check('open 2/3;left 1;shows 2;-;open 2/3;left 1;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S1L_rk2_rr()
    begin
        Variable(1, 'L', 'rk2', 'rr');
        Check('open 2/3;left 3;shows 2;-;open 0/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1L_sf0_m()
    begin
        Static(1, 'L', 'sf0', 'm');
        Check('open 0/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1L_sf1_m()
    begin
        Static(1, 'L', 'sf1', 'm');
        Check('open 1/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1L_sk2_m()
    begin
        Static(1, 'L', 'sk2', 'm');
        Check('open 2/3;left 1;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1N_v_mkm()
    begin
        Variable(1, 'N', 'v', 'mkm');
        Check('open 0/3;left 0;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1N_k_mm()
    begin
        Variable(1, 'N', 'k', 'mm');
        Check('open 0/3;left 0;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S1N_f_mr()
    begin
        Variable(1, 'N', 'f', 'mr');
        Check('open 0/3;left 0;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1N_kf_mm()
    begin
        Variable(1, 'N', 'kf', 'mm');
        Check('open 0/3;left 0;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure S1N_f1_mr()
    begin
        Variable(1, 'N', 'f1', 'mr');
        Check('open 1/3;left 1;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1N_fb_mm()
    begin
        Variable(1, 'N', 'fb', 'mm');
        Check('open 0/3;left 0;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S1N_k2_rr()
    begin
        Variable(1, 'N', 'k2', 'rr');
        Check('open 2/3;left 2;shows 2;-;open 0/3;left 0;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S1N_rf1_rr()
    begin
        Variable(1, 'N', 'rf1', 'rr');
        Check('open 1/3;left 1;shows 1;-;open 0/3;left 0;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1N_sf0_m()
    begin
        Static(1, 'N', 'sf0', 'm');
        Check('open 0/3;left 0;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1N_sg3_m()
    begin
        Static(1, 'N', 'sg3', 'm');
        Check('open 3/2;left 3;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S1N_sk2_m()
    begin
        Static(1, 'N', 'sk2', 'm');
        Check('open 2/3;left 2;shows 2;-;');
    end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HP Pos Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 3 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(FirstId: Integer; Move: Text; Given: Text; Runs: Text)
    var
        P: Page "NRF HP Pos S";
        Row: Record "NRF HP Pos Row";
        i: Integer;
    begin
        Seed(FirstId, Move);
        case Given of
            'v': P.SetTableView(Row);
            'vp': begin Log.Fill(Row, 2); P.SetTableView(Row); end;
            'k': begin Row.SetCurrentKey(Grp); P.SetTableView(Row); end;
            'f': begin Row.SetRange(Id, 1, 3); P.SetTableView(Row); end;
            'g': begin Row.SetRange(Id, 1, 2); P.SetTableView(Row); end;
            'kf': begin Row.SetCurrentKey(Grp); Row.SetRange(Id, 1, 3); P.SetTableView(Row); end;
            'b': P.SetRecord(Row);
            'v1': begin P.SetTableView(Row); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'f1': begin Row.SetRange(Id, 1, 3); P.SetTableView(Row); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'g3': begin Row.SetRange(Id, 1, 2); P.SetTableView(Row); Log.Fill(Row, 3); P.SetRecord(Row); end;
            'fb': begin Row.SetRange(Id, 1, 3); P.SetTableView(Row); P.SetRecord(Row); end;
            'k2': begin Row.SetCurrentKey(Grp); P.SetTableView(Row); Log.Fill(Row, 2); P.SetRecord(Row); end;
            'r1f': begin Log.Fill(Row, 1); P.SetRecord(Row); Row.SetRange(Id, 1, 3); P.SetTableView(Row); end;
            'rf1': begin Row.SetRange(Id, 1, 3); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'rk2': begin Row.SetCurrentKey(Grp); Log.Fill(Row, 2); P.SetRecord(Row); end;
        end;
        for i := 1 to StrLen(Runs) do
            case CopyStr(Runs, i, 1) of
                'm': begin P.RunModal(); Log.Add('-'); end;
                'r': begin P.Run(); Log.Add('-'); end;
                'k': begin Clear(Row); Row.SetCurrentKey(Grp); P.SetTableView(Row); end;
            end;
    end;
    local procedure Static(FirstId: Integer; Move: Text; Given: Text; Runs: Text)
    var
        Row: Record "NRF HP Pos Row";
    begin
        Seed(FirstId, Move);
        case Given of
            'sf0': Row.SetRange(Id, 1, 3);
            'sf1': begin Row.SetRange(Id, 1, 3); Log.Fill(Row, 1); end;
            'sg3': begin Row.SetRange(Id, 1, 2); Log.Fill(Row, 3); end;
            'sk2': begin Row.SetCurrentKey(Grp); Log.Fill(Row, 2); end;
        end;
        if Runs = 'm' then
            Page.RunModal(Page::"NRF HP Pos S", Row)
        else
            Page.Run(Page::"NRF HP Pos S", Row);
        Log.Add('-');
    end;
    local procedure Check(Expected: Text)
    begin
        if Log.Get() <> Expected then
            Error('OBS %1', Log.Get());
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HP Pos S")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HP Pos S")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}
// S: a stored source; ST: SourceTableTemporary; TT: a temporary table. Then the first Id (0: with a row on the blank key), what
// OnOpenPage does (L: FindLast, F: FindFirst, N: no find), what the page is given, and the runs (m: RunModal, r: Run, k: SetTableView).
codeunit 65916 "NRF HP Pos ST Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HP Pos Log";
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST0L_v_mr()
    begin
        Variable(0, 'L', 'v', 'mr');
        Check('open 0/0;left 3;shows 0;-;open 0/4;left 3;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST0L_v_mkr()
    begin
        Variable(0, 'L', 'v', 'mkr');
        Check('open 0/0;left 3;shows 0;-;open 0/4;left 1;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_vp_mm()
    begin
        Variable(0, 'L', 'vp', 'mm');
        Check('open 0/0;left 3;shows 0;-;open 0/4;left 3;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_f_mm()
    begin
        Variable(0, 'L', 'f', 'mm');
        Check('open 0/0;left 3;shows 1;-;open 1/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_g_mm()
    begin
        Variable(0, 'L', 'g', 'mm');
        Check('open 0/0;left 2;shows 1;-;open 1/2;left 2;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_b_mkm()
    begin
        Variable(0, 'L', 'b', 'mkm');
        Check('open 0/0;left 3;shows 0;-;open 0/4;left 1;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST0L_g3_mr()
    begin
        Variable(0, 'L', 'g3', 'mr');
        Check('open 3/0;left 2;shows 2;-;open 2/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_k2_mm()
    begin
        Variable(0, 'L', 'k2', 'mm');
        Check('open 2/0;left 1;shows 2;-;open 2/4;left 1;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_r1f_mm()
    begin
        Variable(0, 'L', 'r1f', 'mm');
        Check('open 1/0;left 3;shows 1;-;open 1/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_rk2_mm()
    begin
        Variable(0, 'L', 'rk2', 'mm');
        Check('open 2/0;left 3;shows 2;-;open 2/4;left 3;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_sf1_m()
    begin
        Static(0, 'L', 'sf1', 'm');
        Check('open 1/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0L_sk2_m()
    begin
        Static(0, 'L', 'sk2', 'm');
        Check('open 2/4;left 1;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0N_v_mkm()
    begin
        Variable(0, 'N', 'v', 'mkm');
        Check('open 0/0;left 3;shows 0;-;open 0/4;left 0;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST0N_f_mkr()
    begin
        Variable(0, 'N', 'f', 'mkr');
        Check('open 0/0;left 3;shows 1;-;open 1/4;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST0N_kf_mr()
    begin
        Variable(0, 'N', 'kf', 'mr');
        Check('open 0/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0N_b_mm()
    begin
        Variable(0, 'N', 'b', 'mm');
        Check('open 0/0;left 3;shows 0;-;open 0/4;left 0;shows 0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST0N_f1_mr()
    begin
        Variable(0, 'N', 'f1', 'mr');
        Check('open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0N_k2_mm()
    begin
        Variable(0, 'N', 'k2', 'mm');
        Check('open 2/0;left 3;shows 2;-;open 2/4;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST0N_rf1_mr()
    begin
        Variable(0, 'N', 'rf1', 'mr');
        Check('open 1/0;left 3;shows 1;-;open 1/4;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0N_rk2_mm()
    begin
        Variable(0, 'N', 'rk2', 'mm');
        Check('open 2/0;left 3;shows 2;-;open 2/4;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST0N_sf0_m()
    begin
        Static(0, 'N', 'sf0', 'm');
        Check('open 0/3;left 0;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST0N_sk2_r()
    begin
        Static(0, 'N', 'sk2', 'r');
        Check('open 2/4;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST1L_k_mr()
    begin
        Variable(1, 'L', 'k', 'mr');
        Check('open 0/0;left 1;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1L_g_mm()
    begin
        Variable(1, 'L', 'g', 'mm');
        Check('open 0/0;left 2;shows 2;-;open 2/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1L_kf_mm()
    begin
        Variable(1, 'L', 'kf', 'mm');
        Check('open 0/0;left 1;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1L_v1_mkm()
    begin
        Variable(1, 'L', 'v1', 'mkm');
        Check('open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1L_fb_mm()
    begin
        Variable(1, 'L', 'fb', 'mm');
        Check('open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST1L_r1f_rr()
    begin
        Variable(1, 'L', 'r1f', 'rr');
        Check('open 1/0;left 3;shows 3;-;open 0/0;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1L_rf1_mm()
    begin
        Variable(1, 'L', 'rf1', 'mm');
        Check('open 1/0;left 3;shows 1;-;open 1/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1L_s0_m()
    begin
        Static(1, 'L', 's0', 'm');
        Check('open 0/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1L_sg3_m()
    begin
        Static(1, 'L', 'sg3', 'm');
        Check('open 3/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST1N_vp_mr()
    begin
        Variable(1, 'N', 'vp', 'mr');
        Check('open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1N_g_mm()
    begin
        Variable(1, 'N', 'g', 'mm');
        Check('open 0/0;left 3;shows 2;-;open 2/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1N_b_mkm()
    begin
        Variable(1, 'N', 'b', 'mkm');
        Check('open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1N_v1_mm()
    begin
        Variable(1, 'N', 'v1', 'mm');
        Check('open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1N_g3_mm()
    begin
        Variable(1, 'N', 'g3', 'mm');
        Check('open 3/0;left 3;shows 2;-;open 2/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1N_r1f_mm()
    begin
        Variable(1, 'N', 'r1f', 'mm');
        Check('open 1/0;left 3;shows 1;-;open 1/3;left 1;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure ST1N_rk2_mr()
    begin
        Variable(1, 'N', 'rk2', 'mr');
        Check('open 2/0;left 3;shows 2;-;open 2/3;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1N_s0_m()
    begin
        Static(1, 'N', 's0', 'm');
        Check('open 0/3;left 0;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST1N_sf1_m()
    begin
        Static(1, 'N', 'sf1', 'm');
        Check('open 1/3;left 1;shows 1;-;');
    end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HP Pos Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 3 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(FirstId: Integer; Move: Text; Given: Text; Runs: Text)
    var
        P: Page "NRF HP Pos ST";
        Row: Record "NRF HP Pos Row";
        i: Integer;
    begin
        Seed(FirstId, Move);
        case Given of
            'v': P.SetTableView(Row);
            'vp': begin Log.Fill(Row, 2); P.SetTableView(Row); end;
            'k': begin Row.SetCurrentKey(Grp); P.SetTableView(Row); end;
            'f': begin Row.SetRange(Id, 1, 3); P.SetTableView(Row); end;
            'g': begin Row.SetRange(Id, 1, 2); P.SetTableView(Row); end;
            'kf': begin Row.SetCurrentKey(Grp); Row.SetRange(Id, 1, 3); P.SetTableView(Row); end;
            'b': P.SetRecord(Row);
            'v1': begin P.SetTableView(Row); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'f1': begin Row.SetRange(Id, 1, 3); P.SetTableView(Row); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'g3': begin Row.SetRange(Id, 1, 2); P.SetTableView(Row); Log.Fill(Row, 3); P.SetRecord(Row); end;
            'fb': begin Row.SetRange(Id, 1, 3); P.SetTableView(Row); P.SetRecord(Row); end;
            'k2': begin Row.SetCurrentKey(Grp); P.SetTableView(Row); Log.Fill(Row, 2); P.SetRecord(Row); end;
            'r1f': begin Log.Fill(Row, 1); P.SetRecord(Row); Row.SetRange(Id, 1, 3); P.SetTableView(Row); end;
            'rf1': begin Row.SetRange(Id, 1, 3); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'rk2': begin Row.SetCurrentKey(Grp); Log.Fill(Row, 2); P.SetRecord(Row); end;
        end;
        for i := 1 to StrLen(Runs) do
            case CopyStr(Runs, i, 1) of
                'm': begin P.RunModal(); Log.Add('-'); end;
                'r': begin P.Run(); Log.Add('-'); end;
                'k': begin Clear(Row); Row.SetCurrentKey(Grp); P.SetTableView(Row); end;
            end;
    end;
    local procedure Static(FirstId: Integer; Move: Text; Given: Text; Runs: Text)
    var
        Row: Record "NRF HP Pos Row";
    begin
        Seed(FirstId, Move);
        case Given of
            'sf0': Row.SetRange(Id, 1, 3);
            'sf1': begin Row.SetRange(Id, 1, 3); Log.Fill(Row, 1); end;
            'sg3': begin Row.SetRange(Id, 1, 2); Log.Fill(Row, 3); end;
            'sk2': begin Row.SetCurrentKey(Grp); Log.Fill(Row, 2); end;
        end;
        if Runs = 'm' then
            Page.RunModal(Page::"NRF HP Pos ST", Row)
        else
            Page.Run(Page::"NRF HP Pos ST", Row);
        Log.Add('-');
    end;
    local procedure Check(Expected: Text)
    begin
        if Log.Get() <> Expected then
            Error('OBS %1', Log.Get());
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HP Pos ST")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HP Pos ST")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}
// S: a stored source; ST: SourceTableTemporary; TT: a temporary table. Then the first Id (0: with a row on the blank key), what
// OnOpenPage does (L: FindLast, F: FindFirst, N: no find), what the page is given, and the runs (m: RunModal, r: Run, k: SetTableView).
codeunit 65917 "NRF HP Pos TT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HP Pos Log";
    [Test]
    [HandlerFunctions('ModalH')]
    procedure TT1L_v_mm()
    begin
        Variable(1, 'L', 'v', 'mm');
        Check('open 0/0;left 3;shows 3;-;open 3/3;left 3;shows 3;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH,RunH')]
    procedure TT1L_g_mr()
    begin
        Variable(1, 'L', 'g', 'mr');
        Check('open 0/0;left 2;shows 2;-;open 2/2;left 2;shows 2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure TT1L_f1_mm()
    begin
        Variable(1, 'L', 'f1', 'mm');
        Check('open 1/0;left 3;shows 1;-;open 1/3;left 3;shows 1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure TT1L_r1f_rr()
    begin
        Variable(1, 'L', 'r1f', 'rr');
        Check('open 1/0;left 3;shows 3;-;open 0/0;left 3;shows 3;-;');
    end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HP Pos Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 3 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(FirstId: Integer; Move: Text; Given: Text; Runs: Text)
    var
        P: Page "NRF HP Pos TT";
        Row: Record "NRF HP Pos TRow";
        i: Integer;
    begin
        Seed(FirstId, Move);
        case Given of
            'v': P.SetTableView(Row);
            'g': begin Row.SetRange(Id, 1, 2); P.SetTableView(Row); end;
            'f1': begin Row.SetRange(Id, 1, 3); P.SetTableView(Row); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'r1f': begin Log.Fill(Row, 1); P.SetRecord(Row); Row.SetRange(Id, 1, 3); P.SetTableView(Row); end;
        end;
        for i := 1 to StrLen(Runs) do
            case CopyStr(Runs, i, 1) of
                'm': begin P.RunModal(); Log.Add('-'); end;
                'r': begin P.Run(); Log.Add('-'); end;
                'k': begin Clear(Row); Row.SetCurrentKey(Grp); P.SetTableView(Row); end;
            end;
    end;
    local procedure Static(FirstId: Integer; Move: Text; Given: Text; Runs: Text)
    var
        Row: Record "NRF HP Pos TRow";
    begin
        Seed(FirstId, Move);
        case Given of
        end;
        if Runs = 'm' then
            Page.RunModal(Page::"NRF HP Pos TT", Row)
        else
            Page.Run(Page::"NRF HP Pos TT", Row);
        Log.Add('-');
    end;
    local procedure Check(Expected: Text)
    begin
        if Log.Get() <> Expected then
            Error('OBS %1', Log.Get());
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HP Pos TT")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HP Pos TT")
    begin
        Log.Add('shows ' + P.IdCtl.Value());
    end;
}
