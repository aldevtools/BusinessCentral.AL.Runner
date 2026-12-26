codeunit 78627 "DR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "DP Log";

    local procedure Setup()
    var
        Hdr: Record "DR Hdr";
    begin
        FillDQDflt();
        FillDQBare();
        FillDRRel();
        Hdr.DeleteAll();
        Hdr.Code := 'H1';
        Hdr.Grp := 'G1';
        Hdr.A1 := 'C1';
        Hdr.A2 := 'C1';
        Hdr.A3 := 'C1';
        Hdr.A4 := 'C1';
        Hdr.A5 := 'C1';
        Hdr.A6 := 'C1';
        Hdr.A7 := 'C1';
        Hdr.X1 := 'C1';
        Hdr.Y1 := 'C1';
        Hdr.Y2 := 'C1';
        Hdr.Y3 := 'C1';
        Hdr.Y4 := 'C1';
        Hdr.R1 := 2;
        Hdr.R2 := 2;
        Hdr.R3 := 2;
        Hdr.R4 := 2;
        Hdr.R5 := 2;
        Hdr.Insert();
        Log.Take();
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

    local procedure FillDRRel()
    var
        R: Record "DR Rel";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 4 do begin
            R."No." := I;
            R.Grp := 'G1';
            if I = 3 then
                R.Grp := 'G2';
            R.Amt := 100 - I;
            R.Insert();
        end;
    end;

    [Test]
    procedure Two_A1P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A1P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A1N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A1N.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A2N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A2N.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A2P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A2P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Two_A3P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A3P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A3L()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A3L.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A4P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A4P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A5P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A5P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A6P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A6P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A6O()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A6O.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_A7N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.A7N.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_X1N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.X1N.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R1P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R1P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Two_R2P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.R2P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_R2N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.R2N.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_R3N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.R3N.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R3P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R3P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R4P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R4P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Two_R5P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.R5P.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Two_R5L()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.R5L.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_X1P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.X1P.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Two_A4T()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A4T.DrillDown();
        Log.Expect('trigger;');
    end;

    [Test]
    procedure Two_A7T()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A7T.DrillDown();
        Log.Expect('trigger;');
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Type_Y1()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Y1.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1;E=NoNo tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HN')]
    procedure Type_Y2()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Y2.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=;gcr=1;E=YesYes tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HS')]
    procedure Type_Y3()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Y3.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=;gcr=1;E=YesYes tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure Type_Y4()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.Y4.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=;gcr=1;E=YesYes tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Type_CntD()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntD.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HN')]
    procedure Type_CntN()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntN.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=g0[Grp: G1];gcr=1;E=YesYes tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HS')]
    procedure Type_CntS()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntS.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=g0[Grp: G1];gcr=1;E=YesYes tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure Type_CntC()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntC.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=g0[Grp: G1];gcr=1;E=YesYes tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure Rel_Cnt()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntRelN.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Rel_Cnt_Ctl()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntRelP.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1]g2[Kind: A];gcr=4;E=NoNo tf=G1;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure Rel_Lk()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.LkRelN.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Rel_Lk_Ctl()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.LkRelP.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1]g2[Kind: A];gcr=4;E=NoNo tf=G1;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure Rel_Lk_View()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.LkRelN.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure On_Shown()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnG.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G2];gcr=3;E=NoNo tf=G2;row=3;end=3;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure On_Hidden()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnH.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: ''''];E=NoNo tf='''';row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HF')]
    procedure On_Shown_View()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.OnG.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G2];gcr=3;E=NoNo tf=G2;row=3;end=3;');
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
    procedure HD(var P: TestPage "DR Doc")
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
    procedure HN(var P: TestPage "DR Nav")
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
    procedure HS(var P: TestPage "DR Std")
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
    procedure HC(var P: TestPage "DR Conf")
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
    procedure HR(var P: TestPage "DR Rel List")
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
