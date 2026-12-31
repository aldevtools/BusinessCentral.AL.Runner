codeunit 50101 "R4 Env"
{
    procedure Rows()
    var
        Head: Record "R4 Head";
        Line: Record "R4 Line";
        S: Text;
        L: List of [Text];
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        L.Add('A');
        L.Add('B');
        L.Add('D');
        foreach S in L do begin
            Head."No." := S;
            Head.Txt := 'a';
            Head.Grp := 'g' + S;
            Head.Insert();
            Line."Head No." := S;
            Line."Line No." := 1;
            Line.Insert();
        end;
        Commit();
    end;

    // Mode 0: the row is deleted. Mode 1: the row leaves the filter Txt = 'a'.
    procedure Gone(Mode: Integer; No: Code[10])
    var
        Head: Record "R4 Head";
    begin
        Head.Get(No);
        if Mode = 1 then begin
            Head.Txt := 'x';
            Head.Modify();
        end else
            Head.Delete();
    end;
}

codeunit 50102 "R4 Another Table Tests"
{
    Subtype = Test;

    var
        Env: Codeunit "R4 Env";
        Log: Codeunit "R4 Log";

    local procedure T0(No: Code[10]; ToEdit: Boolean; Mode: Integer)
    var
        P: TestPage "R4 P0";
    begin
        Env.Rows();
        P.OpenEdit();
        if Mode = 1 then
            P.Filter.SetFilter(Txt, 'a');
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(Mode, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure T1(No: Code[10]; ToEdit: Boolean; Mode: Integer)
    var
        P: TestPage "R4 P1";
    begin
        Env.Rows();
        P.OpenEdit();
        if Mode = 1 then
            P.Filter.SetFilter(Txt, 'a');
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(Mode, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure T2(No: Code[10]; ToEdit: Boolean; Mode: Integer; EmptyTarget: Boolean)
    var
        P: TestPage "R4 P2";
        Line: Record "R4 Line";
    begin
        Env.Rows();
        if EmptyTarget then begin
            Line.SetRange("Head No.", 'A');
            Line.DeleteAll();
            Commit();
        end;
        P.OpenEdit();
        if Mode = 1 then
            P.Filter.SetFilter(Txt, 'a');
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(Mode, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure T3(No: Code[10]; ToEdit: Boolean; Mode: Integer)
    var
        P: TestPage "R4 P3";
    begin
        Env.Rows();
        P.OpenEdit();
        if Mode = 1 then
            P.Filter.SetFilter(Txt, 'a');
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(Mode, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure T4(No: Code[10]; ToEdit: Boolean; Mode: Integer)
    var
        P: TestPage "R4 P4";
    begin
        Env.Rows();
        P.OpenEdit();
        if Mode = 1 then
            P.Filter.SetFilter(Txt, 'a');
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(Mode, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    [Test]
    procedure V0Mid() begin T0('B', false, 0); end;
    [Test]
    procedure V1Mid() begin T1('B', false, 0); end;
    [Test]
    procedure V2Mid() begin T2('B', false, 0, false); end;
    [Test]
    procedure V3Mid() begin T3('B', false, 0); end;
    [Test]
    procedure V4Mid() begin T4('B', false, 0); end;
    [Test]
    procedure E0Mid() begin T0('B', true, 0); end;
    [Test]
    procedure E1Mid() begin T1('B', true, 0); end;
    [Test]
    procedure E2Mid() begin T2('B', true, 0, false); end;
    [Test]
    procedure E3Mid() begin T3('B', true, 0); end;
    [Test]
    procedure E4Mid() begin T4('B', true, 0); end;
    [Test]
    procedure V0Last() begin T0('D', false, 0); end;
    [Test]
    procedure V1Last() begin T1('D', false, 0); end;
    [Test]
    procedure V2Last() begin T2('D', false, 0, false); end;
    [Test]
    procedure V3Last() begin T3('D', false, 0); end;
    [Test]
    procedure V4Last() begin T4('D', false, 0); end;
    [Test]
    procedure E2Last() begin T2('D', true, 0, false); end;
    [Test]
    procedure E4Last() begin T4('D', true, 0); end;
    [Test]
    procedure V2MidTargetWithoutLines() begin T2('B', false, 0, true); end;
    [Test]
    procedure V0Out() begin T0('B', false, 1); end;
    [Test]
    procedure V1Out() begin T1('B', false, 1); end;
    [Test]
    procedure V2Out() begin T2('B', false, 1, false); end;
    [Test]
    procedure E0Out() begin T0('B', true, 1); end;
    [Test]
    procedure E1Out() begin T1('B', true, 1); end;
    [Test]
    procedure E2Out() begin T2('B', true, 1, false); end;
    [Test]
    procedure V1OutLast() begin T1('D', false, 1); end;
}

codeunit 50103 "R4 Own Table Tests"
{
    Subtype = Test;

    var
        Env: Codeunit "R4 Env";
        Log: Codeunit "R4 Log";

    local procedure NoLink(No: Code[10]; ToEdit: Boolean; Mode: Integer)
    var
        P: TestPage "R4 OwnNo";
        Before: Text;
        L: Text;
    begin
        Env.Rows();
        P.OpenEdit();
        if Mode = 1 then
            P.Filter.SetFilter(Txt, 'a');
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Before := P.U."No.".Value();
        Env.Gone(Mode, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        L := Log.Take();
        Error('log=[%1] row=%2 part=%3>%4', L, P."No.".Value(), Before, P.U."No.".Value());
    end;

    // PartOn: the unlinked part is moved to this row first; empty leaves it where it opened.
    local procedure Unlinked(No: Code[10]; PartOn: Code[10]; ToEdit: Boolean; Mode: Integer)
    var
        P: TestPage "R4 OwnNone";
        Before: Text;
        L: Text;
    begin
        Env.Rows();
        P.OpenEdit();
        if Mode = 1 then
            P.Filter.SetFilter(Txt, 'a');
        P.GoToKey(No);
        if PartOn <> '' then
            P.U.GoToKey(PartOn);
        if ToEdit then
            P.View().Invoke();
        Before := P.U."No.".Value();
        Env.Gone(Mode, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        L := Log.Take();
        Error('log=[%1] row=%2 part=%3>%4', L, P."No.".Value(), Before, P.U."No.".Value());
    end;

    local procedure GrpLink(No: Code[10]; ToEdit: Boolean)
    var
        P: TestPage "R4 OwnGrp";
        Before: Text;
        L: Text;
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Before := P.U."No.".Value();
        Env.Gone(0, No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        L := Log.Take();
        Error('log=[%1] row=%2 part=%3>%4', L, P."No.".Value(), Before, P.U."No.".Value());
    end;

    local procedure TwoUnlinked(No: Code[10])
    var
        P: TestPage "R4 OwnTwo";
        L: Text;
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey(No);
        Env.Gone(0, No);
        Log.Take();
        P.View().Invoke();
        L := Log.Take();
        Error('log=[%1] row=%2 U=%3 V=%4', L, P."No.".Value(), P.U."No.".Value(), P.V."No.".Value());
    end;

    [Test]
    procedure LinkNoV() begin NoLink('B', false, 0); end;
    [Test]
    procedure LinkNoE() begin NoLink('B', true, 0); end;
    [Test]
    procedure LinkNoFirstV() begin NoLink('A', false, 0); end;
    [Test]
    procedure LinkGrpV() begin GrpLink('B', false); end;
    [Test]
    procedure LinkGrpE() begin GrpLink('B', true); end;
    [Test]
    procedure UnlinkedOnRowV() begin Unlinked('B', 'B', false, 0); end;
    [Test]
    procedure UnlinkedOnRowE() begin Unlinked('B', 'B', true, 0); end;
    [Test]
    procedure UnlinkedFirstV() begin Unlinked('A', '', false, 0); end;
    [Test]
    procedure UnlinkedFirstE() begin Unlinked('A', '', true, 0); end;
    [Test]
    procedure UnlinkedOtherRowV() begin Unlinked('B', '', false, 0); end;
    [Test]
    procedure TwoUnlinkedFirstV() begin TwoUnlinked('A'); end;
    [Test]
    procedure OutLinkNoV() begin NoLink('B', false, 1); end;
    [Test]
    procedure OutLinkNoE() begin NoLink('B', true, 1); end;
    [Test]
    procedure OutLinkNoLastV() begin NoLink('D', false, 1); end;
    [Test]
    procedure OutUnlinkedOnRowV() begin Unlinked('B', 'B', false, 1); end;
    [Test]
    procedure OutUnlinkedOtherRowV() begin Unlinked('B', '', false, 1); end;
    [Test]
    procedure OutUnlinkedOtherRowE() begin Unlinked('B', '', true, 1); end;
}
