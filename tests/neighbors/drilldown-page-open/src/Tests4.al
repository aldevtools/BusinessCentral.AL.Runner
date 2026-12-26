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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_X2P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.X2P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_X3P()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.X3P.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_VarP()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.VarP.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_VarQ()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.VarQ.DrillDown();
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Last_ExpP()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.ExpP.DrillDown();
        Error(Log.Take());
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
        Error(Log.Take());
    end;

    [Test]
    [HandlerFunctions('HB')]
    procedure Last_BareN()
    var
        Card: TestPage "DS Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.BareN.DrillDown();
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
        Error(Log.Take());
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
