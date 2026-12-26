codeunit 78628 "DS Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "DP Log";

    local procedure Setup()
    var
        Hdr: Record "DS Hdr";
    begin
        FillDQDflt();
        FillDQBare();
        Hdr.DeleteAll();
        Hdr.Code := 'H1';
        Hdr.Grp := 'G1';
        Hdr.A1 := 'C1';
        Hdr.A2 := 'C1';
        Hdr.A3 := 'C1';
        Hdr.X1 := 'C1';
        Hdr.X2 := 'C1';
        Hdr.X3 := 'C1';
        Hdr.Pg := 'C1';
        Hdr.Cd := 'C1';
        Hdr.Ws := 'C1';
        Hdr.Insert();
        Log.Take();
    end;

    local procedure KeepRows(Count: Integer)
    var
        R: Record "DQ Dflt";
    begin
        R.SetFilter("No.", '>%1', Count);
        R.DeleteAll();
    end;

    local procedure FillDQDflt()
    var
        R: Record "DQ Dflt";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 4 do begin
            R."No." := I;
            R.Grp := 'G1';
            if I = 3 then
                R.Grp := 'G2';
            R.Kind := I mod 2;
            R.Amt := 100 - I;
            R.Insert();
        end;
    end;

    local procedure FillDQBare()
    var
        R: Record "DQ Bare";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 4 do begin
            R."No." := I;
            R.Grp := 'G1';
            if I = 3 then
                R.Grp := 'G2';
            R.Kind := I mod 2;
            R.Amt := 100 - I;
            R.Insert();
        end;
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_A1P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A1P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Last_A1Q()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A1Q.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1;E=NoNo tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_A2P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A2P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Last_A2T()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A2T.DrillDown();
        Log.Expect('trigger;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_A3P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A3P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_X1P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.X1P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Last_X2P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.X2P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Last_X3P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.X3P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Last_VarP()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.VarP.DrillDown();
        Log.Expect('');
    end;

    [Test]
    procedure Last_VarQ()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.VarQ.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Last_ExpP()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.ExpP.DrillDown();
        Log.Expect('');
    end;

    [Test]
    [HandlerFunctions('HB')]
    procedure Last_BareP()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.BareP.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    procedure Last_BareN()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.BareN.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure OnK()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnK.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: ''''];E=NoNo tf='''';row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure OnL()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnL.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G2];gcr=3;E=NoNo tf=G2;row=3;end=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure OnM()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnM.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: ''''];E=NoNo tf='''';row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure OnN()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnN.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: ''''];E=NoNo tf='''';row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure OnO()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnO.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G2];gcr=3;E=NoNo tf=G2;row=3;end=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure Rows0_Pg()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(0);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Pg.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;E=NoNo tf=;row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HK')]
    procedure Rows0_Cd()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(0);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Cd.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;E=NoNo tf=;row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HW')]
    procedure Rows0_Ws()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(0);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Ws.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=;gcr=0;gcr=0;E=YesYes tf=;row=0;end=0;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure Rows0_DfltN()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(0);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.DfltN.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];E=NoNo tf=G1;row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HW')]
    procedure Rows0_DfltW()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(0);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.DfltW.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=g0[Grp: G1];gcr=0;gcr=0;E=YesYes tf=G1;row=0;end=0;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure Rows1_Pg()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(1);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Pg.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1;E=NoNo tf=;row=1;end=1;');
    end;

    [Test]
    [HandlerFunctions('HK')]
    procedure Rows1_Cd()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(1);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Cd.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1;E=NoNo tf=;row=1;end=1;');
    end;

    [Test]
    [HandlerFunctions('HW')]
    procedure Rows1_Ws()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(1);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Ws.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=;gcr=1;E=YesYes tf=;row=1;gcr=0;next=0;end=0;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure Rows1_DfltN()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(1);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.DfltN.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;end=1;');
    end;

    [Test]
    [HandlerFunctions('HW')]
    procedure Rows1_DfltW()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        KeepRows(1);
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.DfltW.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=g0[Grp: G1];gcr=1;E=YesYes tf=G1;row=1;gcr=0;next=0;end=0;');
    end;

    [PageHandler]
    procedure HF(var P: TestPage "DQ Dflt List")
    var
        I: Integer;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()) + ' tf=' + P.Filter.GetFilter(Grp));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
    end;

    [PageHandler]
    procedure HV(var P: TestPage "DQ View List")
    var
        I: Integer;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()) + ' tf=' + P.Filter.GetFilter(Grp));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
    end;

    [PageHandler]
    procedure HP(var P: TestPage "DQ LPlus")
    var
        I: Integer;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()) + ' tf=' + P.Filter.GetFilter(Grp));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
    end;

    [PageHandler]
    procedure HK(var P: TestPage "DQ CardTgt")
    var
        I: Integer;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()) + ' tf=' + P.Filter.GetFilter(Grp));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
    end;

    [PageHandler]
    procedure HW(var P: TestPage "DQ Wsheet")
    var
        I: Integer;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()) + ' tf=' + P.Filter.GetFilter(Grp));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
    end;

    [PageHandler]
    procedure HB(var P: TestPage "DQ Bare List")
    var
        I: Integer;
    begin
        Log.Add('E=' + Format(P.Editable()) + Format(P.Amt.Editable()) + ' tf=' + P.Filter.GetFilter(Grp));
        Log.Add('row=' + P."No.".Value());
        while (I < 6) and P.Next() do begin
            I += 1;
            Log.Add('next=' + P."No.".Value());
        end;
        Log.Add('end=' + P."No.".Value());
    end;
}
