codeunit 52180 "NS11090 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NS11090 Log";

    local procedure Start()
    var
        Loc: Record Location;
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
                T += Loc.Code + '/' + Loc.Name + '/' + Format(Loc."NS11090 Chain") + Format(Loc."NS11090 Chain P") + Format(Loc."NS11090 Chain W") + ';';
            until Loc.Next() = 0;
        Got := StrSubstNo('OBS %1 STORED %2', Log.Dump(), T);
        if Got <> Expected then
            Error('got %1, BC 28.5 gave %2', Got, Expected);
    end;

    local procedure Card(Mode: Text)
    var
        P: TestPage "NS11090 Card";
    begin
        Start();
        Log.SetMode(Mode);
        P.OpenNew();
        P.Code.SetValue('XPC1');
        P.Close();
    end;

    local procedure Blank(Mode: Text)
    var
        P: TestPage "NS11090 Card Blank";
    begin
        Start();
        Log.SetMode(Mode);
        P.OpenNew();
        P.Code.SetValue('XPC1');
        P.Close();
    end;

    local procedure Direct(Mode: Text)
    var
        R: Record Location;
    begin
        Start();
        R.Init();
        R.Code := 'XPC1';
        R.Name := 'CALLER';
        R.SetRange("Name 2", 'CF');
        Log.SetMode(Mode);
        R.Insert(true);
        Log.Add('T [' + R.GetFilters() + '|' + R.CurrentKey() + '|' + Format(R.FilterGroup()) + ']');
    end;

    local procedure Plain(Mode: Text)
    var
        Rec: Record Location;
    begin
        Start();
        Rec.Get('XPC8');
        Log.SetMode(Mode);
        case Log.Part(2) of
            'setrange':
                begin Rec.SetRange(Name, 'ZZ'); end;
            'setfilter':
                begin Rec.SetFilter(Name, 'A*|Z*'); end;
            'fg2':
                begin Rec.FilterGroup(2); Rec.SetRange(Name, 'ZZ'); end;
            'fg2back':
                begin Rec.FilterGroup(2); Rec.SetRange(Name, 'ZZ'); Rec.FilterGroup(0); end;
            'setkey':
                begin Rec.SetCurrentKey(Name); end;
            'desc':
                begin Rec.Ascending(false); end;
            'setreset':
                begin Rec.SetRange(Name, 'ZZ'); Rec.Reset(); end;
            'setrecfilter':
                begin Rec.SetRecFilter(); end;
            'mark':
                begin Rec.Mark(true); end;
            'markedonly':
                begin Rec.Mark(true); Rec.MarkedOnly(true); end;
        end;
        Rec.Validate("NS11090 Chain", 1);
        Log.Add('T [' + Rec.GetFilters() + '|' + Rec.CurrentKey() + '|' + Format(Rec.FilterGroup()) + '|' + Format(Rec.MarkedOnly()) + ']');
    end;

    [Test]
    procedure Card_c_none_none()
    begin
        Card('c:none:none');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end ' +
            'x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_setrange_none()
    begin
        Card('c:setrange:none');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SB x{/DEF|Name: ZZ' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## V x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Co' +
            'de=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SA x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{X' +
            'PC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## AI-end x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setfilter_none()
    begin
        Card('c:setfilter:none');
        Done('OBS AI x{/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST()||2XPC8} r{XPC1/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## SB x{/DEF|Na' +
            'me: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST()||2XPC8} r{XPC1/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## V x{/DEF|Name: A*|Z*|Code|Ye' +
            's|0|Yes|NoNo|Code=CONST()||2XPC8} r{XPC1/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## SA x{/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Cod' +
            'e=CONST()||2XPC8} r{XPC1/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## AI-end x{/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST()||2' +
            'XPC8} r{XPC1/DEF|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_fg2_none()
    begin
        Card('c:fg2:none');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB' +
            ' x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/DEF' +
            '|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SA x{/DEF|Name:' +
            ' ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## AI-end x{/DEF|Name: Z' +
            'Z|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ##  STORED XPC1/DEF/000;XP' +
            'C8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_fg2back_none()
    begin
        Card('c:fg2back:none');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB x{/DEF||Code|Yes|' +
            '0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()|Na' +
            'me: ZZ|1XPC8} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## AI-end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF||Code|Yes|0|No|NoNo' +
            '|Code=CONST(XPC1)|Name: ZZ|1XPC8} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setkey_none()
    begin
        Card('c:setkey:none');
        Done('OBS AI x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF||Name|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC9} ## SA x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end ' +
            'x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_desc_none()
    begin
        Card('c:desc:none');
        Done('OBS AI x{/DEF||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF||Code|No|0|No|NoNo|Code=CONS' +
            'T()||3XPC9} r{XPC1/DEF||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/DEF||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Code|No|0|No|NoNo|C' +
            'ode=CONST(XPC1)||3XPC9} ## SA x{/DEF||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end x{/DEF||' +
            'Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setreset_none()
    begin
        Card('c:setreset:none');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end ' +
            'x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_setrecfilter_none()
    begin
        Card('c:setrecfilter:none');
        Done('OBS AI x{/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC1} r{XPC1/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## SB x{/DEF|Code' +
            ': XPC1|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC1} r{XPC1/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## V x{/DEF|Code: XPC1|Code|Yes|0|Y' +
            'es|NoNo|Code=CONST()||1XPC1} r{XPC1/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## SA x{/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST' +
            '()||1XPC1} r{XPC1/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## AI-end x{/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC1} r{X' +
            'PC1/DEF|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_mark_none()
    begin
        Card('c:mark:none');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=' +
            'CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|N' +
            'o|NoYes|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ## AI-' +
            'end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/' +
            'AA/000;');
    end;

    [Test]
    procedure Card_c_markedonly_none()
    begin
        Card('c:markedonly:none');
        Done('OBS AI x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/DEF|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes' +
            '|1XPC1} ## SB x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/DEF|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Mark' +
            'ed: Yes|1XPC1} ## V x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/DEF|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1' +
            ')|Marked: Yes|1XPC1} ## SA x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/DEF|Marked: Yes|Code|Yes|0|No|YesYes|Code=CON' +
            'ST(XPC1)|Marked: Yes|1XPC1} ## AI-end x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/DEF|Marked: Yes|Code|Yes|0|No|YesY' +
            'es|Code=CONST(XPC1)|Marked: Yes|1XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_xsetrange_none()
    begin
        Card('c:xsetrange:none');
        Done('OBS AI x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{/DEF|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1' +
            '/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo' +
            '|Code=CONST(XPC1)||0} ## AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  ST' +
            'ORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_xsetkey_none()
    begin
        Card('c:xsetkey:none');
        Done('OBS AI x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF||Name|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC9} ## SA x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end ' +
            'x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_xsetrreset_none()
    begin
        Card('c:xsetrreset:none');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end ' +
            'x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_none_xsetrange()
    begin
        Card('c:none:xsetrange');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Cod' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1' +
            ')||0} ## AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/DEF/00' +
            '0;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_rsetrange()
    begin
        Card('c:none:rsetrange');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Cod' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1' +
            ')||0} ## AI-end x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/DEF/00' +
            '0;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_xsetkey()
    begin
        Card('c:none:xsetkey');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC9} ## SA x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end ' +
            'x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_none_rsetkey()
    begin
        Card('c:none:rsetkey');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC9} ## SA x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end ' +
            'x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_none_xfg2()
    begin
        Card('c:none:xfg2');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/DEF|Name' +
            ': Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## SA x{/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes' +
            '|NoNo|Code=CONST(XPC1)|Name: Q|0} ## AI-end x{/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CON' +
            'ST(XPC1)|Name: Q|0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_rfg2()
    begin
        Card('c:none:rfg2');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/DEF|Name' +
            ': R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## SA x{/DEF|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/DEF|Name: R|Code|Yes|2|Yes' +
            '|NoNo|Code=CONST(XPC1)|Name: R|0} ## AI-end x{/DEF|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/DEF|Name: R|Code|Yes|2|Yes|NoNo|Code=CON' +
            'ST(XPC1)|Name: R|0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_xreset()
    begin
        Card('c:none:xreset');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end ' +
            'x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_none_rreset()
    begin
        Card('c:none:rreset');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end ' +
            'x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_none_xmark()
    begin
        Card('c:none:xmark');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoYes|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No' +
            '|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoYes|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-en' +
            'd x{/DEF||Code|Yes|0|No|NoYes|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA' +
            '/000;');
    end;

    [Test]
    procedure Card_c_none_rmarkedonly()
    begin
        Card('c:none:rmarkedonly');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{X' +
            'PC1/DEF|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC1} ## SA x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XP' +
            'C1} r{XPC1/DEF|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC1} ## AI-end x{/DEF|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Mark' +
            'ed: Yes|1XPC1} r{XPC1/DEF|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_xdesc()
    begin
        Card('c:none:xdesc');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Code|No|0|No|No' +
            'No|Code=CONST(XPC1)||3XPC9} ## SA x{/DEF||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end x{/D' +
            'EF||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_sbx()
    begin
        Card('c:none:sbx');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF|Name: Q|Code|Yes|0|Yes|NoN' +
            'o|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Nam' +
            'e: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} ## AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC' +
            '1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_sbr()
    begin
        Card('c:none:sbr');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF|Name: R|Code|Yes|0|Yes|NoN' +
            'o|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Nam' +
            'e: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} ## AI-end x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC' +
            '1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_sax()
    begin
        Card('c:none:sax');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##' +
            ' AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/DEF/000;XPC8/Z' +
            'Z/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_none_sar()
    begin
        Card('c:none:sar');
        Done('OBS AI x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/DEF||Code|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##' +
            ' AI-end x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/DEF/000;XPC8/Z' +
            'Z/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_none()
    begin
        Blank('c:none:none');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Code|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_setrange_none()
    begin
        Blank('c:setrange:none');
        Done('OBS AI x{/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SB x{/|Name: ZZ|Code|Yes' +
            '|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## V x{/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XP' +
            'C8} r{XPC1/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SA x{/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/|Name: ZZ|Code|Ye' +
            's|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## AI-end x{/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(' +
            'XPC1)||1XPC8} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_setfilter_none()
    begin
        Blank('c:setfilter:none');
        Done('OBS AI x{/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST()||2XPC8} r{XPC1/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## SB x{/|Name: A*|Z*' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST()||2XPC8} r{XPC1/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## V x{/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Co' +
            'de=CONST()||2XPC8} r{XPC1/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## SA x{/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST()||2XPC8} r{X' +
            'PC1/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ## AI-end x{/|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST()||2XPC8} r{XPC1/|Name: A*|Z*|C' +
            'ode|Yes|0|Yes|NoNo|Code=CONST(XPC1)||2XPC8} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_fg2_none()
    begin
        Blank('c:fg2:none');
        Done('OBS AI x{/|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB x{/|N' +
            'ame: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/|Name: ZZ|Code|' +
            'Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SA x{/|Name: ZZ|Code|Yes|2|Yes|No' +
            'No|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## AI-end x{/|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=' +
            'CONST()|Name: ZZ|1XPC8} r{XPC1/|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_fg2back_none()
    begin
        Blank('c:fg2back:none');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB x{/||Code|Yes|0|No|NoNo' +
            '|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r' +
            '{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SA x{/||Code|Yes|0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Cod' +
            'e=CONST(XPC1)|Name: ZZ|1XPC8} ## AI-end x{/||Code|Yes|0|No|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)|Name: ZZ|1XP' +
            'C8} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_setkey_none()
    begin
        Blank('c:setkey:none');
        Done('OBS AI x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Name|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Name|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_desc_none()
    begin
        Blank('c:desc:none');
        Done('OBS AI x{/||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/||Code|No|0|No|NoNo|Code=CONST()||3XPC' +
            '9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1)||3' +
            'XPC9} ## SA x{/||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end x{/||Code|No|0|No|NoNo|Code=CONS' +
            'T()||3XPC9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_setreset_none()
    begin
        Blank('c:setreset:none');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Code|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_setrecfilter_none()
    begin
        Blank('c:setrecfilter:none');
        Done('OBS AI x{/|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC1} r{XPC1/|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## SB x{/|Code: XPC1|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST()||1XPC1} r{XPC1/|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## V x{/|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST()||1XPC1} r{XPC1/|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## SA x{/|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC1} r{XPC1/|Co' +
            'de: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC1} ## AI-end x{/|Code: XPC1|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC1} r{XPC1/|Code: XPC1|Code|Yes|0|' +
            'Yes|NoNo|Code=CONST(XPC1)||1XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_mark_none()
    begin
        Blank('c:mark:none');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||' +
            '3XPC1} r{XPC1/||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoYes|Code=CONST' +
            '(XPC1)||3XPC1} ## SA x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Code|Yes|0|No|N' +
            'oNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoYes|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_markedonly_none()
    begin
        Blank('c:markedonly:none');
        Done('OBS AI x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC1' +
            '} ## SB x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC' +
            '1} ## V x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC' +
            '1} ## SA x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XP' +
            'C1} ## AI-end x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Ye' +
            's|1XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_xsetrange_none()
    begin
        Blank('c:xsetrange:none');
        Done('OBS AI x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{/|Name: Q|Code|Yes|0|Yes|NoNo' +
            '|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##' +
            ' AI-end x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1//000;XPC8/ZZ/000;XPC' +
            '9/AA/000;');
    end;

    [Test]
    procedure Blank_c_xsetkey_none()
    begin
        Blank('c:xsetkey:none');
        Done('OBS AI x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Name|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Name|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_xsetrreset_none()
    begin
        Blank('c:xsetrreset:none');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Code|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_xsetrange()
    begin
        Blank('c:none:xsetrange');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|C' +
            'ode=CONST(XPC1)||0} ## SA x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{/|Name' +
            ': Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_rsetrange()
    begin
        Blank('c:none:rsetrange');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|C' +
            'ode=CONST(XPC1)||0} ## SA x{/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{/|Name' +
            ': R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_xsetkey()
    begin
        Blank('c:none:xsetkey');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Name|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_rsetkey()
    begin
        Blank('c:none:rsetkey');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Name|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Name|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_xfg2()
    begin
        Blank('c:none:xfg2');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/|Name: Q|Code|Yes|2|Yes' +
            '|NoNo|Code=CONST(XPC1)|Name: Q|0} ## SA x{/|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|N' +
            'ame: Q|0} ## AI-end x{/|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##  STORED' +
            ' XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_rfg2()
    begin
        Blank('c:none:rfg2');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/|Name: R|Code|Yes|2|Yes' +
            '|NoNo|Code=CONST(XPC1)|Name: R|0} ## SA x{/|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|N' +
            'ame: R|0} ## AI-end x{/|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ##  STORED' +
            ' XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_xreset()
    begin
        Blank('c:none:xreset');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Code|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_rreset()
    begin
        Blank('c:none:rreset');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Code|Yes|0|No|NoNo|' +
            'Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_xmark()
    begin
        Blank('c:none:xmark');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoYes|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} ## SA x{/||Code|Yes|0|No|NoYes|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/||Code|Yes|0|No|NoY' +
            'es|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_rmarkedonly()
    begin
        Blank('c:none:rmarkedonly');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Marked: Ye' +
            's|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC1} ## SA x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Marked: Y' +
            'es|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC1} ## AI-end x{/|Marked: Yes|Code|Yes|0|No|YesNo|Code=CONST()|Marked: Yes|1XPC1} r{XPC1/|Mark' +
            'ed: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC1)|Marked: Yes|1XPC1} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_xdesc()
    begin
        Blank('c:none:xdesc');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1' +
            ')||3XPC9} ## SA x{/||Code|No|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## AI-end x{/||Code|No|0|No|NoNo|Code=' +
            'CONST()||3XPC9} r{XPC1/||Code|No|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_sbx()
    begin
        Blank('c:none:sbx');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC1)||0} ## SA x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end ' +
            'x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000' +
            ';');
    end;

    [Test]
    procedure Blank_c_none_sbr()
    begin
        Blank('c:none:sbr');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/|Name: R|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC1)||0} ## SA x{/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end ' +
            'x{/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000' +
            ';');
    end;

    [Test]
    procedure Blank_c_none_sax()
    begin
        Blank('c:none:sax');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{/|Name: Q|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_c_none_sar()
    begin
        Blank('c:none:sar');
        Done('OBS AI x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{/||Code|Yes|0|No|NoNo|Code=CONST()||3' +
            'XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{/||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/||Code|Yes|0|No|NoNo|Code=CONST(XP' +
            'C1)||3XPC1} ## SA x{/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{/|Name: R|Code' +
            '|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_none()
    begin
        Direct('c:none:none');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Code|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8' +
            '/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_setrange_none()
    begin
        Direct('c:setrange:none');
        Done('OBS AI x{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(X' +
            'PC1)||0} ## SB x{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|NoNo|Code' +
            '=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|No' +
            'No|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|' +
            '0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name: ZZ, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: ZZ, Name 2: ' +
            'CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name: ZZ, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_setfilter_none()
    begin
        Direct('c:setfilter:none');
        Done('OBS AI x{XPC1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=C' +
            'ONST(XPC1)||0} ## SB x{XPC1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Y' +
            'es|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: A*|Z*, Name 2: CF' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: A*|' +
            'Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC' +
            '1/CALLER|Name: A*|Z*, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name: A*|Z*, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000' +
            ';XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_fg2_none()
    begin
        Direct('c:fg2:none');
        Done('OBS AI x{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0}' +
            ' ## SB x{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0}' +
            ' ## V x{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} ' +
            '## SA x{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} ' +
            '## AI-end x{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ' +
            '|0} ## T [Name: ZZ|Code|2] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_fg2back_none()
    begin
        Direct('c:fg2back:none');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|Name: Z' +
            'Z|0} ## SB x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|Nam' +
            'e: ZZ|0} ## V x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|' +
            'Name: ZZ|0} ## SA x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XP' +
            'C1)|Name: ZZ|0} ## AI-end x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=' +
            'CONST(XPC1)|Name: ZZ|0} ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_setkey_none()
    begin
        Direct('c:setkey:none');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name 2: CF|Name|0] ##  STORED XPC1/CALLER/000;XPC8' +
            '/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_desc_none()
    begin
        Direct('c:desc:none');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC1/' +
            'CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name 2: ' +
            'CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Code|No|0|Y' +
            'es|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Co' +
            'de=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XP' +
            'C9/AA/000;');
    end;

    [Test]
    procedure Direct_c_setreset_none()
    begin
        Direct('c:setreset:none');
        Done('OBS AI x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{XPC1/CALLER||Code' +
            '|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|C' +
            'ode=CONST(XPC1)||3XPC1} ## T [|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_setrecfilter_none()
    begin
        Direct('c:setrecfilter:none');
        Done('OBS AI x{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CON' +
            'ST(XPC1)||0} ## SB x{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|Yes|0|Yes|N' +
            'oNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Code: XPC1, Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Code: XPC1, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|' +
            'Code: XPC1, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Code: XPC1, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Direct_c_mark_none()
    begin
        Direct('c:mark:none');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## SB x{X' +
            'PC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|' +
            'Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF' +
            '|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Code|' +
            'Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLE' +
            'R/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_markedonly_none()
    begin
        Direct('c:markedonly:none');
        Done('OBS AI x{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Ye' +
            's|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## SB x{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} r{XPC1/CALL' +
            'ER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## V x{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code' +
            '=CONST(XPC1)|Marked: Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## SA x{XPC1/CALLER|Marked: Ye' +
            's, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marke' +
            'd: Yes|0} ## AI-end x{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: CF|' +
            'Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## T [Marked: Yes, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_xsetrange_none()
    begin
        Direct('c:xsetrange:none');
        Done('OBS AI x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC' +
            '1)||0} ## SB x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CON' +
            'ST(XPC1)||0} ## V x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Cod' +
            'e=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|No' +
            'No|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Ye' +
            's|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name: Q, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_xsetkey_none()
    begin
        Direct('c:xsetkey:none');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name 2: CF|Name|0] ##  STORED XPC1/CALLER/000;XPC8' +
            '/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_xsetrreset_none()
    begin
        Direct('c:xsetrreset:none');
        Done('OBS AI x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SB x{XPC1/CALLER||Code' +
            '|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## V x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(X' +
            'PC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|C' +
            'ode=CONST(XPC1)||3XPC1} ## T [|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_xsetrange()
    begin
        Direct('c:none:xsetrange');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ': Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLE' +
            'R|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{' +
            'XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##' +
            ' T [Name: Q, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_rsetrange()
    begin
        Direct('c:none:rsetrange');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ': R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLE' +
            'R|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{' +
            'XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##' +
            ' T [Name: R, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_xsetkey()
    begin
        Direct('c:none:xsetkey');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name 2: CF|Name|0] ##  STORED XPC1/CALLER/000;XPC8' +
            '/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_rsetkey()
    begin
        Direct('c:none:rsetkey');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Name|' +
            'Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Name|Yes|0|Ye' +
            's|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name 2: CF|Name|0] ##  STORED XPC1/CALLER/000;XPC8' +
            '/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_xfg2()
    begin
        Direct('c:none:xfg2');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ': Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## SA x{XPC1/CALLER|Name: Q|' +
            'Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## AI-end x{XPC1/CALLER|Name: Q|' +
            'Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} r{XPC1/CALLER|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## T [Name: Q|Code|2] ##  STORED' +
            ' XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_rfg2()
    begin
        Direct('c:none:rfg2');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ': R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} r{XPC1/CALLER|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## SA x{XPC1/CALLER|Name: R|' +
            'Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} r{XPC1/CALLER|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## AI-end x{XPC1/CALLER|Name: R|' +
            'Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} r{XPC1/CALLER|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## T [Name: R|Code|2] ##  STORED' +
            ' XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_xreset()
    begin
        Direct('c:none:xreset');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER||Cod' +
            'e|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST' +
            '(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/' +
            'CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## T [|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_rreset()
    begin
        Direct('c:none:rreset');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER||Cod' +
            'e|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST' +
            '(XPC1)||3XPC1} r{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{XPC1/CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} r{XPC1/' +
            'CALLER||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## T [|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_xmark()
    begin
        Direct('c:none:xmark');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Cod' +
            'e|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Code|Yes|' +
            '0|Yes|NoYes|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoYes|Code=CONST(XPC1)||0} ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLER/00' +
            '0;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_rmarkedonly()
    begin
        Direct('c:none:rmarkedonly');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Mark' +
            'ed: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)' +
            '|Marked: Yes|0} ## SA x{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: C' +
            'F|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## AI-end x{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked:' +
            ' Yes|0} r{XPC1/CALLER|Marked: Yes, Name 2: CF|Code|Yes|0|Yes|YesYes|Code=CONST(XPC1)|Marked: Yes|0} ## T [Marked: Yes, Name 2: CF|Code|0] ##  STORED X' +
            'PC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_xdesc()
    begin
        Direct('c:none:xdesc');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name 2: CF|Code|No' +
            '|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoN' +
            'o|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|No|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/00' +
            '0;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_sbx()
    begin
        Direct('c:none:sbx');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V ' +
            'x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ' +
            '## SA x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1' +
            ')||0} ## AI-end x{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=' +
            'CONST(XPC1)||0} ## T [Name: Q, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_sbr()
    begin
        Direct('c:none:sbr');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V ' +
            'x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ' +
            '## SA x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1' +
            ')||0} ## AI-end x{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=' +
            'CONST(XPC1)||0} ## T [Name: R, Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_sax()
    begin
        Direct('c:none:sax');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name: Q, Name 2:' +
            ' CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name: ' +
            'Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: Q, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name: Q, Name ' +
            '2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_c_none_sar()
    begin
        Direct('c:none:sar');
        Done('OBS AI x{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{XPC' +
            '1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{XPC1/CALLER|Name' +
            ' 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{XPC1/CALLER|Name: R, Name 2:' +
            ' CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{XPC1/CALLER|Name: ' +
            'R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} r{XPC1/CALLER|Name: R, Name 2: CF|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## T [Name: R, Name ' +
            '2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setrange_xsetrange()
    begin
        Card('c:setrange:xsetrange');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SB x{/DEF|Name: ZZ' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## V x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Cod' +
            'e=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setrange_rsetrange()
    begin
        Card('c:setrange:rsetrange');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SB x{/DEF|Name: ZZ' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## V x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Cod' +
            'e=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setrange_xreset()
    begin
        Card('c:setrange:xreset');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SB x{/DEF|Name: ZZ' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST(' +
            ')||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo' +
            '|Code=CONST(XPC1)||3XPC1} ## AI-end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED' +
            ' XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setrange_rreset()
    begin
        Card('c:setrange:rreset');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SB x{/DEF|Name: ZZ' +
            '|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST(' +
            ')||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo' +
            '|Code=CONST(XPC1)||3XPC1} ## AI-end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED' +
            ' XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setrange_sbx()
    begin
        Card('c:setrange:sbx');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST()||1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||1XPC8} ## SB x{/DEF|Name: Q|' +
            'Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()|' +
            '|0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|' +
            '0|Yes|NoNo|Code=CONST(XPC1)||0} ## AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)|' +
            '|0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_fg2_xsetrange()
    begin
        Card('c:fg2:xsetrange');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB' +
            ' x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/DEF' +
            '|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## SA x{/DEF|Name: Q|Code|Yes|' +
            '2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## AI-end x{/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Cod' +
            'e=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_fg2_rsetrange()
    begin
        Card('c:fg2:rsetrange');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB' +
            ' x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/DEF' +
            '|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/DEF|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## SA x{/DEF|Name: R|Code|Yes|' +
            '2|Yes|NoNo|Code=CONST()|Name: R|0} r{XPC1/DEF|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ## AI-end x{/DEF|Name: R|Code|Yes|2|Yes|NoNo|Cod' +
            'e=CONST()|Name: R|0} r{XPC1/DEF|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: R|0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_fg2_xreset()
    begin
        Card('c:fg2:xreset');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB' +
            ' x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/DEF' +
            '||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1' +
            '} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Cod' +
            'e=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_fg2_rreset()
    begin
        Card('c:fg2:rreset');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB' +
            ' x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## V x{/DEF' +
            '||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1' +
            '} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Cod' +
            'e=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_fg2_sbx()
    begin
        Card('c:fg2:sbx');
        Done('OBS AI x{/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: ZZ|1XPC8} r{XPC1/DEF|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: ZZ|1XPC8} ## SB' +
            ' x{/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## V x{/DEF|Name: Q|Cod' +
            'e|Yes|2|Yes|NoNo|Code=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## SA x{/DEF|Name: Q|Code|Yes|2|Yes|NoNo|C' +
            'ode=CONST()|Name: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ## AI-end x{/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST()|Na' +
            'me: Q|0} r{XPC1/DEF|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC1)|Name: Q|0} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setkey_xsetrange()
    begin
        Card('c:setkey:xsetrange');
        Done('OBS AI x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF||Name|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1' +
            ')||0} ## AI-end x{/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/DEF/00' +
            '0;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setkey_rsetrange()
    begin
        Card('c:setkey:rsetrange');
        Done('OBS AI x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF||Name|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/DEF|Name: R|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Nam' +
            'e|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: R|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1' +
            ')||0} ## AI-end x{/DEF|Name: R|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC1/DEF/00' +
            '0;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_setkey_xreset()
    begin
        Card('c:setkey:xreset');
        Done('OBS AI x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF||Name|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end ' +
            'x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_setkey_rreset()
    begin
        Card('c:setkey:rreset');
        Done('OBS AI x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF||Name|Yes|0|No|NoNo|Code=C' +
            'ONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|' +
            'NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## AI-end ' +
            'x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Card_c_setkey_sbx()
    begin
        Card('c:setkey:sbx');
        Done('OBS AI x{/DEF||Name|Yes|0|No|NoNo|Code=CONST()||3XPC9} r{XPC1/DEF||Name|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC9} ## SB x{/DEF|Name: Q|Name|Yes|0|Yes|NoN' +
            'o|Code=CONST()||0} r{XPC1/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Nam' +
            'e: Q|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CO' +
            'NST(XPC1)||0} ## AI-end x{/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Name|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  STORED XPC' +
            '1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_xsetrange_xsetrange()
    begin
        Card('c:xsetrange:xsetrange');
        Done('OBS AI x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{/DEF|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1' +
            '/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo' +
            '|Code=CONST(XPC1)||0} ## AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  ST' +
            'ORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_xsetrange_rsetrange()
    begin
        Card('c:xsetrange:rsetrange');
        Done('OBS AI x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{/DEF|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1' +
            '/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo' +
            '|Code=CONST(XPC1)||0} ## AI-end x{/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  ST' +
            'ORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_xsetrange_xreset()
    begin
        Card('c:xsetrange:xreset');
        Done('OBS AI x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{/DEF|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3' +
            'XPC1} ## AI-end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/Z' +
            'Z/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_xsetrange_rreset()
    begin
        Card('c:xsetrange:rreset');
        Done('OBS AI x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{/DEF|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF' +
            '||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ## SA x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3' +
            'XPC1} ## AI-end x{/DEF||Code|Yes|0|No|NoNo|Code=CONST()||3XPC1} r{XPC1/DEF||Code|Yes|0|No|NoNo|Code=CONST(XPC1)||3XPC1} ##  STORED XPC1/DEF/000;XPC8/Z' +
            'Z/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_c_xsetrange_sbx()
    begin
        Card('c:xsetrange:sbx');
        Done('OBS AI x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SB x{/DEF|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## V x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1' +
            '/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ## SA x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo' +
            '|Code=CONST(XPC1)||0} ## AI-end x{/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST()||0} r{XPC1/DEF|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC1)||0} ##  ST' +
            'ORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_none()
    begin
        Plain('d:none:none');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/' +
            'ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_setrange_none()
    begin
        Plain('d:setrange:none');
        Done('OBS SB x{XPC8/ZZ|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} r{XPC8/ZZ|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} ## V x{XPC8/ZZ|' +
            'Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} r{XPC8/ZZ|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} ## SA x{XPC8/ZZ|Name: ZZ|Code|Ye' +
            's|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} r{XPC8/ZZ|Name: ZZ|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} ## T [Name: ZZ|Code|0|No] ##  STORED XPC8/ZZ/000' +
            ';XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_setfilter_none()
    begin
        Plain('d:setfilter:none');
        Done('OBS SB x{XPC8/ZZ|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XP' +
            'C8/ZZ|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ|Name' +
            ': A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ|Name: A*|Z*|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||2XPC8} ## T [Name: A*|Z*|Code|0|No] #' +
            '#  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_fg2_none()
    begin
        Plain('d:fg2:none');
        Done('OBS SB x{XPC8/ZZ|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} r{XPC8/ZZ|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8}' +
            ' ## V x{XPC8/ZZ|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} r{XPC8/ZZ|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} ' +
            '## SA x{XPC8/ZZ|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} r{XPC8/ZZ|Name: ZZ|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} ' +
            '## T [Name: ZZ|Code|2|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_fg2back_none()
    begin
        Plain('d:fg2back:none');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} ## V x{XPC8/ZZ||C' +
            'ode|Yes|0|No|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} ## SA x{XPC8/ZZ||Code|Yes|0|No|NoNo|' +
            'Code=CONST(XPC8)|Name: ZZ|1XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)|Name: ZZ|1XPC8} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_setkey_none()
    begin
        Plain('d:setkey:none');
        Done('OBS SB x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## V x{XPC8/ZZ||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SA x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/' +
            'ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## T [|Name|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_desc_none()
    begin
        Plain('d:desc:none');
        Done('OBS SB x{XPC8/ZZ||Code|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ||Code|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## V x{XPC8/ZZ||Code|No|0|No|NoNo|C' +
            'ode=CONST(XPC8)||2XPC9} r{XPC8/ZZ||Code|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SA x{XPC8/ZZ||Code|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ||C' +
            'ode|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_setreset_none()
    begin
        Plain('d:setreset:none');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/' +
            'ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_setrecfilter_none()
    begin
        Plain('d:setrecfilter:none');
        Done('OBS SB x{XPC8/ZZ|Code: XPC8|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} r{XPC8/ZZ|Code: XPC8|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} ## V x{XPC8' +
            '/ZZ|Code: XPC8|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} r{XPC8/ZZ|Code: XPC8|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} ## SA x{XPC8/ZZ|Code: XP' +
            'C8|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} r{XPC8/ZZ|Code: XPC8|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||1XPC8} ## T [Code: XPC8|Code|0|No] ##  STOR' +
            'ED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_mark_none()
    begin
        Plain('d:mark:none');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|N' +
            'oYes|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} r{' +
            'XPC8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_markedonly_none()
    begin
        Plain('d:markedonly:none');
        Done('OBS SB x{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} r{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC8)|Mark' +
            'ed: Yes|1XPC8} ## V x{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} r{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|YesYes|Code=CON' +
            'ST(XPC8)|Marked: Yes|1XPC8} ## SA x{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} r{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|Y' +
            'esYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} ## T [Marked: Yes|Code|0|Yes] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_xsetrange()
    begin
        Plain('d:none:xsetrange');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ|Name: Q|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SA x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)' +
            '||0} r{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T [Name: Q|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_rsetrange()
    begin
        Plain('d:none:rsetrange');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ|Name: R|Code|Yes|0' +
            '|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SA x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)' +
            '||0} r{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T [Name: R|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_xsetkey()
    begin
        Plain('d:none:xsetkey');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SA x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/' +
            'ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## T [|Name|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_rsetkey()
    begin
        Plain('d:none:rsetkey');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Name|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SA x{XPC8/ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/' +
            'ZZ||Name|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## T [|Name|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_xfg2()
    begin
        Plain('d:none:xfg2');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ|Name: Q|Code|Yes|2' +
            '|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## SA x{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Co' +
            'de=CONST(XPC8)|Name: Q|0} r{XPC8/ZZ|Name: Q|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: Q|0} ## T [Name: Q|Code|2|No] ##  STORED XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Plain_d_none_rfg2()
    begin
        Plain('d:none:rfg2');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ|Name: R|Code|Yes|2' +
            '|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} r{XPC8/ZZ|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ## SA x{XPC8/ZZ|Name: R|Code|Yes|2|Yes|NoNo|Co' +
            'de=CONST(XPC8)|Name: R|0} r{XPC8/ZZ|Name: R|Code|Yes|2|Yes|NoNo|Code=CONST(XPC8)|Name: R|0} ## T [Name: R|Code|2|No] ##  STORED XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;

    [Test]
    procedure Plain_d_none_xreset()
    begin
        Plain('d:none:xreset');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/' +
            'ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_rreset()
    begin
        Plain('d:none:rreset');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/' +
            'ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_xmark()
    begin
        Plain('d:none:xmark');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|NoY' +
            'es|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} r{XP' +
            'C8/ZZ||Code|Yes|0|No|NoYes|Code=CONST(XPC8)||2XPC8} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_rmarkedonly()
    begin
        Plain('d:none:rmarkedonly');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ|Marked: Yes|Code|Y' +
            'es|0|No|YesYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} r{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} ## SA x{XPC8/ZZ|Mark' +
            'ed: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} r{XPC8/ZZ|Marked: Yes|Code|Yes|0|No|YesYes|Code=CONST(XPC8)|Marked: Yes|1XPC8} ## T [' +
            'Marked: Yes|Code|0|Yes] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_xdesc()
    begin
        Plain('d:none:xdesc');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|No|0|No|NoNo' +
            '|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ||Code|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## SA x{XPC8/ZZ||Code|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} r{XPC8/ZZ|' +
            '|Code|No|0|No|NoNo|Code=CONST(XPC8)||2XPC9} ## T [|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_sbx()
    begin
        Plain('d:none:sbx');
        Done('OBS SB x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## V x{XPC8/ZZ|Name: Q|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SA x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CON' +
            'ST(XPC8)||0} r{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T [Name: Q|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_sbr()
    begin
        Plain('d:none:sbr');
        Done('OBS SB x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## V x{XPC8/ZZ|Name: R|Co' +
            'de|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## SA x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CON' +
            'ST(XPC8)||0} r{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T [Name: R|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_sax()
    begin
        Plain('d:none:sax');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{X' +
            'PC8/ZZ|Name: Q|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T [Name: Q|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Plain_d_none_sar()
    begin
        Plain('d:none:sar');
        Done('OBS SB x{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## V x{XPC8/ZZ||Code|Yes|0|No|NoN' +
            'o|Code=CONST(XPC8)||2XPC8} r{XPC8/ZZ||Code|Yes|0|No|NoNo|Code=CONST(XPC8)||2XPC8} ## SA x{XPC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} r{X' +
            'PC8/ZZ|Name: R|Code|Yes|0|Yes|NoNo|Code=CONST(XPC8)||0} ## T [Name: R|Code|0|No] ##  STORED XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_p_direct()
    begin
        Card('p:direct');
        Done('OBS AI x=/DEF ## PB /DEF[] ## P r=XPC1/DEF ## PA /DEF[] ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_p_cu()
    begin
        Card('p:cu');
        Done('OBS AI x=/DEF ## PB cu /DEF[] ## P r=XPC1/DEF ## PA cu /DEF[] ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Card_w()
    begin
        Card('w');
        Done('OBS W x=/W ## W x=/W ## AI-end x=/W ## AI cu /W[] ##  STORED XPC1/DEF/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_p_direct()
    begin
        Blank('p:direct');
        Done('OBS AI x=/ ## PB /[] ## P r=XPC1/ ## PA /[] ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_p_cu()
    begin
        Blank('p:cu');
        Done('OBS AI x=/ ## PB cu /[] ## P r=XPC1/ ## PA cu /[] ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Blank_w()
    begin
        Blank('w');
        Done('OBS W x=/W ## W x=/W ## AI-end x=/W ## AI cu /W[] ##  STORED XPC1//000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_p_direct()
    begin
        Direct('p:direct');
        Done('OBS AI x=XPC1/CALLER ## PB XPC1/CALLER[Name 2: CF] ## P r=XPC1/CALLER ## PA XPC1/CALLER[Name 2: CF] ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLER/00' +
            '0;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_p_cu()
    begin
        Direct('p:cu');
        Done('OBS AI x=XPC1/CALLER ## PB cu XPC1/CALLER[Name 2: CF] ## P r=XPC1/CALLER ## PA cu XPC1/CALLER[Name 2: CF] ## T [Name 2: CF|Code|0] ##  STORED XPC1/CAL' +
            'LER/000;XPC8/ZZ/000;XPC9/AA/000;');
    end;

    [Test]
    procedure Direct_w()
    begin
        Direct('w');
        Done('OBS W x=XPC1/W ## W x=XPC1/W ## AI-end x=XPC1/W ## AI cu XPC1/W[Name 2: CF] ## T [Name 2: CF|Code|0] ##  STORED XPC1/CALLER/000;XPC8/ZZ/000;XPC9/AA/00' +
            '0;');
    end;
}
