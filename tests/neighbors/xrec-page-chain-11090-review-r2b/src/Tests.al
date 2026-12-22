codeunit 52210 "NS11105 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NS11105 Log";

    local procedure Start()
    var
        Loc: Record Location;
        Own: Record "NS11105 Own";
    begin
        Loc.SetFilter(Code, 'XPC*');
        Loc.DeleteAll(false);
        Loc.Init();
        Loc.Code := 'XPC8';
        Loc.Name := 'ZZ';
        Loc.Insert(false);
        Loc.Code := 'XPC9';
        Loc.Name := 'AA';
        Loc.Insert(false);
        Own.DeleteAll(false);
        Own.Init();
        Own.Code := 'XPC8';
        Own.Name := 'ZZ';
        Own.Insert(false);
        Own.Code := 'XPC9';
        Own.Name := 'AA';
        Own.Insert(false);
        Log.Reset();
    end;

    local procedure Done(Expected: Text)
    var
        Loc: Record Location;
        Own: Record "NS11105 Own";
        T: Text;
        Got: Text;
    begin
        Loc.SetFilter(Code, 'XPC*');
        if Loc.FindSet() then
            repeat
                T += Loc.Code + '/' + Loc.Name + ';';
            until Loc.Next() = 0;
        T += ' OWN ';
        if Own.FindSet() then
            repeat
                T += Own.Code + '/' + Own.Name + '/' + Format(Own.Chain) + ';';
            until Own.Next() = 0;
        Got := StrSubstNo('OBS %1 STORED %2', Log.Dump(), T);
        if Got <> Expected then
            Error('got %1, BC 28.5 gave %2', Got, Expected);
    end;

    local procedure OwnIns(Mode: Text)
    var
        R: Record "NS11105 Own";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Init(); R.Code := 'XPC1'; R.Name := 'CALLER';
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Insert(true);
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure OwnMod(Mode: Text)
    var
        R: Record "NS11105 Own";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Name := 'M'; R.Modify(true);
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure OwnDel(Mode: Text)
    var
        R: Record "NS11105 Own";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Delete(true);
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure OwnRen(Mode: Text)
    var
        R: Record "NS11105 Own";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Rename('XPC7');
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure OwnVal(Mode: Text)
    var
        R: Record "NS11105 Own";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Validate(Chain, 1);
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure OwnProc(Mode: Text)
    var
        R: Record "NS11105 Own";
        C: Record "NS11105 Own";
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.ProcDump();
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure LocIns(Mode: Text)
    var
        R: Record Location;
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Init(); R.Code := 'XPC1'; R.Name := 'CALLER';
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Insert(true);
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure LocMod(Mode: Text)
    var
        R: Record Location;
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Name := 'M'; R.Modify(true);
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure LocDel(Mode: Text)
    var
        R: Record Location;
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Delete(true);
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure LocRen(Mode: Text)
    var
        R: Record Location;
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Rename('XPC7');
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure LocProc(Mode: Text)
    var
        R: Record Location;
        C: Record Location;
        S: Text;
        G2: Text;
        F: Text;
    begin
        Start();
        R.Get('XPC8');
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.ProcDumpE();
        S := 'T';
        C.Copy(R); C.FilterGroup(2); G2 := C.GetFilters(); C.FilterGroup(10); C.SetFilter(Code, 'XPC*'); F := ''; if C.Find('-') then F := C.Code;
        S += ' r{' + R.Code + '/' + R.Name + '|' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.Ascending()) + '|' + Format(R.FilterGroup()) + '|' + Format(R.HasFilter()) + '|' + Format(R.MarkedOnly()) + Format(R.Mark()) + '|' + R.GetPosition() + '|' + G2 + '|' + Format(C.Count()) + F + '}';
        Log.Add(S);
    end;

    local procedure PageNew(Mode: Text)
    var
        P: TestPage "NS11105 Own Card";
    begin
        Start();
        Log.SetMode(Mode);
        P.OpenNew();
        P.Code.SetValue('XPC1');
        P.Name.SetValue('N');
        P.Close();
    end;

    local procedure PageMod(Mode: Text)
    var
        P: TestPage "NS11105 Own Card";
    begin
        Start();
        Log.SetMode(Mode);
        P.OpenEdit();
        P.GoToKey('XPC8');
        P.Name.SetValue('M');
        P.Close();
    end;

    [Test]
    procedure OwnIns_none_none()
    begin
        OwnIns('none:none');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CAL' +
            'LER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_SBI_rset()
    begin
        OwnIns('SBI:rset');
        Done('OBS SBI r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|' +
            'Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC' +
            '8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_SBI_rkey()
    begin
        OwnIns('SBI:rkey');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XP' +
            'C1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CAL' +
            'LER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_rset()
    begin
        OwnIns('TI:rset');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)' +
            '||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONS' +
            'T(XPC1)||0} ## T r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XP' +
            'C9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_rkey()
    begin
        OwnIns('TI:rkey');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XP' +
            'C1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CAL' +
            'LER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_rfg2()
    begin
        OwnIns('TI:rfg2');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ' +
            'r{XPC1/CALLER|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## SAI r{XPC1/CALLER|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## ' +
            'T r{XPC1/CALLER|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_rmark()
    begin
        OwnIns('TI:rmark');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST' +
            '(XPC1)|Marked: Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## SAI r{XPC1/CALLER|Marked: Yes, Na' +
            'me 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## T r{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marke' +
            'd: Yes|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_rreset()
    begin
        OwnIns('TI:rreset');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} r{XPC1/CALL' +
            'ER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SAI r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## T r{XPC1/CALLER||Code|Yes|0|No|No' +
            'No|Code=CONST(XPC1)||3XPC1} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_xset()
    begin
        OwnIns('TI:xset');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)' +
            '||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONS' +
            'T(XPC1)||0} ## T r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XP' +
            'C9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_xkey()
    begin
        OwnIns('TI:xkey');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XP' +
            'C1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CAL' +
            'LER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_xfg2()
    begin
        OwnIns('TI:xfg2');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ' +
            'r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## SAI r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## ' +
            'T r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_xmark()
    begin
        OwnIns('TI:xmark');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{X' +
            'PC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## T r{XPC1/' +
            'CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_xreset()
    begin
        OwnIns('TI:xreset');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} r{XPC1/CALL' +
            'ER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SAI r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## T r{XPC1/CALLER||Code|Yes|0|No|No' +
            'No|Code=CONST(XPC1)||3XPC1} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_xdesc()
    begin
        OwnIns('TI:xdesc');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC' +
            '1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER' +
            '|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_TI_byval()
    begin
        OwnIns('TI:byval');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## BV in x[XPC1/CALLER||Code] r[XPC1/CALLER||Code] ## BV out x[Name: BV|Code' +
            '] r[Name: BW|Name] ## TI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC' +
            '1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0}' +
            ' ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_SAI_rset()
    begin
        OwnIns('SAI:rset');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r' +
            '{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnIns_SAI_rkey()
    begin
        OwnIns('SAI:rkey');
        Done('OBS SBI r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## TI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SAI r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CAL' +
            'LER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/CALLER/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_none_none()
    begin
        OwnMod('none:none');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_SBM_rset()
    begin
        OwnMod('SBM:rset');
        Done('OBS SBM x{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' TM x{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM' +
            ' x{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XP' +
            'C8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_SBM_xset()
    begin
        OwnMod('SBM:xset');
        Done('OBS SBM x{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' TM x{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM' +
            ' x{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XP' +
            'C8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_SBM_xkey()
    begin
        OwnMod('SBM:xkey');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_SBM_xfg2()
    begin
        OwnMod('SBM:xfg2');
        Done('OBS SBM x{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## TM x{XPC8' +
            '/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## SAM x{XPC8/M|Name: Q|Co' +
            'de|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/M|Name: Q|Code|Yes|2|Yes|No' +
            'No|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_SBM_xreset()
    begin
        OwnMod('SBM:xreset');
        Done('OBS SBM x{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/M||Code|Yes|0|No|NoNo' +
            '|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAM x{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M|' +
            '|Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/' +
            'AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_rset()
    begin
        OwnMod('TM:rset');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name:' +
            ' R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name: R,' +
            ' Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: R, Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_rkey()
    begin
        OwnMod('TM:rkey');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_rfg2()
    begin
        OwnMod('TM:rfg2');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name:' +
            ' R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} r{XPC8/M|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ## SAM x{XPC8/M|Name: R|Code|Yes|2' +
            '|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} r{XPC8/M|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ## T r{XPC8/M|Name: R|Code|Yes|2|Yes|NoNo|Code=' +
            'CONST(XPC8)|Name: R|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_rmark()
    begin
        OwnMod('TM:rmark');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Marke' +
            'd: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|Marked: Yes|0} r{XPC8/M|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|Marke' +
            'd: Yes|0} ## SAM x{XPC8/M|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|Marked: Yes|0} r{XPC8/M|Marked: Yes, Name 2: CF|Code|Yes|0|Ye' +
            's|YesYes|Code=CONST(XPC8)|Marked: Yes|0} ## T r{XPC8/M|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|Marked: Yes|0} ##  STORED XPC8/Z' +
            'Z;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_rreset()
    begin
        OwnMod('TM:rreset');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M||Code' +
            '|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAM x{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2X' +
            'PC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN ' +
            'XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_xset()
    begin
        OwnMod('TM:xset');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name:' +
            ' Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name: Q,' +
            ' Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: Q, Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_xkey()
    begin
        OwnMod('TM:xkey');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_xfg2()
    begin
        OwnMod('TM:xfg2');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name:' +
            ' Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## SAM x{XPC8/M|Name: Q|Code|Yes|2' +
            '|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=' +
            'CONST(XPC8)|Name: Q|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_xmark()
    begin
        OwnMod('TM:xmark');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name 2: CF|Code|Yes|0|Ye' +
            's|NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XP' +
            'C8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_xreset()
    begin
        OwnMod('TM:xreset');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M||Code' +
            '|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAM x{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2X' +
            'PC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN ' +
            'XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_xdesc()
    begin
        OwnMod('TM:xdesc');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name 2: CF|Code|No|0|Yes|NoN' +
            'o|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            '  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_TM_byval()
    begin
        OwnMod('TM:byval');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## BV in x[XPC8/M||C' +
            'ode] r[XPC8/M||Code] ## BV out x[Name: BV|Code] r[Name: BW|Name] ## TM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: C' +
            'F|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo' +
            '|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_SAM_rset()
    begin
        OwnMod('SAM:rset');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name: R, Name 2: CF|Code|Y' +
            'es|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|' +
            'Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnMod_SAM_xset()
    begin
        OwnMod('SAM:xset');
        Done('OBS SBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/M|Name: Q, Name 2: CF|Code|Y' +
            'es|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|' +
            'Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_none_none()
    begin
        OwnDel('none:none');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_SBD_rset()
    begin
        OwnDel('SBD:rset');
        Done('OBS SBD r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8' +
            ')||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)' +
            '||0} ## T r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_SBD_rkey()
    begin
        OwnDel('SBD:rkey');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_rset()
    begin
        OwnDel('TD:rset');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{X' +
            'PC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T' +
            ' r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_rkey()
    begin
        OwnDel('TD:rkey');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_rfg2()
    begin
        OwnDel('TD:rfg2');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} r{XPC8/Z' +
            'Z|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ## SAD r{XPC8/ZZ|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ## T r{XPC8/ZZ|Name' +
            ': R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_rmark()
    begin
        OwnDel('TD:rmark');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|M' +
            'arked: Yes|0} r{XPC8/ZZ|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|Marked: Yes|0} ## SAD r{XPC8/ZZ|Marked: Yes, Name 2: CF|Code|Ye' +
            's|0|Yes|YesYes|Code=CONST(XPC8)|Marked: Yes|0} ## T r{XPC8/ZZ|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|Marked: Yes|0} ##  STORED' +
            ' XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_rreset()
    begin
        OwnDel('TD:rreset');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes' +
            '|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAD r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)|' +
            '|1XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_xset()
    begin
        OwnDel('TD:xset');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{X' +
            'PC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T' +
            ' r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_xkey()
    begin
        OwnDel('TD:xkey');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_xfg2()
    begin
        OwnDel('TD:xfg2');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/Z' +
            'Z|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## SAD r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/ZZ|Name' +
            ': Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_xmark()
    begin
        OwnDel('TD:xmark');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/ZZ|N' +
            'ame 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Co' +
            'de|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_xreset()
    begin
        OwnDel('TD:xreset');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes' +
            '|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAD r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)|' +
            '|1XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_TD_xdesc()
    begin
        OwnDel('TD:xdesc');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Nam' +
            'e 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|No|' +
            '0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_SAD_rset()
    begin
        OwnDel('SAD:rset');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: R' +
            ', Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnDel_SAD_rkey()
    begin
        OwnDel('SAD:rkey');
        Done('OBS SBD r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAD r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_none_none()
    begin
        OwnRen('none:none');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_SBR_rset()
    begin
        OwnRen('SBR:rset');
        Done('OBS SBR x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ' +
            '## TR x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##' +
            ' SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2' +
            ': CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_SBR_xset()
    begin
        OwnRen('SBR:xset');
        Done('OBS SBR x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ' +
            '## TR x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##' +
            ' SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2' +
            ': CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_SBR_xkey()
    begin
        OwnRen('SBR:xkey');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_rset()
    begin
        OwnRen('TR:rset');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Nam' +
            'e 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_rkey()
    begin
        OwnRen('TR:rkey');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_rfg2()
    begin
        OwnRen('TR:rfg2');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} r{XPC7/ZZ|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC7)|Name: R|0} ## SAR x{XPC8/ZZ|Name 2: CF|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Cod' +
            'e=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_rmark()
    begin
        OwnRen('TR:rmark');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Ma' +
            'rked: Yes, Name 2: CF|Code|Yes|0|Yes|YesNo|Code=CONST(XPC8)|Marked: Yes|0} r{XPC7/ZZ|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC7)|Ma' +
            'rked: Yes|0} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r' +
            '{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_rreset()
    begin
        OwnRen('TR:rreset');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ||C' +
            'ode|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC7/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC7)||2XPC8} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code' +
            '=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  ' +
            'STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_xset()
    begin
        OwnRen('TR:xset');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Nam' +
            'e 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_xkey()
    begin
        OwnRen('TR:xkey');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_xfg2()
    begin
        OwnRen('TR:xfg2');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC7/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC7)|Name: Q|0} ## SAR x{XPC8/ZZ|Name 2: CF|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Cod' +
            'e=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_xmark()
    begin
        OwnRen('TR:xmark');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|' +
            '0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST' +
            '(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_xreset()
    begin
        OwnRen('TR:xreset');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ||C' +
            'ode|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC7/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC7)||2XPC8} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code' +
            '=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  ' +
            'STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_TR_xdesc()
    begin
        OwnRen('TR:xdesc');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Y' +
            'es|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XP' +
            'C7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_SAR_rset()
    begin
        OwnRen('SAR:rset');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name: R, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name: R, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnRen_SAR_xset()
    begin
        OwnRen('SAR:xset');
        Done('OBS SBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## TR x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## SAR x{XPC8/ZZ|Name: Q, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name: Q, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC7/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_none_none()
    begin
        OwnVal('none:none');
        Done('OBS SBV x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TV x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAV x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_SBV_rset()
    begin
        OwnVal('SBV:rset');
        Done('OBS SBV x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ' +
            '## TV x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' SAV x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ' +
            'T r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_SBV_xset()
    begin
        OwnVal('SBV:xset');
        Done('OBS SBV x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ' +
            '## TV x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' SAV x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ' +
            'T r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_TV_rset()
    begin
        OwnVal('TV:rset');
        Done('OBS SBV x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TV x{XPC8/ZZ|Na' +
            'me: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAV x{XPC8/ZZ|Nam' +
            'e: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: ' +
            'R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_TV_xset()
    begin
        OwnVal('TV:xset');
        Done('OBS SBV x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TV x{XPC8/ZZ|Na' +
            'me: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAV x{XPC8/ZZ|Nam' +
            'e: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: ' +
            'Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_TV_xkey()
    begin
        OwnVal('TV:xkey');
        Done('OBS SBV x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TV x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAV x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_TV_xfg2()
    begin
        OwnVal('TV:xfg2');
        Done('OBS SBV x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TV x{XPC8/ZZ|Na' +
            'me: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## SAV x{XPC8/ZZ|Name: Q|Code|' +
            'Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoN' +
            'o|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_SAV_rset()
    begin
        OwnVal('SAV:rset');
        Done('OBS SBV x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TV x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAV x{XPC8/ZZ|Name: R, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: R, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnVal_SAV_xset()
    begin
        OwnVal('SAV:xset');
        Done('OBS SBV x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TV x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAV x{XPC8/ZZ|Name: Q, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: Q, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_none_none()
    begin
        OwnProc('none:none');
        Done('OBS TP x{/|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Cod' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_rset()
    begin
        OwnProc('TP:rset');
        Done('OBS TP x{/|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8' +
            '/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_rkey()
    begin
        OwnProc('TP:rkey');
        Done('OBS TP x{/|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_rfg2()
    begin
        OwnProc('TP:rfg2');
        Done('OBS TP x{/|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC8/ZZ|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ## T r{XPC8/ZZ|Name: ' +
            'R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_rmark()
    begin
        OwnProc('TP:rmark');
        Done('OBS TP x{/|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesNo|Code=CONST()|Marked: Yes|0} r{XPC8/ZZ|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST' +
            '(XPC8)|Marked: Yes|0} ## T r{XPC8/ZZ|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC8)|Marked: Yes|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC' +
            '8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_rreset()
    begin
        OwnProc('TP:rreset');
        Done('OBS TP x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CON' +
            'ST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_xset()
    begin
        OwnProc('TP:xset');
        Done('OBS TP x{/|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8' +
            '/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_xkey()
    begin
        OwnProc('TP:xkey');
        Done('OBS TP x{/|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_xfg2()
    begin
        OwnProc('TP:xfg2');
        Done('OBS TP x{/|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/ZZ|Name: ' +
            'Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_xmark()
    begin
        OwnProc('TP:xmark');
        Done('OBS TP x{/|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_xreset()
    begin
        OwnProc('TP:xreset');
        Done('OBS TP x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CON' +
            'ST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_xdesc()
    begin
        OwnProc('TP:xdesc');
        Done('OBS TP x{/|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|' +
            'No|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure OwnProc_TP_byval()
    begin
        OwnProc('TP:byval');
        Done('OBS BV in x[/||Code] r[XPC8/ZZ||Code] ## BV out x[Name: BV|Code] r[Name: BW|Name] ## TP x{/|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|' +
            'Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN' +
            ' XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_none_none()
    begin
        LocIns('none:none');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Cod' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EBI_rset()
    begin
        LocIns('EBI:rset');
        Done('OBS EBI x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XP' +
            'C1)||0} ## EI x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} ## EAI x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|' +
            'Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/' +
            'ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EBI_rkey()
    begin
        LocIns('EBI:rkey');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EBI_xset()
    begin
        LocIns('EBI:xset');
        Done('OBS EBI x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XP' +
            'C1)||0} ## EI x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} ## EAI x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|' +
            'Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/' +
            'ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EBI_xkey()
    begin
        LocIns('EBI:xkey');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EBI_xfg2()
    begin
        LocIns('EBI:xfg2');
        Done('OBS EBI x{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##' +
            ' EI x{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## EAI' +
            ' x{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## T r{XP' +
            'C1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EBI_xreset()
    begin
        LocIns('EBI:xreset');
        Done('OBS EBI x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## EI x{XPC1/CALLER||Cod' +
            'e|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## EAI x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONS' +
            'T(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## T r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED ' +
            'XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EBI_xmark()
    begin
        LocIns('EBI:xmark');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## EI x{' +
            'XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALL' +
            'ER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: ' +
            'CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EI_rset()
    begin
        LocIns('EI:rset');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## E' +
            'AI x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||' +
            '0} ## T r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EI_rkey()
    begin
        LocIns('EI:rkey');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EI_xset()
    begin
        LocIns('EI:xset');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## E' +
            'AI x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||' +
            '0} ## T r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EI_xkey()
    begin
        LocIns('EI:xkey');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EI_xfg2()
    begin
        LocIns('EI:xfg2');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## EAI x{XPC1/' +
            'CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## T r{XPC1/CALLE' +
            'R|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EI_xreset()
    begin
        LocIns('EI:xreset');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## EAI x{XPC1/CALLER||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## T r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC' +
            '1} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EI_xmark()
    begin
        LocIns('EI:xmark');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER' +
            '|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF' +
            '|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EAI_rset()
    begin
        LocIns('EAI:rset');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CAL' +
            'LER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EAI_rkey()
    begin
        LocIns('EAI:rkey');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EAI_xset()
    begin
        LocIns('EAI:xset');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CAL' +
            'LER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EAI_xkey()
    begin
        LocIns('EAI:xkey');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EAI_xfg2()
    begin
        LocIns('EAI:xfg2');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## T r{XPC1/CALLER|Name: ' +
            'Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EAI_xreset()
    begin
        LocIns('EAI:xreset');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER||' +
            'Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## T r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CON' +
            'ST(XPC1)||3XPC1} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocIns_EAI_xmark()
    begin
        LocIns('EAI:xmark');
        Done('OBS EBI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EI x{XP' +
            'C1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## EAI x{XPC1/CALLER|N' +
            'ame 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## T r{XPC1/CALLER|Name 2: CF|C' +
            'ode|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ##  STORED XPC1/CALLER;XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_none_none()
    begin
        LocMod('none:none');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EBM_rset()
    begin
        LocMod('EBM:rset');
        Done('OBS EBM x{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' EM x{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM' +
            ' x{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XP' +
            'C8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EBM_rkey()
    begin
        LocMod('EBM:rkey');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EBM_xset()
    begin
        LocMod('EBM:xset');
        Done('OBS EBM x{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' EM x{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM' +
            ' x{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XP' +
            'C8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EBM_xkey()
    begin
        LocMod('EBM:xkey');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EBM_xfg2()
    begin
        LocMod('EBM:xfg2');
        Done('OBS EBM x{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## EM x{XPC8' +
            '/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## EAM x{XPC8/M|Name: Q|Co' +
            'de|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/M|Name: Q|Code|Yes|2|Yes|No' +
            'No|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EBM_xreset()
    begin
        LocMod('EBM:xreset');
        Done('OBS EBM x{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## EM x{XPC8/M||Code|Yes|0|No|NoNo' +
            '|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## EAM x{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M|' +
            '|Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/' +
            'AA/0;');
    end;

    [Test]
    procedure LocMod_EBM_xmark()
    begin
        LocMod('EBM:xmark');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Nam' +
            'e 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Code|Yes|0|' +
            'Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EM_rset()
    begin
        LocMod('EM:rset');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name:' +
            ' R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name: R,' +
            ' Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: R, Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EM_rkey()
    begin
        LocMod('EM:rkey');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EM_xset()
    begin
        LocMod('EM:xset');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name:' +
            ' Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name: Q,' +
            ' Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: Q, Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EM_xkey()
    begin
        LocMod('EM:xkey');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EM_xfg2()
    begin
        LocMod('EM:xfg2');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name:' +
            ' Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## EAM x{XPC8/M|Name: Q|Code|Yes|2' +
            '|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=' +
            'CONST(XPC8)|Name: Q|0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EM_xreset()
    begin
        LocMod('EM:xreset');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M||Code' +
            '|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## EAM x{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2X' +
            'PC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/M;XPC9/AA; OWN X' +
            'PC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EM_xmark()
    begin
        LocMod('EM:xmark');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Code|Yes|0|Ye' +
            's|NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XP' +
            'C8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EAM_rset()
    begin
        LocMod('EAM:rset');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name: R, Name 2: CF|Code|Y' +
            'es|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: R, Name 2: CF|Code|Yes|0|' +
            'Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EAM_rkey()
    begin
        LocMod('EAM:rkey');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EAM_xset()
    begin
        LocMod('EAM:xset');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name: Q, Name 2: CF|Code|Y' +
            'es|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name: Q, Name 2: CF|Code|Yes|0|' +
            'Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EAM_xkey()
    begin
        LocMod('EAM:xkey');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Name|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EAM_xfg2()
    begin
        LocMod('EAM:xfg2');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name: Q|Code|Yes|2|Yes|NoN' +
            'o|Code=CONST(XPC8)|Name: Q|0} r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/M|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XP' +
            'C8)|Name: Q|0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EAM_xreset()
    begin
        LocMod('EAM:xreset');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/M;' +
            'XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocMod_EAM_xmark()
    begin
        LocMod('EAM:xmark');
        Done('OBS EBM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EM x{XPC8/M|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAM x{XPC8/M|Name 2: CF|Code|Yes|0|Yes|' +
            'NoYes|Code=CONST(XPC8)||0} r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/M|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8' +
            ')||0} ##  STORED XPC8/M;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_none_none()
    begin
        LocDel('none:none');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EBD_rset()
    begin
        LocDel('EBD:rset');
        Done('OBS EBD x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ' +
            '## ED x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' EAD x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ' +
            'T r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EBD_rkey()
    begin
        LocDel('EBD:rkey');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EBD_xset()
    begin
        LocDel('EBD:xset');
        Done('OBS EBD x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ' +
            '## ED x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##' +
            ' EAD x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ' +
            'T r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EBD_xkey()
    begin
        LocDel('EBD:xkey');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EBD_xfg2()
    begin
        LocDel('EBD:xfg2');
        Done('OBS EBD x{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## ED x{XP' +
            'C8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## EAD x{XPC8/ZZ|Name:' +
            ' Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/ZZ|Name: Q|Code|Yes|2' +
            '|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EBD_xreset()
    begin
        LocDel('EBD:xreset');
        Done('OBS EBD x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## ED x{XPC8/ZZ||Code|Yes|0|No|N' +
            'oNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## EAD x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} r{XP' +
            'C8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/' +
            'AA/0;');
    end;

    [Test]
    procedure LocDel_EBD_xmark()
    begin
        LocDel('EBD:xmark');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|' +
            'Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Code|Y' +
            'es|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code' +
            '=CONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_ED_rset()
    begin
        LocDel('ED:rset');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Nam' +
            'e: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: ' +
            'R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_ED_rkey()
    begin
        LocDel('ED:rkey');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_ED_xset()
    begin
        LocDel('ED:xset');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Nam' +
            'e: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: ' +
            'Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_ED_xkey()
    begin
        LocDel('ED:xkey');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_ED_xfg2()
    begin
        LocDel('ED:xfg2');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## EAD x{XPC8/ZZ|Name: Q|Code|' +
            'Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoN' +
            'o|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_ED_xreset()
    begin
        LocDel('ED:xreset');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ||C' +
            'ode|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## EAD x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8' +
            ')||1XPC9} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ##  STORED XPC9/AA; OWN X' +
            'PC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_ED_xmark()
    begin
        LocDel('ED:xmark');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Code|Yes' +
            '|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=C' +
            'ONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EAD_rset()
    begin
        LocDel('EAD:rset');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name: R, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: R, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EAD_rkey()
    begin
        LocDel('EAD:rkey');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EAD_xset()
    begin
        LocDel('EAD:xset');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name: Q, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name: Q, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EAD_xkey()
    begin
        LocDel('EAD:xkey');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EAD_xfg2()
    begin
        LocDel('EAD:xfg2');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name: Q|Code|Yes|2|Ye' +
            's|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=C' +
            'ONST(XPC8)|Name: Q|0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EAD_xreset()
    begin
        LocDel('EAD:xreset');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ||Code|Yes|0|No|NoNo|C' +
            'ode=CONST(XPC8)||1XPC9} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||1XPC9} ##  STORED ' +
            'XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocDel_EAD_xmark()
    begin
        LocDel('EAD:xmark');
        Done('OBS EBD x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## ED x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## EAD x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CON' +
            'ST(XPC8)||0} ##  STORED XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_none_none()
    begin
        LocRen('none:none');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EBR_rset()
    begin
        LocRen('EBR:rset');
        Done('OBS EBR x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ' +
            '## ER x{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##' +
            ' EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2' +
            ': CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EBR_rkey()
    begin
        LocRen('EBR:rkey');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EBR_xset()
    begin
        LocRen('EBR:xset');
        Done('OBS EBR x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ' +
            '## ER x{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##' +
            ' EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2' +
            ': CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EBR_xkey()
    begin
        LocRen('EBR:xkey');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EBR_xfg2()
    begin
        LocRen('EBR:xfg2');
        Done('OBS EBR x{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC7/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC7)|Name: Q|0} ## ER x{XP' +
            'C8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC7/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC7)|Name: Q|0} ## EAR x{XPC8/ZZ|Name ' +
            '2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|' +
            'NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EBR_xreset()
    begin
        LocRen('EBR:xreset');
        Done('OBS EBR x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC7/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC7)||2XPC8} ## ER x{XPC8/ZZ||Code|Yes|0|No|N' +
            'oNo|Code=CONST(XPC8)||2XPC8} r{XPC7/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC7)||2XPC8} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||' +
            '0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ' +
            ';XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EBR_xmark()
    begin
        LocRen('EBR:xmark');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|N' +
            'ame 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes' +
            '|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONS' +
            'T(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_ER_rset()
    begin
        LocRen('ER:rset');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Nam' +
            'e 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_ER_rkey()
    begin
        LocRen('ER:rkey');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_ER_xset()
    begin
        LocRen('ER:xset');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Nam' +
            'e 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_ER_xkey()
    begin
        LocRen('ER:xkey');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_ER_xfg2()
    begin
        LocRen('ER:xfg2');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC7/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC7)|Name: Q|0} ## EAR x{XPC8/ZZ|Name 2: CF|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Cod' +
            'e=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_ER_xreset()
    begin
        LocRen('ER:xreset');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ||C' +
            'ode|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC7/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC7)||2XPC8} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code' +
            '=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  ' +
            'STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_ER_xmark()
    begin
        LocRen('ER:xmark');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|' +
            '0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST' +
            '(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EAR_rset()
    begin
        LocRen('EAR:rset');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name: R, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name: R, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EAR_rkey()
    begin
        LocRen('EAR:rkey');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EAR_xset()
    begin
        LocRen('EAR:xset');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name: Q, Name 2: CF|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name: Q, Name 2: CF|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EAR_xkey()
    begin
        LocRen('EAR:xkey');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Name|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EAR_xfg2()
    begin
        LocRen('EAR:xfg2');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name: Q|Code|Yes|2|Ye' +
            's|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC7/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC7)|Name: Q|0} ## T r{XPC7/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=C' +
            'ONST(XPC7)|Name: Q|0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EAR_xreset()
    begin
        LocRen('EAR:xreset');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ||Code|Yes|0|No|NoNo|C' +
            'ode=CONST(XPC8)||2XPC7} r{XPC7/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC7)||2XPC7} ## T r{XPC7/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC7)||2XPC7} ##  STORED ' +
            'XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocRen_EAR_xmark()
    begin
        LocRen('EAR:xmark');
        Done('OBS EBR x{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## ER x{XPC8/ZZ|Na' +
            'me 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## EAR x{XPC8/ZZ|Name 2: CF|Code|Yes|0' +
            '|Yes|NoYes|Code=CONST(XPC8)||0} r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC7)||0} ## T r{XPC7/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST' +
            '(XPC7)||0} ##  STORED XPC7/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_none_none()
    begin
        LocProc('none:none');
        Done('OBS EP x{/|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Cod' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_rset()
    begin
        LocProc('EP:rset');
        Done('OBS EP x{/|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8' +
            '/ZZ|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_rkey()
    begin
        LocProc('EP:rkey');
        Done('OBS EP x{/|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_xset()
    begin
        LocProc('EP:xset');
        Done('OBS EP x{/|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8' +
            '/ZZ|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_xkey()
    begin
        LocProc('EP:xkey');
        Done('OBS EP x{/|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_xfg2()
    begin
        LocProc('EP:xfg2');
        Done('OBS EP x{/|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T r{XPC8/ZZ|Name: ' +
            'Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_xreset()
    begin
        LocProc('EP:xreset');
        Done('OBS EP x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CON' +
            'ST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_xmark()
    begin
        LocProc('EP:xmark');
        Done('OBS EP x{/|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST()||0} r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure LocProc_EP_byvall()
    begin
        LocProc('EP:byvall');
        Done('OBS BV in x[/||Code] r[XPC8/ZZ||Code] ## BV out x[Name: BV|Code] r[Name: BW|Name] ## EP x{/|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC8/ZZ|' +
            'Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T r{XPC8/ZZ|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN' +
            ' XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_none_none()
    begin
        PageNew('none:none');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SBI r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC8} ## TI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SAI r{XPC1/||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PO_rset()
    begin
        PageNew('PO:rset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PO_rkey()
    begin
        PageNew('PO:rkey');
        Done('OBS PO x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PN x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)|' +
            '|2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PO_xset()
    begin
        PageNew('PO:xset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PO_xkey()
    begin
        PageNew('PO:xkey');
        Done('OBS PO x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PN x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)|' +
            '|2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PO_xreset()
    begin
        PageNew('PO:xreset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SBI r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC8} ## TI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SAI r{XPC1/||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PN_rset()
    begin
        PageNew('PN:rset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PN_rkey()
    begin
        PageNew('PN:rkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PN_xset()
    begin
        PageNew('PN:xset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PN_xkey()
    begin
        PageNew('PN:xkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PN_xreset()
    begin
        PageNew('PN:xreset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SBI r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC8} ## TI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SAI r{XPC1/||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PI_rset()
    begin
        PageNew('PI:rset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PI_rkey()
    begin
        PageNew('PI:rkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PI_xset()
    begin
        PageNew('PI:xset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PI_xkey()
    begin
        PageNew('PI:xkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PI_xreset()
    begin
        PageNew('PI:xreset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SBI r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC8} ## TI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SAI r{XPC1/||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PG_rset()
    begin
        PageNew('PG:rset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PG_rkey()
    begin
        PageNew('PG:rkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PG_xset()
    begin
        PageNew('PG:xset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_PG_xkey()
    begin
        PageNew('PG:xkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} #' +
            '# PI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SBI r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC9} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_PG_xreset()
    begin
        PageNew('PG:xreset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SBI r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC8} ## TI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SAI r{XPC1/||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageNew_TI_rset()
    begin
        PageNew('TI:rset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_TI_xset()
    begin
        PageNew('TI:xset');
        Done('NOMATCH Validation error for Field: ,  Message = ''The view is filtered, and the entry is outside the filter. Some actions may not work.''');
    end;

    [Test]
    procedure PageNew_TI_xkey()
    begin
        PageNew('TI:xkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PN x{XPC9/AA||Code|Yes|0|No|NoNo|Code=CONST(XPC9)|' +
            '|2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} #' +
            '# PI x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC8} ## SBI r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||2XPC8} ## TI x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||2XPC9} ## SAI r{XPC1/||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC1)||3XPC1} ## PM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SBM x{X' +
            'PC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## TM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/N||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SAM x{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} r{XPC1/N||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC1/N/0;XPC8/ZZ/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_none_none()
    begin
        PageMod('none:none');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SBM x{XPC8/ZZ' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC' +
            '8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PO_rset()
    begin
        PageMod('PO:rset');
        Done('NOMATCH The row does not exist on the TestPage.');
    end;

    [Test]
    procedure PageMod_PO_rkey()
    begin
        PageMod('PO:rkey');
        Done('OBS PO x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{' +
            'XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} ## PG x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} r{XPC9/AA||Name|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC9)||2XPC9} ## PG x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## PM x{XPC8/ZZ' +
            '||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SBM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## TM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC9} ## SAM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## ' +
            ' STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PO_xset()
    begin
        PageMod('PO:xset');
        Done('NOMATCH The row does not exist on the TestPage.');
    end;

    [Test]
    procedure PageMod_PO_xkey()
    begin
        PageMod('PO:xkey');
        Done('OBS PO x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{' +
            'XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} ## PG x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} r{XPC9/AA||Name|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC9)||2XPC9} ## PG x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## PM x{XPC8/ZZ' +
            '||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SBM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## TM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC9} ## SAM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## ' +
            ' STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PO_xreset()
    begin
        PageMod('PO:xreset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SBM x{XPC8/ZZ' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC' +
            '8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PM_rset()
    begin
        PageMod('PM:rset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SBM x' +
            '{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/ZZ|Name: R|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)' +
            '||0} r{XPC8/M|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PM_rkey()
    begin
        PageMod('PM:rkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SBM x{XPC8/ZZ' +
            '||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## TM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC' +
            '8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SAM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PM_xset()
    begin
        PageMod('PM:xset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SBM x' +
            '{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## TM x{XPC8/ZZ|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)' +
            '||0} r{XPC8/M|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PM_xkey()
    begin
        PageMod('PM:xkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SBM x{XPC8/ZZ' +
            '||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## TM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC' +
            '8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SAM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PM_xreset()
    begin
        PageMod('PM:xreset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SBM x{XPC8/ZZ' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC' +
            '8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PG_rset()
    begin
        PageMod('PG:rset');
        Done('NOMATCH The row does not exist on the TestPage.');
    end;

    [Test]
    procedure PageMod_PG_rkey()
    begin
        PageMod('PG:rkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{' +
            'XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## PG x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC9/AA||Name|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC9)||2XPC9} ## PG x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## PM x{XPC8/ZZ' +
            '||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SBM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## TM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC9} ## SAM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## ' +
            ' STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PG_xset()
    begin
        PageMod('PG:xset');
        Done('NOMATCH The row does not exist on the TestPage.');
    end;

    [Test]
    procedure PageMod_PG_xkey()
    begin
        PageMod('PG:xkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Name|Yes|0|No|NoNo|Code=CONST()||2XPC9} r{' +
            'XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## PG x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC9/AA||Name|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC9)||2XPC9} ## PG x{XPC9/AA||Name|Yes|0|No|NoNo|Code=CONST(XPC9)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## PM x{XPC8/ZZ' +
            '||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SBM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## TM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC9} ## SAM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## ' +
            ' STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_PG_xreset()
    begin
        PageMod('PG:xreset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SBM x{XPC8/ZZ' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC' +
            '8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SAM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC8} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_TM_rset()
    begin
        PageMod('TM:rset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SBM x{XPC8/ZZ' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=C' +
            'ONST(XPC8)||0} r{XPC8/M|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Na' +
            'me: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_TM_xset()
    begin
        PageMod('TM:xset');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SBM x{XPC8/ZZ' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=C' +
            'ONST(XPC8)||0} r{XPC8/M|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SAM x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/M|Na' +
            'me: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;

    [Test]
    procedure PageMod_TM_xkey()
    begin
        PageMod('TM:xkey');
        Done('OBS PO x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} ## PG x{/||Code|Yes|0|No|NoNo|Code=CONST()||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## PG x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=C' +
            'ONST(XPC8)||2XPC8} ## PM x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SBM x{XPC8/ZZ' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/M||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## TM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC' +
            '8)||2XPC9} r{XPC8/M||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SAM x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/M||Name|Yes|0|No' +
            '|NoNo|Code=CONST(XPC8)||2XPC9} ##  STORED XPC8/ZZ;XPC9/AA; OWN XPC8/M/0;XPC9/AA/0;');
    end;
}
