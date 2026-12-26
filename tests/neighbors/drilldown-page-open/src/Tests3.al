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
    [HandlerFunctions('HV')]
    procedure Two_A1P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A1P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A1N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A1N.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A2N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A2N.DrillDown();
        Error(Log.Take());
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
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A3P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A3P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A3L()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A3L.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A4P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A4P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A5P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A5P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A6P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A6P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A6O()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A6O.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_A7N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.A7N.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_X1N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.X1N.DrillDown();
        Error(Log.Take());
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
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R2P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R2P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R2N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R2N.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R3N()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R3N.DrillDown();
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R5P()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R5P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Two_R5L()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.R5L.DrillDown();
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HF,HR')]
    procedure Rel_Cnt()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntRelN.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV,HR')]
    procedure Rel_Cnt_Ctl()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntRelP.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HF,HR')]
    procedure Rel_Lk()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.LkRelN.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV,HR')]
    procedure Rel_Lk_Ctl()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.LkRelP.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HF,HR')]
    procedure Rel_Lk_View()
    var
        Card: TestPage "DR Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.LkRelN.DrillDown();
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
