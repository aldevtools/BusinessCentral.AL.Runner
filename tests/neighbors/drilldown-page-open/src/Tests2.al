codeunit 78626 "DQ Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "DP Log";

    local procedure Setup()
    var
        Hdr: Record "DQ Hdr";
    begin
        FillDflt();
        FillLkOnly();
        FillBare();
        Hdr.DeleteAll();
        Hdr.Code := 'H0';
        Hdr.Insert();
        Hdr.Code := 'H1';
        Hdr.Grp := 'G1';
        Hdr.CV := 'C1';
        Hdr.IV := 5;
        Hdr.TV := 'T1';
        Hdr.NV := 2.5;
        Hdr.BV := true;
        Hdr.OV := Hdr.OV::One;
        Hdr.DV := DMY2Date(1, 1, 2025);
        Hdr.RV := 2;
        Hdr.GV := '{11111111-1111-1111-1111-111111111111}';
        Hdr.Insert();
        Log.Take();
    end;

    local procedure FillDflt()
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

    local procedure FillLkOnly()
    var
        R: Record "DQ LkOnly";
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

    local procedure FillBare()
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
    procedure Pl_Cod_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Cod_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Int_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Int_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Txt_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PTxt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Txt_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PTxt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Dec_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PDec.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Dec_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PDec.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Boo_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PBoo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Boo_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PBoo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Opt_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.POpt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Opt_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.POpt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Dat_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PDat.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Dat_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PDat.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Pl_Rel_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.PRel.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Pl_Rel_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        asserterror Card.PRel.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Gui_Edit_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PGui.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Gui_Edit_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PGui.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Cod_View_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Cod_View_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H0');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Int_View_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Int_View_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H0');
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Pl_Rel_View_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.PRel.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Pl_Rel_View_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H0');
        Log.Take();
        asserterror Card.PRel.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Boo_View_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.PBoo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Boo_View_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H0');
        Log.Take();
        Card.PBoo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Cod_Run_Set()
    var
        Hdr: Record "DQ Hdr";
        Card: TestPage "DQ Card";
    begin
        Setup();
        Hdr.Get('H1');
        Card.Trap();
        Page.Run(Page::"DQ Card", Hdr);
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Cod_Run_Blank()
    var
        Hdr: Record "DQ Hdr";
        Card: TestPage "DQ Card";
    begin
        Setup();
        Hdr.Get('H0');
        Card.Trap();
        Page.Run(Page::"DQ Card", Hdr);
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Int_Run_Set()
    var
        Hdr: Record "DQ Hdr";
        Card: TestPage "DQ Card";
    begin
        Setup();
        Hdr.Get('H1');
        Card.Trap();
        Page.Run(Page::"DQ Card", Hdr);
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_Int_Run_Blank()
    var
        Hdr: Record "DQ Hdr";
        Card: TestPage "DQ Card";
    begin
        Setup();
        Hdr.Get('H0');
        Card.Trap();
        Page.Run(Page::"DQ Card", Hdr);
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HP')]
    procedure Pl_LPlus()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodLP.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1;E=NoNo tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HW')]
    procedure Pl_WS()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodWS.DrillDown();
        Log.Expect('open cur=0 cped=Yes look=No f=;gcr=1;E=YesYes tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;gcr=0;next=0;end=0;');
    end;

    [Test]
    [HandlerFunctions('HC')]
    procedure Pl_Card()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodC.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;gcr=1;E=NoNo tf=;row=1;gcr=2;next=2;gcr=3;next=3;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HT')]
    procedure Pl_Temp()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodT.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=;E=NoNo tf=;row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_NotEditable_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodNE.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_NotEditable_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PCodNE.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_NotEditable_View()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodNE.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_IntNotEditable_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PIntNE.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_IntNotEditable_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PIntNE.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_DrillDownTrue_Set()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodOn.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_DrillDownTrue_Blank()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PCodOn.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Pl_DrillDownTrue_View()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCodOn.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    procedure Fl_LkOnlyTable()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.CntLkNo.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    procedure Fl_BareTable()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.CntBareNo.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HB')]
    procedure Fl_BareTable_Ctl()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntBareCtl.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Fl_OnFlowField()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntOnFFNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: ''''];E=NoNo tf='''';row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HB')]
    procedure Fl_OtherTablePage()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntOther.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];gcr=1;E=NoNo tf=G1;row=1;gcr=2;next=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HT')]
    procedure Fl_TempPage()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.CntTemp.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1];E=NoNo tf=G1;row=;end=;');
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Fl_NegSum()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.NegNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A];gcr=2;E=NoNo tf=G1;row=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    procedure Fl_DrillDownFalse()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        asserterror Card.CntOff.DrillDown();
        if GetLastErrorText() <> 'The NavDrilldownAction method is not supported.' then
            Error('got: ' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Fl_NegSum_Run()
    var
        Hdr: Record "DQ Hdr";
        Card: TestPage "DQ Card";
    begin
        Setup();
        Hdr.Get('H1');
        Card.Trap();
        Page.Run(Page::"DQ Card", Hdr);
        Log.Take();
        Card.NegNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A];gcr=2;E=NoNo tf=G1;row=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Fl_NegSum_View()
    var
        Card: TestPage "DQ Card";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.NegNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A];gcr=2;E=NoNo tf=G1;row=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Li_Cod_Edit_Set()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Li_Cod_Edit_Blank()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H0');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Li_Int_Edit_Set()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Li_Flow_Edit()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenEdit();
        Card.GoToKey('H1');
        Log.Take();
        Card.NegNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A];gcr=2;E=NoNo tf=G1;row=2;gcr=4;next=4;end=4;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Li_Cod_View_Set()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Li_Cod_View_Blank()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H0');
        Log.Take();
        Card.PCod.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HV')]
    procedure Li_Int_View_Set()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.PInt.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g2[Kind: A];gcr=4;E=NoNo tf=;row=4;gcr=2;next=2;end=2;');
    end;

    [Test]
    [HandlerFunctions('HD')]
    procedure Li_Flow_View()
    var
        Card: TestPage "DQ Host List";
    begin
        Setup();
        Card.OpenView();
        Card.GoToKey('H1');
        Log.Take();
        Card.NegNo.DrillDown();
        Log.Expect('open cur=0 cped=No look=No f=g0[Grp: G1, Kind: A];gcr=2;E=NoNo tf=G1;row=2;gcr=4;next=4;end=4;');
    end;

    [PageHandler]
    procedure HD(var P: TestPage "DQ Dflt List")
    begin
        Walk_D(P);
    end;

    local procedure Walk_D(var P: TestPage "DQ Dflt List")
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
    begin
        Walk_V(P);
    end;

    [ModalPageHandler]
    procedure MV(var P: TestPage "DQ View List")
    begin
        Walk_V(P);
    end;

    local procedure Walk_V(var P: TestPage "DQ View List")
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
    begin
        Walk_P(P);
    end;

    [ModalPageHandler]
    procedure MP(var P: TestPage "DQ LPlus")
    begin
        Walk_P(P);
    end;

    local procedure Walk_P(var P: TestPage "DQ LPlus")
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
    begin
        Walk_W(P);
    end;

    [ModalPageHandler]
    procedure MW(var P: TestPage "DQ Wsheet")
    begin
        Walk_W(P);
    end;

    local procedure Walk_W(var P: TestPage "DQ Wsheet")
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
    procedure HC(var P: TestPage "DQ CardTgt")
    begin
        Walk_C(P);
    end;

    local procedure Walk_C(var P: TestPage "DQ CardTgt")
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
    procedure HL(var P: TestPage "DQ LkOnly List")
    begin
        Walk_L(P);
    end;

    local procedure Walk_L(var P: TestPage "DQ LkOnly List")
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
    begin
        Walk_B(P);
    end;

    local procedure Walk_B(var P: TestPage "DQ Bare List")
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
    procedure HT(var P: TestPage "DQ Temp List")
    begin
        Walk_T(P);
    end;

    local procedure Walk_T(var P: TestPage "DQ Temp List")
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
