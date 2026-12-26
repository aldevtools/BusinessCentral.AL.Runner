codeunit 78625 "DP Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "DP Log";

    local procedure Setup()
    var
        Tgt: Record "DP Tgt";
        Hdr: Record "DP Hdr";
    begin
        Tgt.DeleteAll();
        Hdr.DeleteAll();
        Row(1, 'G1', 0, 10, DMY2Date(1, 1, 2025), 'z');
        Row(2, 'G1', 1, 20, DMY2Date(2, 1, 2025), 'y');
        Row(3, 'G2', 0, 30, DMY2Date(1, 1, 2025), 'x');
        Row(4, 'G1', 1, 5, DMY2Date(3, 1, 2025), 'w');
        Host('H1', 'G1');
        Host('H2', 'NONE');
        Host('H3', 'G1|G2');
        Host('H4', '');
        Log.Take();
    end;

    local procedure Row(No: Integer; Grp: Code[20]; Kind: Option; Amt: Decimal; Day: Date; Txt: Text[30])
    var
        Tgt: Record "DP Tgt";
    begin
        Tgt."No." := No;
        Tgt.Grp := Grp;
        Tgt.Kind := Kind;
        Tgt.Amt := Amt;
        Tgt.Day := Day;
        Tgt.Txt := Txt;
        Tgt.Insert();
    end;

    local procedure Host(HostCode: Code[10]; Grp: Code[20])
    var
        Hdr: Record "DP Hdr";
    begin
        Hdr.Code := HostCode;
        Hdr.Grp := Grp;
        Hdr."Grp Expr" := Grp;
        Hdr.Insert();
    end;

    [Test]
    procedure Plain_List()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.PlainPg.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Plain_LPlus()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.PlainLP.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Plain_WS()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.PlainWS.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Plain_NoPage()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.PlainNo.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HView')]
    procedure Cnt_Ctl()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntCtl.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B]g2[Amt: >1];gcr=4 g0[Grp: G1, Kind: B]g2[Amt: >1];E=NoNo;row=4;gcr=2 g0[Grp: G1, Kind: B]g2[Amt: >1];next=2;end=2;gcr=0 g0[Grp: G1, Kind: B]g2[Amt: >1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Cnt_No()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B];gcr=2 g0[Grp: G1, Kind: B];E=NoNo;row=2;gcr=4 g0[Grp: G1, Kind: B];next=4;end=4;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HLP')]
    procedure Cnt_LPlus()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntLP.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B];gcr=2 g0[Grp: G1, Kind: B];E=NoNo;row=2;gcr=4 g0[Grp: G1, Kind: B];next=4;end=4;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HWS')]
    procedure Cnt_WS()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntWS.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=g0[Grp: G1, Kind: B];gcr=2 g0[Grp: G1, Kind: B];E=YesYes;row=2;gcr=4 g0[Grp: G1, Kind: B];next=4;gcr=0 g0[Grp: G1, Kind: B];next=0;end=0;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure Cnt_Card()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntC.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B];gcr=2 g0[Grp: G1, Kind: B];E=NoNo;row=2;gcr=4 g0[Grp: G1, Kind: B];next=4;end=4;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HSet')]
    procedure Cnt_Set()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntSet.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B];gcr=2 g0[Grp: G1, Kind: B];E=NoNo;row=2;gcr=4 g0[Grp: G1, Kind: B];next=4;end=4;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HMove')]
    procedure Cnt_Move()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntMove.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B];gcr=4 g0[Grp: G1, Kind: B];E=NoNo;row=4;end=4;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HView')]
    procedure Cnt_Empty_Ctl()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H2');
        Log.Take();
        Card.CntCtl.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: NONE, Kind: B]g2[Amt: >1];E=NoNo;row=;end=;gcr=0 g0[Grp: NONE, Kind: B]g2[Amt: >1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Cnt_Empty_No()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H2');
        Log.Take();
        Card.CntNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: NONE, Kind: B];E=NoNo;row=;end=;gcr=0 g0[Grp: NONE, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Cnt_Special()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H3');
        Log.Take();
        Card.CntNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: ''G1|G2'', Kind: B];E=NoNo;row=;end=;gcr=0 g0[Grp: ''G1|G2'', Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Cnt_Blank()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H4');
        Log.Take();
        Card.CntNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: '''', Kind: B];E=NoNo;row=;end=;gcr=0 g0[Grp: '''', Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Sum_No()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.SumNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A|B];gcr=1 g0[Grp: G1, Kind: A|B];E=NoNo;row=1;gcr=2 g0[Grp: G1, Kind: A|B];next=2;gcr=4 g0[Grp: G1, Kind: A|B];next=4;end=4;gcr=0 g0[Grp: G1, Kind: A|B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HView')]
    procedure Sum_Ctl()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.SumCtl.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A|B]g2[Amt: >1];gcr=4 g0[Grp: G1, Kind: A|B]g2[Amt: >1];E=NoNo;row=4;gcr=2 g0[Grp: G1, Kind: A|B]g2[Amt: >1];next=2;gcr=1 g0[Grp: G1, Kind: A|B]g2[Amt: >1];next=1;end=1;gcr=0 g0[Grp: G1, Kind: A|B]g2[Amt: >1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Ex_No()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.ExNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1 g0[Grp: G1];E=NoNo;row=1;gcr=2 g0[Grp: G1];next=2;gcr=4 g0[Grp: G1];next=4;end=4;gcr=0 g0[Grp: G1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Lk_No()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.LkNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1 g0[Grp: G1];E=NoNo;row=1;gcr=2 g0[Grp: G1];next=2;gcr=4 g0[Grp: G1];next=4;end=4;gcr=0 g0[Grp: G1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Mn_Unset()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.MnNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1 g0[Grp: G1];E=NoNo;row=1;gcr=2 g0[Grp: G1];next=2;gcr=4 g0[Grp: G1];next=4;end=4;gcr=0 g0[Grp: G1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Mn_Set()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Card.Filter.SetFilter("Date Filter", Format(DMY2Date(2, 1, 2025)) + '..' + Format(DMY2Date(3, 1, 2025)));
        Card.GoToKey('H1');
        Log.Take();
        Card.MnNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Day: 01/02/25..01/03/25];gcr=2 g0[Grp: G1, Day: 01/02/25..01/03/25];E=NoNo;row=2;gcr=4 g0[Grp: G1, Day: 01/02/25..01/03/25];next=4;end=4;gcr=0 g0[Grp: G1, Day: 01/02/25..01/03/25];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Mx_Unset()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.MxNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1 g0[Grp: G1];E=NoNo;row=1;gcr=2 g0[Grp: G1];next=2;gcr=4 g0[Grp: G1];next=4;end=4;gcr=0 g0[Grp: G1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Mx_Set()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Card.Filter.SetFilter("Date Filter", Format(DMY2Date(1, 1, 2025)) + '..' + Format(DMY2Date(2, 1, 2025)));
        Card.GoToKey('H1');
        Log.Take();
        Card.MxNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Day: ..01/02/25];gcr=1 g0[Grp: G1, Day: ..01/02/25];E=NoNo;row=1;gcr=2 g0[Grp: G1, Day: ..01/02/25];next=2;end=2;gcr=0 g0[Grp: G1, Day: ..01/02/25];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Avg_Expr()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.AvgNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1 g0[Grp: G1];E=NoNo;row=1;gcr=2 g0[Grp: G1];next=2;gcr=4 g0[Grp: G1];next=4;end=4;gcr=0 g0[Grp: G1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Avg_ExprBlank()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H4');
        Log.Take();
        Card.AvgNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1 ;E=NoNo;row=1;gcr=2 ;next=2;gcr=3 ;next=3;gcr=4 ;next=4;end=4;gcr=0 ;new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure CntFF_Unset()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntFFNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1 ;E=NoNo;row=1;gcr=2 ;next=2;gcr=3 ;next=3;gcr=4 ;next=4;end=4;gcr=0 ;new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure CntFF_Set()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Card.Filter.SetFilter("Grp Filter", 'G2');
        Card.GoToKey('H1');
        Log.Take();
        Card.CntFFNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G2];gcr=3 g0[Grp: G2];E=NoNo;row=3;end=3;gcr=0 g0[Grp: G2];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure All_No()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.AllNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1 ;E=NoNo;row=1;gcr=2 ;next=2;gcr=3 ;next=3;gcr=4 ;next=4;end=4;gcr=0 ;new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HView')]
    procedure All_Ctl()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.AllCtl.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Amt: >1];gcr=4 g2[Amt: >1];E=NoNo;row=4;gcr=3 g2[Amt: >1];next=3;gcr=2 g2[Amt: >1];next=2;gcr=1 g2[Amt: >1];next=1;end=1;gcr=0 g2[Amt: >1];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Ext_No()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.ExtNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Amt: >7];gcr=1 g0[Grp: G1, Amt: >7];E=NoNo;row=1;gcr=2 g0[Grp: G1, Amt: >7];next=2;end=2;gcr=0 g0[Grp: G1, Amt: >7];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HDflt')]
    procedure Cue_Run()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.Cues.CueCnt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B];gcr=2 g0[Grp: G1, Kind: B];E=NoNo;row=2;gcr=4 g0[Grp: G1, Kind: B];next=4;end=4;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [Test]
    [HandlerFunctions('HView')]
    procedure Cue_Ctl()
    var
        Card: TestPage "DP Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.Cues.CueCtl.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A|B]g2[Amt: >1];gcr=4 g0[Grp: G1, Kind: A|B]g2[Amt: >1];E=NoNo;row=4;gcr=2 g0[Grp: G1, Kind: A|B]g2[Amt: >1];next=2;gcr=1 g0[Grp: G1, Kind: A|B]g2[Amt: >1];next=1;end=1;gcr=0 g0[Grp: G1, Kind: A|B]g2[Amt: >1];new=Yes ;');
    end;

    [Test]
    procedure Cue_Trap()
    var
        Card: TestPage "DP Card";
        L: TestPage "DP Dflt List";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        L.Trap();
        Card.Cues.CueCnt.DrillDown();
        Walk_Dflt(L);
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: B];gcr=2 g0[Grp: G1, Kind: B];E=NoNo;row=2;gcr=4 g0[Grp: G1, Kind: B];next=4;end=4;gcr=0 g0[Grp: G1, Kind: B];new=Yes ;');
    end;

    [PageHandler]
    procedure HDflt(var P: TestPage "DP Dflt List")
    begin
        Walk_Dflt(P);
    end;

    local procedure Walk_Dflt(var P: TestPage "DP Dflt List")
    var
        I: Integer;
        Ok: Boolean;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
        ClearLastError();
        Ok := TryNew_Dflt(P);
        Log.Add('new=' + Format(Ok) + ' ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryNew_Dflt(var P: TestPage "DP Dflt List")
    begin
        P.New();
    end;

    [PageHandler]
    procedure HView(var P: TestPage "DP View List")
    begin
        Walk_View(P);
    end;

    local procedure Walk_View(var P: TestPage "DP View List")
    var
        I: Integer;
        Ok: Boolean;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
        ClearLastError();
        Ok := TryNew_View(P);
        Log.Add('new=' + Format(Ok) + ' ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryNew_View(var P: TestPage "DP View List")
    begin
        P.New();
    end;

    [PageHandler]
    procedure HLP(var P: TestPage "DP LPlus")
    begin
        Walk_LP(P);
    end;

    local procedure Walk_LP(var P: TestPage "DP LPlus")
    var
        I: Integer;
        Ok: Boolean;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
        ClearLastError();
        Ok := TryNew_LP(P);
        Log.Add('new=' + Format(Ok) + ' ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryNew_LP(var P: TestPage "DP LPlus")
    begin
        P.New();
    end;

    [PageHandler]
    procedure HWS(var P: TestPage "DP Wsheet")
    begin
        Walk_WS(P);
    end;

    local procedure Walk_WS(var P: TestPage "DP Wsheet")
    var
        I: Integer;
        Ok: Boolean;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
        ClearLastError();
        Ok := TryNew_WS(P);
        Log.Add('new=' + Format(Ok) + ' ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryNew_WS(var P: TestPage "DP Wsheet")
    begin
        P.New();
    end;

    [PageHandler]
    procedure HC(var P: TestPage "DP CardTgt")
    begin
        Walk_C(P);
    end;

    local procedure Walk_C(var P: TestPage "DP CardTgt")
    var
        I: Integer;
        Ok: Boolean;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
        ClearLastError();
        Ok := TryNew_C(P);
        Log.Add('new=' + Format(Ok) + ' ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryNew_C(var P: TestPage "DP CardTgt")
    begin
        P.New();
    end;

    [PageHandler]
    procedure HSet(var P: TestPage "DP Set List")
    begin
        Walk_Set(P);
    end;

    local procedure Walk_Set(var P: TestPage "DP Set List")
    var
        I: Integer;
        Ok: Boolean;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
        ClearLastError();
        Ok := TryNew_Set(P);
        Log.Add('new=' + Format(Ok) + ' ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryNew_Set(var P: TestPage "DP Set List")
    begin
        P.New();
    end;

    [PageHandler]
    procedure HMove(var P: TestPage "DP Move List")
    begin
        Walk_Move(P);
    end;

    local procedure Walk_Move(var P: TestPage "DP Move List")
    var
        I: Integer;
        Ok: Boolean;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
        ClearLastError();
        Ok := TryNew_Move(P);
        Log.Add('new=' + Format(Ok) + ' ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryNew_Move(var P: TestPage "DP Move List")
    begin
        P.New();
    end;

    [ModalPageHandler]
    procedure MView(var P: TestPage "DP View List")
    begin
        Walk_View(P);
    end;

    [ModalPageHandler]
    procedure MLP(var P: TestPage "DP LPlus")
    begin
        Walk_LP(P);
    end;

    [ModalPageHandler]
    procedure MWS(var P: TestPage "DP Wsheet")
    begin
        Walk_WS(P);
    end;
}
