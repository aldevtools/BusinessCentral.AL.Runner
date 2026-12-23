// Moves onto rows the table lost and GoToKey misses of a row block (generated; objects of RowMoves.al). Cells are
// <page>_<rows>_<state>_<change>_<move>, with delsplit/del2/delpp/delcn/delcp/delpn naming which rows around the cursor are gone.
// Expected strings: measured on a local BC 28.5.
codeunit 94874 "RM GL"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RM Trace";
        Got: Text;

    local procedure Obs(Name: Text; V: Text)
    begin
        Got += Name + '=' + V.TrimEnd() + '|';
    end;

    local procedure Ins(No: Integer)
    var
        Line: Record "RM Line";
    begin
        Line."Head No." := 'H2';
        Line."No." := No;
        Line.Val := 'OLD';
        Line.Insert();
    end;

    local procedure Del(No: Integer)
    var
        Line: Record "RM Line";
    begin
        Line.Get('H2', No);
        Line.Delete();
    end;

    local procedure Stand(var Pg: TestPage "RM List"): Text
    var
        T: Text;
    begin
        if not TryStand(Pg, T) then
            exit('ERR ' + GetLastErrorText());
        exit(T);
    end;

    [TryFunction]
    local procedure TryStand(var Pg: TestPage "RM List"; var T: Text)
    var
        I: Integer;
    begin
        T := Pg."No.".Value();
        if Evaluate(I, T) then
            T := Format(I / 10, 0, 9);
    end;

    [TryFunction]
    local procedure TryMove(var Pg: TestPage "RM List"; Move: Text; N: Integer; var Ret: Text)
    var
        K: Integer;
    begin
        Ret := '-';
        case Move of
            'first':
                Ret := Format(Pg.First(), 0, 2);
            'next':
                Ret := Format(Pg.Next(), 0, 2);
            'prev':
                Ret := Format(Pg.Previous(), 0, 2);
            'last':
                Ret := Format(Pg.Last(), 0, 2);
            'gkh':
                Ret := Format(Pg.GoToKey('H2', 30), 0, 2);
            'gkn':
                Ret := Format(Pg.GoToKey('H2', N * 10), 0, 2);
            'new', 'newt':
                Pg.New();
            else begin
                Evaluate(K, CopyStr(Move, 3));
                Ret := Format(Pg.GoToKey('H2', K * 10), 0, 2);
            end;
        end;
    end;

    local procedure Act(var Pg: TestPage "RM List"; Move: Text; N: Integer; Name: Text)
    var
        Ret: Text;
    begin
        if not TryMove(Pg, Move, N, Ret) then
            Ret := 'ERR ' + GetLastErrorText();
        Obs(Name, Ret + ' @' + Stand(Pg) + ' ' + Log.Take());
    end;

    local procedure Cell(N: Integer; State: Text; Change: Text; Move: Text; Expected: Text)
    var
        Line: Record "RM Line";
        Pg: TestPage "RM List";
        I: Integer;
        Cur: Integer;
    begin
        Got := '';
        Line.DeleteAll();
        for I := 1 to N do
            Ins(I * 10);
        Commit();
        Log.Take();
        Pg.OpenEdit();
        Obs('open', Log.Take());
        Cur := 1;
        if CopyStr(State, 1, 1) = 'w' then
            Evaluate(Cur, CopyStr(State, 2));
        for I := 2 to Cur do
            Pg.Next();
        if State = 'last' then begin
            Pg.Last();
            Cur := N;
        end;
        Obs('state', '@' + Stand(Pg));
        Log.Take();
        case Change of
            'del5':
                Del(50);
            'delprev':
                Del((Cur - 1) * 10);
            'delcur':
                Del(Cur * 10);
            'app':
                Ins((N + 1) * 10);
            'ins':
                Ins(105);
            'del2':
                begin
                    Del((Cur + 1) * 10);
                    Del((Cur + 2) * 10);
                end;
            'delpp':
                begin
                    Del((Cur - 1) * 10);
                    Del((Cur - 2) * 10);
                end;
            'delcn':
                begin
                    Del(Cur * 10);
                    Del((Cur + 1) * 10);
                end;
            'delcp':
                begin
                    Del(Cur * 10);
                    Del((Cur - 1) * 10);
                end;
            'delsplit':
                begin
                    Del((Cur + 1) * 10);
                    Del((Cur + 5) * 10);
                end;
            'delpn':
                begin
                    Del((Cur - 1) * 10);
                    Del((Cur + 1) * 10);
                end;
            'delfirst':
                Del(10);
            'del20':
                Del(200);
            'del40':
                Del(400);
        end;
        Commit();
        Act(Pg, Move, N, 'move');
        Act(Pg, 'next', N, 'then');
        if Got <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Got);
    end;

    [Test]
    procedure L_20_last_app_gk1()
    begin
        Cell(20, 'last', 'app', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=1 @1 r1x20;r1x1;c1x20|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_20_last_del5_gk1()
    begin
        Cell(20, 'last', 'del5', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=1 @1 r1x20;r1x1;c1x20|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_20_last_none_gk1()
    begin
        Cell(20, 'last', 'none', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=1 @1 r1x20;r1x1;c1x20|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_20_open_app_gk20()
    begin
        Cell(20, 'open', 'app', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @20 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_open_del5_gk10()
    begin
        Cell(20, 'open', 'del5', 'gk10', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @10 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r4x4;c4x4;r4x4;c4x5;r6x4;r6x6;c6x4;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9|then=1 @11 r11x10;r11x11;c11x10|');
    end;

    [Test]
    procedure L_20_open_none_gk20()
    begin
        Cell(20, 'open', 'none', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @20 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w10_app_gk20()
    begin
        Cell(20, 'w10', 'app', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @20 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w10_del2_gk13()
    begin
        Cell(20, 'w10', 'del2', 'gk13', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @13 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r10x10;c10x10;r10x10;c10x11;r10x10;c10x10;r10x10;c10x12;r13x10;r13x13;c13x10|then=1 @14 r14x13;r14x14;c14x13|');
    end;

    [Test]
    procedure L_20_w10_del2_last()
    begin
        Cell(20, 'w10', 'del2', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @20 c0x0;r20x0;r20x20;c20x10|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w10_del2_next()
    begin
        Cell(20, 'w10', 'del2', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @10 r10x10;c10x10;r10x10;c10x11|then=1 @10 r10x10;c10x10;r10x10;c10x12|');
    end;

    [Test]
    procedure L_20_w10_del5_gk10()
    begin
        Cell(20, 'w10', 'del5', 'gk10', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @10 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r4x4;c4x4;r4x4;c4x5;r6x4;r6x6;c6x4;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9|then=1 @11 r11x10;r11x11;c11x10|');
    end;

    [Test]
    procedure L_20_w10_delcn_next()
    begin
        Cell(20, 'w10', 'delcn', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @9 r9x10;r9x9;c9x10|then=1 @12 r12x9;r12x12;c12x9|');
    end;

    [Test]
    procedure L_20_w10_delcn_prev()
    begin
        Cell(20, 'w10', 'delcn', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @9 r9x10;r9x9;c9x10|then=1 @9 r9x9;c9x9;r9x9;c9x10|');
    end;

    [Test]
    procedure L_20_w10_delcp_prev()
    begin
        Cell(20, 'w10', 'delcp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @8 r8x10;r8x8;c8x9|then=1 @8 r8x8;c8x8;r8x8;c8x10|');
    end;

    [Test]
    procedure L_20_w10_delcur_gk10()
    begin
        Cell(20, 'w10', 'delcur', 'gk10', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=0 @0 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r9x9;c9x9;r9x9;c9x10;r11x9;r11x11;c11x9;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r1x0;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r11x9;r11x11;c11x9;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0|then=0 @0|');
    end;

    [Test]
    procedure L_20_w10_delcur_gk20()
    begin
        Cell(20, 'w10', 'delcur', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @20 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r9x9;c9x9;r9x9;c9x10;r11x9;r11x11;c11x9;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w10_delpn_next()
    begin
        Cell(20, 'w10', 'delpn', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @10 r10x10;c10x10;r10x10;c10x11|then=1 @12 r12x10;r12x12;c12x10|');
    end;

    [Test]
    procedure L_20_w10_delpn_prev()
    begin
        Cell(20, 'w10', 'delpn', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @8 r10x10;c10x10;r8x10;r8x8;c8x9|then=1 @10 r10x8;r10x10;c10x8|');
    end;

    [Test]
    procedure L_20_w10_delpp_prev()
    begin
        Cell(20, 'w10', 'delpp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @7 r10x10;c10x10;r10x10;c10x9;r7x10;r7x7;c7x8|then=1 @10 r10x7;r10x10;c10x7|');
    end;

    [Test]
    procedure L_20_w10_delsplit_gk20()
    begin
        Cell(20, 'w10', 'delsplit', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @20 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r10x10;c10x10;r10x10;c10x11;r12x10;r12x12;c12x10;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r14x14;c14x14;r14x14;c14x15;r16x14;r16x16;c16x14;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w10_delsplit_next()
    begin
        Cell(20, 'w10', 'delsplit', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @10 r10x10;c10x10;r10x10;c10x11|then=1 @12 r12x10;r12x12;c12x10|');
    end;

    [Test]
    procedure L_20_w10_none_gk20()
    begin
        Cell(20, 'w10', 'none', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @20 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w20_app_gk20()
    begin
        Cell(20, 'w20', 'app', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=1 @20 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w20_del5_gk20()
    begin
        Cell(20, 'w20', 'del5', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=1 @20 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r4x4;c4x4;r4x4;c4x5;r6x4;r6x6;c6x4;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w20_delcur_gk20()
    begin
        Cell(20, 'w20', 'delcur', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=0 @0 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r19x19;c19x19;r19x19;c19x20;c0x0;r1x0;r1x1;c1x19;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;c0x0|then=0 @0|');
    end;

    [Test]
    procedure L_20_w20_none_gk20()
    begin
        Cell(20, 'w20', 'none', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=1 @20 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w2_delprev_prev()
    begin
        Cell(20, 'w2', 'delprev', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@2|move=1 @2 r2x2;c2x2;r2x2;c2x1|then=1 @3 r3x2;r3x3;c3x2|');
    end;

    [Test]
    procedure L_30_w21_app_gk1()
    begin
        Cell(30, 'w21', 'app', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @1 r1x21;r1x1;c1x21|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_30_w21_del5_gk1()
    begin
        Cell(30, 'w21', 'del5', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @1 r1x21;r1x1;c1x21|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_30_w21_none_gk1()
    begin
        Cell(30, 'w21', 'none', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @1 r1x21;r1x1;c1x21|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_30_w30_app_gk30()
    begin
        Cell(30, 'w30', 'app', 'gk30', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=1 @30 r1x30;r1x1;c1x30;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_30_w30_none_gk30()
    begin
        Cell(30, 'w30', 'none', 'gk30', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=1 @30 r1x30;r1x1;c1x30;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_last_delcp_prev()
    begin
        Cell(40, 'last', 'delcp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@40|move=1 @38 r38x40;r38x38;c38x39|then=1 @38 r38x38;c38x38;r38x38;c38x40|');
    end;

    [Test]
    procedure L_40_last_delpp_prev()
    begin
        Cell(40, 'last', 'delpp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@40|move=1 @37 r40x40;c40x40;r40x40;c40x39;r37x40;r37x37;c37x38|then=1 @40 r40x37;r40x40;c40x37|');
    end;

    [Test]
    procedure L_40_open_del2_gk4()
    begin
        Cell(40, 'open', 'del2', 'gk4', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @4 r1x1;c1x1;r1x1;c1x2;r1x1;c1x1;r1x1;c1x3;r4x1;r4x4;c4x1|then=1 @5 r5x4;r5x5;c5x4|');
    end;

    [Test]
    procedure L_40_open_del2_next()
    begin
        Cell(40, 'open', 'del2', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @1 r1x1;c1x1;r1x1;c1x2|then=1 @1 r1x1;c1x1;r1x1;c1x3|');
    end;

    [Test]
    procedure L_40_open_delcn_gk3()
    begin
        Cell(40, 'open', 'delcn', 'gk3', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @3 r3x1;r3x3;c3x1|then=1 @4 r4x3;r4x4;c4x3|');
    end;

    [Test]
    procedure L_40_open_delcn_next()
    begin
        Cell(40, 'open', 'delcn', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @3 r3x1;r3x3;c3x1|then=1 @4 r4x3;r4x4;c4x3|');
    end;

    [Test]
    procedure L_40_w10_delfirst_first()
    begin
        Cell(40, 'w10', 'delfirst', 'first', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @2 r10x10;c10x10;r2x10;r2x2;c2x1|then=1 @3 r3x2;r3x3;c3x2|');
    end;

    [Test]
    procedure L_40_w10_delfirst_gk1()
    begin
        Cell(40, 'w10', 'delfirst', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=0 @10 r10x10;c10x10;r2x10;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20..40x19..39;r20x40;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r40x39;r40x39;r40x40;c40x39;c0x0;r10x0;r10x10;c10x40|then=1 @11 r11x10;r11x11;c11x10|');
    end;

    [Test]
    procedure L_40_w20_del2_next()
    begin
        Cell(40, 'w20', 'del2', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=1 @20 r20x20;c20x20;r20x20;c20x21|then=1 @20 r20x20;c20x20;r20x20;c20x22|');
    end;

    [Test]
    procedure L_40_w21_del2_gk13()
    begin
        Cell(40, 'w21', 'del2', 'gk13', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @13 r1x21;r1x1;c1x21;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12|then=1 @14 r14x13;r14x14;c14x13|');
    end;

    [Test]
    procedure L_40_w21_del2_last()
    begin
        Cell(40, 'w21', 'del2', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @40 r40x21;c0x0;r40x0;r40x40;c40x21|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_w21_del2_next()
    begin
        Cell(40, 'w21', 'del2', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @21 r21x21;c21x21;r21x21;c21x22|then=1 @21 r21x21;c21x21;r21x21;c21x23|');
    end;

    [Test]
    procedure L_40_w21_del2_prev()
    begin
        Cell(40, 'w21', 'del2', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @20 r20x21;r20x20;c20x21|then=1 @21 r21x20;r21x21;c21x20|');
    end;

    [Test]
    procedure L_40_w21_delcn_next()
    begin
        Cell(40, 'w21', 'delcn', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @20 r20x21;r20x20;c20x21|then=1 @23 r23x20;r23x23;c23x20|');
    end;

    [Test]
    procedure L_40_w21_delcn_prev()
    begin
        Cell(40, 'w21', 'delcn', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @20 r20x21;r20x20;c20x21|then=1 @20 r20x20;c20x20;r20x20;c20x21|');
    end;

    [Test]
    procedure L_40_w21_delcp_next()
    begin
        Cell(40, 'w21', 'delcp', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @22 r22x21;r22x22;c22x21|then=1 @23 r23x22;r23x23;c23x22|');
    end;

    [Test]
    procedure L_40_w21_delcp_prev()
    begin
        Cell(40, 'w21', 'delcp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @19 r19x21;r19x19;c19x20|then=1 @19 r19x19;c19x19;r19x19;c19x21|');
    end;

    [Test]
    procedure L_40_w21_delcur_next()
    begin
        Cell(40, 'w21', 'delcur', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @22 r22x21;r22x22;c22x21|then=1 @23 r23x22;r23x23;c23x22|');
    end;

    [Test]
    procedure L_40_w21_delcur_prev()
    begin
        Cell(40, 'w21', 'delcur', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @20 r20x21;r20x20;c20x21|then=1 @20 r20x20;c20x20;r20x20;c20x21|');
    end;

    [Test]
    procedure L_40_w21_delpn_next()
    begin
        Cell(40, 'w21', 'delpn', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @21 r21x21;c21x21;r21x21;c21x22|then=1 @23 r23x21;r23x23;c23x21|');
    end;

    [Test]
    procedure L_40_w21_delpn_prev()
    begin
        Cell(40, 'w21', 'delpn', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @19 r21x21;c21x21;r19x21;r19x19;c19x20|then=1 @21 r21x19;r21x21;c21x19|');
    end;

    [Test]
    procedure L_40_w21_delpp_first()
    begin
        Cell(40, 'w21', 'delpp', 'first', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @1 r1x21;r1x1;c1x21|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_40_w21_delpp_next()
    begin
        Cell(40, 'w21', 'delpp', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @22 r22x21;r22x22;c22x21|then=1 @23 r23x22;r23x23;c23x22|');
    end;

    [Test]
    procedure L_40_w21_delpp_prev()
    begin
        Cell(40, 'w21', 'delpp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @18 r21x21;c21x21;r21x21;c21x20;r18x21;r18x18;c18x19|then=1 @21 r21x18;r21x21;c21x18|');
    end;

    [Test]
    procedure L_40_w21_delprev_next()
    begin
        Cell(40, 'w21', 'delprev', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @22 r22x21;r22x22;c22x21|then=1 @23 r23x22;r23x23;c23x22|');
    end;

    [Test]
    procedure L_40_w21_delprev_prev()
    begin
        Cell(40, 'w21', 'delprev', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @19 r21x21;c21x21;r19x21;r19x19;c19x20|then=1 @21 r21x19;r21x21;c21x19|');
    end;

    [Test]
    procedure L_40_w21_delsplit_gk20()
    begin
        Cell(40, 'w21', 'delsplit', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @20 r1x21;r1x1;c1x21;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19|then=1 @21 r21x20;r21x21;c21x20|');
    end;

    [Test]
    procedure L_40_w21_delsplit_next()
    begin
        Cell(40, 'w21', 'delsplit', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @21 r21x21;c21x21;r21x21;c21x22|then=1 @23 r23x21;r23x23;c23x21|');
    end;

    [Test]
    procedure L_40_w2_delcp_prev()
    begin
        Cell(40, 'w2', 'delcp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@2|move=1 @3 r3x2;r3x3;c3x2|then=1 @4 r4x3;r4x4;c4x3|');
    end;

    [Test]
    procedure L_40_w2_delprev_first()
    begin
        Cell(40, 'w2', 'delprev', 'first', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@2|move=1 @2 r2x2;c2x2;r2x2;c2x1|then=1 @3 r3x2;r3x3;c3x2|');
    end;

    [Test]
    procedure L_40_w2_delprev_gk1()
    begin
        Cell(40, 'w2', 'delprev', 'gk1', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@2|move=0 @2 r2x2;c2x2;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20..40x19..39;r20x40;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r40x39;r40x39;r40x40;c40x39;c0x0;r2x0;r2x2;c2x40|then=1 @3 r3x2;r3x3;c3x2|');
    end;

    [Test]
    procedure L_40_w3_delpp_first()
    begin
        Cell(40, 'w3', 'delpp', 'first', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@3|move=1 @3 r3x3;c3x3;r3x3;c3x1;r3x3;c3x2|then=1 @4 r4x3;r4x4;c4x3|');
    end;

    [Test]
    procedure L_40_w3_delpp_prev()
    begin
        Cell(40, 'w3', 'delpp', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@3|move=1 @3 r3x3;c3x3;r3x3;c3x2;r3x3;c3x1|then=1 @4 r4x3;r4x4;c4x3|');
    end;

    [Test]
    procedure L_20_w10_delcur_gk21()
    begin
        Cell(20, 'w10', 'delcur', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=0 @0 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r9x9;c9x9;r9x9;c9x10;r11x9;r11x11;c11x9;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r1x0;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r11x9;r11x11;c11x9;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0|then=0 @0|');
    end;

    [Test]
    procedure L_20_w20_delcur_gk21()
    begin
        Cell(20, 'w20', 'delcur', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=0 @0 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r19x19;c19x19;r19x19;c19x20;c0x0;r1x0;r1x1;c1x19;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;c0x0|then=0 @0|');
    end;

    [Test]
    procedure L_20_open_del20_gk20()
    begin
        Cell(20, 'open', 'del20', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=0 @1 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r19x19;c19x19;r19x19;c19x20;c0x0;r1x0;r1x1;c1x19|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_20_open_del20_next()
    begin
        Cell(20, 'open', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @2 r2x1;r2x2;c2x1|then=1 @3 r3x2;r3x3;c3x2|');
    end;

    [Test]
    procedure L_20_open_del20_last()
    begin
        Cell(20, 'open', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @19 c0x0;r19x0;r19x19;c19x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w19_del20_gk25()
    begin
        Cell(20, 'w19', 'del20', 'gk25', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=0 @19 r1x19;r1x1;c1x19;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r19x19;c19x19;r19x19;c19x20;c0x0;r19x0;r19x19;c19x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w19_del20_next()
    begin
        Cell(20, 'w19', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 r19x19;c19x19;r19x19;c19x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_w19_del20_last()
    begin
        Cell(20, 'w19', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 c0x0;r19x0;r19x19;c19x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_21_open_del20_gk21()
    begin
        Cell(21, 'open', 'del20', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @21 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r21x21;c21x19;r19x21;r19x19;c19x20;r21x19;r21x21;c21x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_21_w19_del20_next()
    begin
        Cell(21, 'w19', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 r21x19;r21x21;c21x19;r19x21;r19x19;c19x20|then=1 @21 r21x19;r21x21;c21x19|');
    end;

    [Test]
    procedure L_21_w19_del20_last()
    begin
        Cell(21, 'w19', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @21 r21x19;c0x0;r21x0;r21x21;c21x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_open_del20_gk30()
    begin
        Cell(40, 'open', 'del20', 'gk30', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @30 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20;r21x19;r21x21;c21x19;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29|then=1 @31 r31x30;r31x31;c31x30|');
    end;

    [Test]
    procedure L_40_open_del20_gk19()
    begin
        Cell(40, 'open', 'del20', 'gk19', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @19 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18|then=1 @19 r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20|');
    end;

    [Test]
    procedure L_40_open_del20_gk45()
    begin
        Cell(40, 'open', 'del20', 'gk45', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=0 @1 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20;r21x19;r21x21;c21x19;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r40x39;r40x39;r40x40;c40x39;c0x0;r1x0;r1x1;c1x40|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_40_open_del20_last()
    begin
        Cell(40, 'open', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @40 r2..19x1..18;r21x19;r22..40x21..39;c0x0;r40x0;r40x40;c40x1|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_w10_del20_last()
    begin
        Cell(40, 'w10', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @40 r11..19x10..18;r21x19;r22..40x21..39;c0x0;r40x0;r40x40;c40x10|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_w19_del20_next()
    begin
        Cell(40, 'w19', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20|then=1 @21 r21x19;r21x21;c21x19|');
    end;

    [Test]
    procedure L_40_w19_del20_gk21()
    begin
        Cell(40, 'w19', 'del20', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @21 r1x19;r1x1;c1x19;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20;r21x19;r21x21;c21x19|then=1 @22 r22x21;r22x22;c22x21|');
    end;

    [Test]
    procedure L_40_w19_del20_prev()
    begin
        Cell(40, 'w19', 'del20', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @18 r18x19;r18x18;c18x19|then=1 @19 r19x18;r19x19;c19x18|');
    end;

    [Test]
    procedure L_40_w30_del40_last()
    begin
        Cell(40, 'w30', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=1 @39 r31..39x30..38;c0x0;r39x0;r39x39;c39x30|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_w39_del40_next()
    begin
        Cell(40, 'w39', 'del40', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 r39x39;c39x39;r39x39;c39x40|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_w39_del40_last()
    begin
        Cell(40, 'w39', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 c0x0;r39x0;r39x39;c39x40|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_41_w21_del40_gk41()
    begin
        Cell(41, 'w21', 'del40', 'gk41', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @41 r1x21;r1x1;c1x21;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r41x39;r41x41;c41x39;r39x41;r39x39;c39x40;r41x39;r41x41;c41x39|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_41_w39_del40_next()
    begin
        Cell(41, 'w39', 'del40', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 r41x39;r41x41;c41x39;r39x41;r39x39;c39x40|then=1 @41 r41x39;r41x41;c41x39|');
    end;

    [Test]
    procedure L_41_w39_del40_last()
    begin
        Cell(41, 'w39', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @41 r41x39;c0x0;r41x0;r41x41;c41x39|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_60_w30_del40_last()
    begin
        Cell(60, 'w30', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=1 @60 r31..39x30..38;r41x39;r42..60x41..59;c0x0;r60x0;r60x60;c60x30|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_60_w30_del40_gk40()
    begin
        Cell(60, 'w30', 'del40', 'gk40', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=0 @30 r1x30;r1x1;c1x30;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r41x39;r42..60x41..59;r60x60;c60x39;r39x60;r39x39;c39x40;r41x39;r41x41;c41x39;r42x41;r42x42;c42x41;r43x42;r43x43;c43x42;r44x43;r44x44;c44x43;r45x44;r45x45;c45x44;r46x45;r46x46;c46x45;r47x46;r47x47;c47x46;r48x47;r48x48;c48x47;r49x48;r49x49;c49x48;r50x49;r50x50;c50x49;r51x50;r51x51;c51x50;r52x51;r52x52;c52x51;r53x52;r53x53;c53x52;r54x53;r54x54;c54x53;r55x54;r55x55;c55x54;r56x55;r56x56;c56x55;r57x56;r57x57;c57x56;r58x57;r58x58;c58x57;r59x58;r59x59;c59x58;r60x59;r60x59;r60x60;c60x59;c0x0;r30x0;r30x30;c30x60|then=1 @31 r31x30;r31x31;c31x30|');
    end;

    [Test]
    procedure L_60_w39_del40_next()
    begin
        Cell(60, 'w39', 'del40', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 r41x39;r42..60x41..59;r60x60;c60x39;r39x60;r39x39;c39x40|then=1 @41 r41x39;r41x41;c41x39|');
    end;

    [Test]
    procedure L_20_open_app_gk21()
    begin
        Cell(20, 'open', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=0 @1 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r1x0;r1x1;c1x20|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure L_20_w10_app_gk21()
    begin
        Cell(20, 'w10', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=0 @10 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r10x0;r10x10;c10x20|then=1 @11 r11x10;r11x11;c11x10|');
    end;

    [Test]
    procedure L_20_w20_app_gk21()
    begin
        Cell(20, 'w20', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=0 @20 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r20x0;r20x20;c20x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_20_last_app_gk21()
    begin
        Cell(20, 'last', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=0 @20 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r20x0;r20x20;c20x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure L_40_w40_del40_gk45()
    begin
        Cell(40, 'w40', 'del40', 'gk45', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@40|move=0 @0 r1x40;r1x1;c1x40;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r39x39;c39x39;r39x39;c39x40;c0x0;r1x0;r1x1;c1x39;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x1|');
    end;
}

codeunit 94875 "RM GP"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RM Trace";
        Got: Text;

    local procedure Obs(Name: Text; V: Text)
    begin
        Got += Name + '=' + V.TrimEnd() + '|';
    end;

    local procedure Ins(No: Integer)
    var
        Line: Record "RM Line";
    begin
        Line."Head No." := 'H2';
        Line."No." := No;
        Line.Val := 'OLD';
        Line.Insert();
    end;

    local procedure Del(No: Integer)
    var
        Line: Record "RM Line";
    begin
        Line.Get('H2', No);
        Line.Delete();
    end;

    local procedure Stand(var Pg: TestPage "RM Part"): Text
    var
        T: Text;
    begin
        if not TryStand(Pg, T) then
            exit('ERR ' + GetLastErrorText());
        exit(T);
    end;

    [TryFunction]
    local procedure TryStand(var Pg: TestPage "RM Part"; var T: Text)
    var
        I: Integer;
    begin
        T := Pg."No.".Value();
        if Evaluate(I, T) then
            T := Format(I / 10, 0, 9);
    end;

    [TryFunction]
    local procedure TryMove(var Pg: TestPage "RM Part"; Move: Text; N: Integer; var Ret: Text)
    var
        K: Integer;
    begin
        Ret := '-';
        case Move of
            'first':
                Ret := Format(Pg.First(), 0, 2);
            'next':
                Ret := Format(Pg.Next(), 0, 2);
            'prev':
                Ret := Format(Pg.Previous(), 0, 2);
            'last':
                Ret := Format(Pg.Last(), 0, 2);
            'gkh':
                Ret := Format(Pg.GoToKey('H2', 30), 0, 2);
            'gkn':
                Ret := Format(Pg.GoToKey('H2', N * 10), 0, 2);
            'new', 'newt':
                Pg.New();
            else begin
                Evaluate(K, CopyStr(Move, 3));
                Ret := Format(Pg.GoToKey('H2', K * 10), 0, 2);
            end;
        end;
    end;

    local procedure Act(var Pg: TestPage "RM Part"; Move: Text; N: Integer; Name: Text)
    var
        Ret: Text;
    begin
        if not TryMove(Pg, Move, N, Ret) then
            Ret := 'ERR ' + GetLastErrorText();
        Obs(Name, Ret + ' @' + Stand(Pg) + ' ' + Log.Take());
    end;

    local procedure Cell(N: Integer; State: Text; Change: Text; Move: Text; Expected: Text)
    var
        Line: Record "RM Line";
        Pg: TestPage "RM Part";
        I: Integer;
        Cur: Integer;
    begin
        Got := '';
        Line.DeleteAll();
        for I := 1 to N do
            Ins(I * 10);
        Commit();
        Log.Take();
        Pg.OpenEdit();
        Obs('open', Log.Take());
        Cur := 1;
        if CopyStr(State, 1, 1) = 'w' then
            Evaluate(Cur, CopyStr(State, 2));
        for I := 2 to Cur do
            Pg.Next();
        if State = 'last' then begin
            Pg.Last();
            Cur := N;
        end;
        Obs('state', '@' + Stand(Pg));
        Log.Take();
        case Change of
            'del5':
                Del(50);
            'delprev':
                Del((Cur - 1) * 10);
            'delcur':
                Del(Cur * 10);
            'app':
                Ins((N + 1) * 10);
            'ins':
                Ins(105);
            'del2':
                begin
                    Del((Cur + 1) * 10);
                    Del((Cur + 2) * 10);
                end;
            'delpp':
                begin
                    Del((Cur - 1) * 10);
                    Del((Cur - 2) * 10);
                end;
            'delcn':
                begin
                    Del(Cur * 10);
                    Del((Cur + 1) * 10);
                end;
            'delcp':
                begin
                    Del(Cur * 10);
                    Del((Cur - 1) * 10);
                end;
            'delsplit':
                begin
                    Del((Cur + 1) * 10);
                    Del((Cur + 5) * 10);
                end;
            'delpn':
                begin
                    Del((Cur - 1) * 10);
                    Del((Cur + 1) * 10);
                end;
            'delfirst':
                Del(10);
            'del20':
                Del(200);
            'del40':
                Del(400);
        end;
        Commit();
        Act(Pg, Move, N, 'move');
        Act(Pg, 'next', N, 'then');
        if Got <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Got);
    end;

    [Test]
    procedure P_40_w10_del2_prev()
    begin
        Cell(40, 'w10', 'del2', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @9 r9x10;r9x9;c9x10|then=1 @10 r10x9;r10x10;c10x9|');
    end;

    [Test]
    procedure P_40_w10_del2_next()
    begin
        Cell(40, 'w10', 'del2', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @10 r10x10;c10x10;r10x10;c10x11|then=1 @10 r10x10;c10x10;r10x10;c10x12|');
    end;

    [Test]
    procedure P_40_w10_delsplit_gk20()
    begin
        Cell(40, 'w10', 'delsplit', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @20 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r10x10;c10x10;r10x10;c10x11;r12x10;r12x12;c12x10;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r14x14;c14x14;r14x14;c14x15;r16x14;r16x16;c16x14;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20..40x19..39;r20x40;r20x20;c20x19|then=1 @21 r21x20;r21x21;c21x20|');
    end;

    [Test]
    procedure P_20_w10_delcur_gk10()
    begin
        Cell(20, 'w10', 'delcur', 'gk10', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=0 @0 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r9x9;c9x9;r9x9;c9x10;r11x9;r11x11;c11x9;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r1x0;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r11x9;r11x11;c11x9;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0|then=0 @0|');
    end;

    [Test]
    procedure P_20_w20_delcur_gk20()
    begin
        Cell(20, 'w20', 'delcur', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=0 @0 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r19x19;c19x19;r19x19;c19x20;c0x0;r1x0;r1x1;c1x19;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;c0x0|then=0 @0|');
    end;

    [Test]
    procedure P_40_w10_delfirst_first()
    begin
        Cell(40, 'w10', 'delfirst', 'first', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @2 r10x10;c10x10;r2x10;r2x2;c2x1|then=1 @3 r3x2;r3x3;c3x2|');
    end;

    [Test]
    procedure P_20_open_del20_gk20()
    begin
        Cell(20, 'open', 'del20', 'gk20', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=0 @1 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r19x19;c19x19;r19x19;c19x20;c0x0;r1x0;r1x1;c1x19|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure P_20_open_del20_next()
    begin
        Cell(20, 'open', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @2 r2x1;r2x2;c2x1|then=1 @3 r3x2;r3x3;c3x2|');
    end;

    [Test]
    procedure P_20_open_del20_last()
    begin
        Cell(20, 'open', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @19 c0x0;r19x0;r19x19;c19x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_20_w19_del20_gk25()
    begin
        Cell(20, 'w19', 'del20', 'gk25', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=0 @19 r1x19;r1x1;c1x19;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r19x19;c19x19;r19x19;c19x20;c0x0;r19x0;r19x19;c19x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_20_w19_del20_next()
    begin
        Cell(20, 'w19', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 r19x19;c19x19;r19x19;c19x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_20_w19_del20_last()
    begin
        Cell(20, 'w19', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 c0x0;r19x0;r19x19;c19x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_21_open_del20_gk21()
    begin
        Cell(21, 'open', 'del20', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @21 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r21x21;c21x19;r19x21;r19x19;c19x20;r21x19;r21x21;c21x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_21_w19_del20_next()
    begin
        Cell(21, 'w19', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 r21x19;r21x21;c21x19;r19x21;r19x19;c19x20|then=1 @21 r21x19;r21x21;c21x19|');
    end;

    [Test]
    procedure P_21_w19_del20_last()
    begin
        Cell(21, 'w19', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @21 r21x19;c0x0;r21x0;r21x21;c21x19|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_40_open_del20_gk30()
    begin
        Cell(40, 'open', 'del20', 'gk30', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @30 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20;r21x19;r21x21;c21x19;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29|then=1 @31 r31x30;r31x31;c31x30|');
    end;

    [Test]
    procedure P_40_open_del20_gk19()
    begin
        Cell(40, 'open', 'del20', 'gk19', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @19 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18|then=1 @19 r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20|');
    end;

    [Test]
    procedure P_40_open_del20_gk45()
    begin
        Cell(40, 'open', 'del20', 'gk45', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=0 @1 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20;r21x19;r21x21;c21x19;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r40x39;r40x39;r40x40;c40x39;c0x0;r1x0;r1x1;c1x40|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure P_40_open_del20_last()
    begin
        Cell(40, 'open', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=1 @40 r2..19x1..18;r21x19;r22..40x21..39;c0x0;r40x0;r40x40;c40x1|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_40_w10_del20_last()
    begin
        Cell(40, 'w10', 'del20', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=1 @40 r11..19x10..18;r21x19;r22..40x21..39;c0x0;r40x0;r40x40;c40x10|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_40_w19_del20_next()
    begin
        Cell(40, 'w19', 'del20', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @19 r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20|then=1 @21 r21x19;r21x21;c21x19|');
    end;

    [Test]
    procedure P_40_w19_del20_gk21()
    begin
        Cell(40, 'w19', 'del20', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @21 r1x19;r1x1;c1x19;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r21x19;r22..40x21..39;r40x40;c40x19;r19x40;r19x19;c19x20;r21x19;r21x21;c21x19|then=1 @22 r22x21;r22x22;c22x21|');
    end;

    [Test]
    procedure P_40_w19_del20_prev()
    begin
        Cell(40, 'w19', 'del20', 'prev', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@19|move=1 @18 r18x19;r18x18;c18x19|then=1 @19 r19x18;r19x19;c19x18|');
    end;

    [Test]
    procedure P_40_w30_del40_last()
    begin
        Cell(40, 'w30', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=1 @39 r31..39x30..38;c0x0;r39x0;r39x39;c39x30|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_40_w39_del40_next()
    begin
        Cell(40, 'w39', 'del40', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 r39x39;c39x39;r39x39;c39x40|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_40_w39_del40_last()
    begin
        Cell(40, 'w39', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 c0x0;r39x0;r39x39;c39x40|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_41_w21_del40_gk41()
    begin
        Cell(41, 'w21', 'del40', 'gk41', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@21|move=1 @41 r1x21;r1x1;c1x21;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r41x39;r41x41;c41x39;r39x41;r39x39;c39x40;r41x39;r41x41;c41x39|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_41_w39_del40_next()
    begin
        Cell(41, 'w39', 'del40', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 r41x39;r41x41;c41x39;r39x41;r39x39;c39x40|then=1 @41 r41x39;r41x41;c41x39|');
    end;

    [Test]
    procedure P_41_w39_del40_last()
    begin
        Cell(41, 'w39', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @41 r41x39;c0x0;r41x0;r41x41;c41x39|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_60_w30_del40_last()
    begin
        Cell(60, 'w30', 'del40', 'last', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=1 @60 r31..39x30..38;r41x39;r42..60x41..59;c0x0;r60x0;r60x60;c60x30|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_60_w30_del40_gk40()
    begin
        Cell(60, 'w30', 'del40', 'gk40', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@30|move=0 @30 r1x30;r1x1;c1x30;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r41x39;r42..60x41..59;r60x60;c60x39;r39x60;r39x39;c39x40;r41x39;r41x41;c41x39;r42x41;r42x42;c42x41;r43x42;r43x43;c43x42;r44x43;r44x44;c44x43;r45x44;r45x45;c45x44;r46x45;r46x46;c46x45;r47x46;r47x47;c47x46;r48x47;r48x48;c48x47;r49x48;r49x49;c49x48;r50x49;r50x50;c50x49;r51x50;r51x51;c51x50;r52x51;r52x52;c52x51;r53x52;r53x53;c53x52;r54x53;r54x54;c54x53;r55x54;r55x55;c55x54;r56x55;r56x56;c56x55;r57x56;r57x57;c57x56;r58x57;r58x58;c58x57;r59x58;r59x59;c59x58;r60x59;r60x59;r60x60;c60x59;c0x0;r30x0;r30x30;c30x60|then=1 @31 r31x30;r31x31;c31x30|');
    end;

    [Test]
    procedure P_60_w39_del40_next()
    begin
        Cell(60, 'w39', 'del40', 'next', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@39|move=1 @39 r41x39;r42..60x41..59;r60x60;c60x39;r39x60;r39x39;c39x40|then=1 @41 r41x39;r41x41;c41x39|');
    end;

    [Test]
    procedure P_20_open_app_gk21()
    begin
        Cell(20, 'open', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@1|move=0 @1 r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r1x0;r1x1;c1x20|then=1 @2 r2x1;r2x2;c2x1|');
    end;

    [Test]
    procedure P_20_w10_app_gk21()
    begin
        Cell(20, 'w10', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@10|move=0 @10 r1x10;r1x1;c1x10;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r10x0;r10x10;c10x20|then=1 @11 r11x10;r11x11;c11x10|');
    end;

    [Test]
    procedure P_20_w20_app_gk21()
    begin
        Cell(20, 'w20', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=0 @20 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r20x0;r20x20;c20x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_20_last_app_gk21()
    begin
        Cell(20, 'last', 'app', 'gk21', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@20|move=0 @20 r1x20;r1x1;c1x20;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;c0x0;r20x0;r20x20;c20x20|then=1 @0 c0x0|');
    end;

    [Test]
    procedure P_40_w40_del40_gk45()
    begin
        Cell(40, 'w40', 'del40', 'gk45', 'open=r1..20x0..19;r1x20;r1x1;c1x0|state=@40|move=0 @0 r1x40;r1x1;c1x40;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x19;r20x20;c20x19;r21x20;r21x21;c21x20;r22x21;r22x22;c22x21;r23x22;r23x23;c23x22;r24x23;r24x24;c24x23;r25x24;r25x25;c25x24;r26x25;r26x26;c26x25;r27x26;r27x27;c27x26;r28x27;r28x28;c28x27;r29x28;r29x29;c29x28;r30x29;r30x30;c30x29;r31x30;r31x31;c31x30;r32x31;r32x32;c32x31;r33x32;r33x33;c33x32;r34x33;r34x34;c34x33;r35x34;r35x35;c35x34;r36x35;r36x36;c36x35;r37x36;r37x37;c37x36;r38x37;r38x38;c38x37;r39x38;r39x39;c39x38;r39x39;c39x39;r39x39;c39x40;c0x0;r1x0;r1x1;c1x39;r2x1;r2x2;c2x1;r3x2;r3x3;c3x2;r4x3;r4x4;c4x3;r5x4;r5x5;c5x4;r6x5;r6x6;c6x5;r7x6;r7x7;c7x6;r8x7;r8x8;c8x7;r9x8;r9x9;c9x8;r10x9;r10x10;c10x9;r11x10;r11x11;c11x10;r12x11;r12x12;c12x11;r13x12;r13x13;c13x12;r14x13;r14x14;c14x13;r15x14;r15x15;c15x14;r16x15;r16x16;c16x15;r17x16;r17x17;c17x16;r18x17;r18x18;c18x17;r19x18;r19x19;c19x18;r20x1|');
    end;
}
