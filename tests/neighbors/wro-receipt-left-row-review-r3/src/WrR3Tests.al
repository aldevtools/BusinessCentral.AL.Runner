// What BC does when a header OnValidate runs CurrPage.Update(false) over a modal temporary page (al-runner issue 6924).
// Fixtures: WrR3Fixtures.al. Card and ListPlus behave the same. Worksheet differs from them in two shapes:
// - after the current row is deleted: Card and ListPlus stand on the first row, Worksheet on the next row, or the row before;
// - with a filter set by OnOpenPage: Card and ListPlus run one more OnAfterGetRecord, for the first row of the table.
// A page without InsertAllowed = false differs from both. Each cell records its own reads and rows.

codeunit 50110 "LT WR3 H1 Card Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;
        Phase: Integer;
        Walk: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_nochg()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_delother()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_noupd_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 B0 B0|all=A1:A1 A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,B0,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_nochg()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_insert()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1 B0|all=B1:B1 B1 S(B0,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 B0|ok=ok|res=OK:B1 || first=Yes:B0:|rows=B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_delother()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B4 B5 B1|all=B1:B1 S(B1,B2,B4,B5,) B1 A1 B1 B1 B2 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_clear()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_reset()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_noupd_clear()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1|all=B1:B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_nochg()
    begin
        Expected := 'open=:A1 A1|val=ok::A1 [A1 ]A1 A1|all=:A1 S() A1 A1|ok=ok|res=OK:A1 || first=No::|rows=|ok=ok|res=OK:A1 || next=No::|sel=TestRowNotFound::A1 v:A1|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_insmatch()
    begin
        Expected := 'open=:A1 A1|val=ok:Z0:A1 [A1 ]A1 Z0|all=Z0:Z0 S(Z0,) Z0 A1 Z0 Z0|ok=ok|res=OK: || first=Yes:Z0:|rows=Z0,|ok=ok|res=OK: || next=No:Z0:|sel=ok:Z0:v:Z0|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'insmatch');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_clear()
    begin
        Expected := 'open=:A1 A1|val=ok:A1:A1 [A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_reset()
    begin
        Expected := 'open=:A1 A1|val=ok:A1:A1 [A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_noupd_clear()
    begin
        Expected := 'open=:A1 A1|val=ok::A1 [A1 ]A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=TestRowNotFound::v:A1|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A2:[A1 ]A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|all=A2:A2 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A2:|rows=A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(10, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1|all=A2:A1 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A1:A5 [A5 ]A5 A1 A1 A2 A3 A4 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 4, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5|all=A1:A5 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:A1:B5 [B5 ]B5 A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,|ok=ok|res=OK:B4 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 9, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:B5:B5 [B5 ]B5|all=A1:B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK: || next=No:B5:|sel=ok:B5:v:B5|ok=ok|res=OK:';
        Cell(10, 9, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok::[A1 ]A1|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(1, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1|all=:S()|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delother_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5 A1 A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|all=A5:A5 A5 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A5 A1 A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|ok=ok|res=OK:A5 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_nochg_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1 A1|all=A1:A1 S(A1,) A1 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, 0, '', 'nochg');
    end;

    local procedure Cell(Count: Integer; NewWalk: Integer; OpenFilter: Code[20]; Mode: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
        Lines: Page "LT WR3 Card";
        Result: Action;
    begin
        Out := '';
        Walk := NewWalk;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Out += ' || ';
            Log.Take();
            TempLine.Reset();
            TempLine.DeleteAll();
            Fill(TempLine, Count);
            if TempLine.FindSet() then;
            Clear(Lines);
            Lines.SetMode(Mode, OpenFilter);
            Lines.SetLinesToDisplay(TempLine);
            Lines.Editable(true);
            Result := Lines.RunModal();
            Out += '|res=' + Format(Result) + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary; Count: Integer)
    var
        N: Integer;
        Half: Integer;
        Doc: Integer;
        Nr: Integer;
    begin
        Half := (Count + 1) div 2;
        for N := 1 to Count do begin
            if N <= Half then begin Doc := 1; Nr := N; end else begin Doc := 2; Nr := N - Half; end;
            TempLine.Init();
            TempLine."Document No." := 'P' + Format(Doc);
            TempLine."Line No." := Nr * 10000;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            TempLine.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryValidate(var P: TestPage "LT WR3 Card")
    begin
        P.OrderNoFld.SetValue('X');
    end;

    [TryFunction]
    local procedure TrySelect(var P: TestPage "LT WR3 Card")
    begin
        P.SelFld.SetValue(true);
    end;

    [TryFunction]
    local procedure TryOk(var P: TestPage "LT WR3 Card")
    begin
        P.OK().Invoke();
    end;

    local procedure Result(Ok: Boolean) Outcome: Text
    begin
        Outcome := 'ok';
        if not Ok then
            Outcome := GetLastErrorCode();
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 Card")
    var
        Rows: Text;
        Outcome: Text;
        I: Integer;
    begin
        if Phase = 1 then
            Out += 'open=' + P.Tag.Value() + ':' + Log.Take();
        for I := 1 to Walk do
            P.Next();
        if (Phase = 1) and (Walk > 0) then
            Out += '|walk=' + P.Tag.Value() + ':' + Log.Take();
        Outcome := Result(TryValidate(P));
        if Phase = 1 then
            Out += '|val=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        Log.Take();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Out += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Out += 'first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.Tag.Value() <> '' then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Out += '|rows=' + Rows;
                    Log.Take();
                end;
            3:
                begin
                    Out += 'next=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Outcome := Result(TrySelect(P));
                    Out += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        Outcome := Result(TryOk(P));
        Out += '|ok=' + Outcome;
    end;
}

codeunit 50111 "LT WR3 H1 ListPlus Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;
        Phase: Integer;
        Walk: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_nochg()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_delother()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_noupd_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 B0 B0|all=A1:A1 A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,B0,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_nochg()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_insert()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1 B0|all=B1:B1 B1 S(B0,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 B0|ok=ok|res=OK:B1 || first=Yes:B0:|rows=B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_delother()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B4 B5 B1|all=B1:B1 S(B1,B2,B4,B5,) B1 A1 B1 B1 B2 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_clear()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_reset()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_noupd_clear()
    begin
        Expected := 'open=B1:A1 B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1|all=B1:B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 A1 B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_nochg()
    begin
        Expected := 'open=:A1 A1|val=ok::A1 [A1 ]A1 A1|all=:A1 S() A1 A1|ok=ok|res=OK:A1 || first=No::|rows=|ok=ok|res=OK:A1 || next=No::|sel=TestRowNotFound::A1 v:A1|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_insmatch()
    begin
        Expected := 'open=:A1 A1|val=ok:Z0:A1 [A1 ]A1 Z0|all=Z0:Z0 S(Z0,) Z0 A1 Z0 Z0|ok=ok|res=OK: || first=Yes:Z0:|rows=Z0,|ok=ok|res=OK: || next=No:Z0:|sel=ok:Z0:v:Z0|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'insmatch');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_clear()
    begin
        Expected := 'open=:A1 A1|val=ok:A1:A1 [A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_reset()
    begin
        Expected := 'open=:A1 A1|val=ok:A1:A1 [A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_noupd_clear()
    begin
        Expected := 'open=:A1 A1|val=ok::A1 [A1 ]A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=TestRowNotFound::v:A1|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A2:[A1 ]A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|all=A2:A2 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A2:|rows=A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(10, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1|all=A2:A1 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A1:A5 [A5 ]A5 A1 A1 A2 A3 A4 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 4, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5|all=A1:A5 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:A1:B5 [B5 ]B5 A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,|ok=ok|res=OK:B4 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 9, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:B5:B5 [B5 ]B5|all=A1:B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK: || next=No:B5:|sel=ok:B5:v:B5|ok=ok|res=OK:';
        Cell(10, 9, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok::[A1 ]A1|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(1, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1|all=:S()|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delother_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5 A1 A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|all=A5:A5 A5 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A5 A1 A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|ok=ok|res=OK:A5 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_nochg_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1 A1|all=A1:A1 S(A1,) A1 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, 0, '', 'nochg');
    end;

    local procedure Cell(Count: Integer; NewWalk: Integer; OpenFilter: Code[20]; Mode: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
        Lines: Page "LT WR3 ListPlus";
        Result: Action;
    begin
        Out := '';
        Walk := NewWalk;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Out += ' || ';
            Log.Take();
            TempLine.Reset();
            TempLine.DeleteAll();
            Fill(TempLine, Count);
            if TempLine.FindSet() then;
            Clear(Lines);
            Lines.SetMode(Mode, OpenFilter);
            Lines.SetLinesToDisplay(TempLine);
            Lines.Editable(true);
            Result := Lines.RunModal();
            Out += '|res=' + Format(Result) + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary; Count: Integer)
    var
        N: Integer;
        Half: Integer;
        Doc: Integer;
        Nr: Integer;
    begin
        Half := (Count + 1) div 2;
        for N := 1 to Count do begin
            if N <= Half then begin Doc := 1; Nr := N; end else begin Doc := 2; Nr := N - Half; end;
            TempLine.Init();
            TempLine."Document No." := 'P' + Format(Doc);
            TempLine."Line No." := Nr * 10000;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            TempLine.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryValidate(var P: TestPage "LT WR3 ListPlus")
    begin
        P.OrderNoFld.SetValue('X');
    end;

    [TryFunction]
    local procedure TrySelect(var P: TestPage "LT WR3 ListPlus")
    begin
        P.SelFld.SetValue(true);
    end;

    [TryFunction]
    local procedure TryOk(var P: TestPage "LT WR3 ListPlus")
    begin
        P.OK().Invoke();
    end;

    local procedure Result(Ok: Boolean) Outcome: Text
    begin
        Outcome := 'ok';
        if not Ok then
            Outcome := GetLastErrorCode();
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 ListPlus")
    var
        Rows: Text;
        Outcome: Text;
        I: Integer;
    begin
        if Phase = 1 then
            Out += 'open=' + P.Tag.Value() + ':' + Log.Take();
        for I := 1 to Walk do
            P.Next();
        if (Phase = 1) and (Walk > 0) then
            Out += '|walk=' + P.Tag.Value() + ':' + Log.Take();
        Outcome := Result(TryValidate(P));
        if Phase = 1 then
            Out += '|val=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        Log.Take();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Out += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Out += 'first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.Tag.Value() <> '' then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Out += '|rows=' + Rows;
                    Log.Take();
                end;
            3:
                begin
                    Out += 'next=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Outcome := Result(TrySelect(P));
                    Out += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        Outcome := Result(TryOk(P));
        Out += '|ok=' + Outcome;
    end;
}

codeunit 50112 "LT WR3 H1 Ws Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;
        Phase: Integer;
        Walk: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_nochg()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_delother()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_noupd_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 B0 B0|all=A1:A1 A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,B0,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_nochg()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_insert()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 B0|all=B1:B1 B1 S(B0,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 B0|ok=ok|res=OK:B1 || first=Yes:B0:|rows=B0,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_delother()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B4 B5 B1|all=B1:B1 S(B1,B2,B4,B5,) B1 B1 B2 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_clear()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_reset()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_noupd_clear()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1|all=B1:B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_nochg()
    begin
        Expected := 'open=:|val=ok::[ ]|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_insmatch()
    begin
        Expected := 'open=:|val=ok:Z0:[ ] Z0|all=Z0:Z0 S(Z0,) Z0 Z0|ok=ok|res=OK: || first=Yes:Z0:|rows=Z0,|ok=ok|res=OK: || next=No:Z0:|sel=ok:Z0:v:Z0|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'insmatch');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_clear()
    begin
        Expected := 'open=:|val=ok:B5:[ ] B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=B5:B5 B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B5 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=No:B5:|sel=ok:B5:B5 v:B5|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_reset()
    begin
        Expected := 'open=:|val=ok:B5:[ ] B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=B5:B5 B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B5 B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B5 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=No:B5:|sel=ok:B5:B5 v:B5|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_noupd_clear()
    begin
        Expected := 'open=:|val=ok::[ ]|all=B5:S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B5 || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A2:[A1 ]A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|all=A2:A2 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A2:|rows=A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(10, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1|all=A2:A1 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:B1:A5 [A5 ]A5 B1 B2 B3 B4 B5 B1 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 4, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5|all=B1:A5 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) B1 B2 B3 B4 B5 B1 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:B4:B5 [B5 ]B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=B4:B4 B4 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) B4 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B4 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,|ok=ok|res=OK:B4 || next=No:B4:|sel=ok:B4:B4 v:B4|ok=ok|res=OK:';
        Cell(10, 9, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:B5:B5 [B5 ]B5|all=B4:B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B4 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK: || next=No:B5:|sel=ok:B5:v:B5|ok=ok|res=OK:';
        Cell(10, 9, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok::[A1 ]A1|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=TestRowNotFound::v:|ok=ok|res=OK:';
        Cell(1, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1|all=:S()|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delother_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|all=A5:A5 A5 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|ok=ok|res=OK:A5 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_nochg_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1 A1|all=A1:A1 S(A1,) A1 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,|ok=ok|res=OK: || next=No:A1:|sel=ok:A1:v:A1|ok=ok|res=OK:';
        Cell(1, 0, '', 'nochg');
    end;

    local procedure Cell(Count: Integer; NewWalk: Integer; OpenFilter: Code[20]; Mode: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
        Lines: Page "LT WR3 Ws";
        Result: Action;
    begin
        Out := '';
        Walk := NewWalk;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Out += ' || ';
            Log.Take();
            TempLine.Reset();
            TempLine.DeleteAll();
            Fill(TempLine, Count);
            if TempLine.FindSet() then;
            Clear(Lines);
            Lines.SetMode(Mode, OpenFilter);
            Lines.SetLinesToDisplay(TempLine);
            Lines.Editable(true);
            Result := Lines.RunModal();
            Out += '|res=' + Format(Result) + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary; Count: Integer)
    var
        N: Integer;
        Half: Integer;
        Doc: Integer;
        Nr: Integer;
    begin
        Half := (Count + 1) div 2;
        for N := 1 to Count do begin
            if N <= Half then begin Doc := 1; Nr := N; end else begin Doc := 2; Nr := N - Half; end;
            TempLine.Init();
            TempLine."Document No." := 'P' + Format(Doc);
            TempLine."Line No." := Nr * 10000;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            TempLine.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryValidate(var P: TestPage "LT WR3 Ws")
    begin
        P.OrderNoFld.SetValue('X');
    end;

    [TryFunction]
    local procedure TrySelect(var P: TestPage "LT WR3 Ws")
    begin
        P.SelFld.SetValue(true);
    end;

    [TryFunction]
    local procedure TryOk(var P: TestPage "LT WR3 Ws")
    begin
        P.OK().Invoke();
    end;

    local procedure Result(Ok: Boolean) Outcome: Text
    begin
        Outcome := 'ok';
        if not Ok then
            Outcome := GetLastErrorCode();
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 Ws")
    var
        Rows: Text;
        Outcome: Text;
        I: Integer;
    begin
        if Phase = 1 then
            Out += 'open=' + P.Tag.Value() + ':' + Log.Take();
        for I := 1 to Walk do
            P.Next();
        if (Phase = 1) and (Walk > 0) then
            Out += '|walk=' + P.Tag.Value() + ':' + Log.Take();
        Outcome := Result(TryValidate(P));
        if Phase = 1 then
            Out += '|val=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        Log.Take();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Out += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Out += 'first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.Tag.Value() <> '' then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Out += '|rows=' + Rows;
                    Log.Take();
                end;
            3:
                begin
                    Out += 'next=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Outcome := Result(TrySelect(P));
                    Out += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        Outcome := Result(TryOk(P));
        Out += '|ok=' + Outcome;
    end;
}

codeunit 50113 "LT WR3 H1 WsIns Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Expected: Text;
        Out: Text;
        Phase: Integer;
        Walk: Integer;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_nochg()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_delother()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|all=A1:A1 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A1 A1 A2 A3 A4 A5 B1 B2 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_none_noupd_insert()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1 B0 B0|all=A1:A1 A1 S(A1,A2,A3,A4,A5,B0,B1,B2,B3,B4,B5,) A1 A1 A2 A3 A4 A5 B0 B1 B2 B3 B4 B5 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,B0,,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_nochg()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_insert()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 B0|all=B1:B1 B1 S(B0,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 B0|ok=ok|res=OK:B1 || first=Yes:B0:|rows=B0,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'insert');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_delother()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B4 B5 B1|all=B1:B1 S(B1,B2,B4,B5,) B1 B1 B2 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B4,B5,,|ok=ok|res=OK: || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_clear()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_reset()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_rows_noupd_clear()
    begin
        Expected := 'open=B1:B1 B2 B3 B4 B5 B1|val=ok:B1:[B1 ]B1|all=B1:B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:B1:|rows=B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 0, 'P2', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_nochg()
    begin
        Expected := 'open=:|val=ok::[ ] |all=:S(,)  |ok=ok|res=OK: || first=Yes::|rows=|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'nochg');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_insmatch()
    begin
        Expected := 'open=:|val=ok::[ ]  Z0 |all=:S(,Z0,)   Z0 |ok=ok|res=OK: || first=Yes::|rows=|ok=ok|res=OK: || next=Yes:Z0:|sel=ok:Z0:Z0 v:Z0|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'insmatch');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_clear()
    begin
        Expected := 'open=:|val=ok::[ ]  B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=:S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,)   B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,,|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_reset()
    begin
        Expected := 'open=:|val=ok::[ ]  B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=:S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,)   B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,,|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'reset');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H1_norow_noupd_clear()
    begin
        Expected := 'open=:|val=ok::[ ]|all=:S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,)   B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK: || first=Yes::|rows=|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(10, 0, 'P9', 'noupd-clear');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A2:[A1 ]A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|all=A2:A2 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A2:|rows=A2,A3,A4,A5,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:A3:|sel=ok:A3:A3 v:A3|ok=ok|res=OK:';
        Cell(10, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_first()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|val=ok:A1:[A1 ]A1|all=A2:A1 S(A2,A3,A4,A5,B1,B2,B3,B4,B5,) A2 A3 A4 A5 B1 B2 B3 B4 B5 A2|ok=ok|res=OK: || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:A2:|sel=ok:A2:A2 v:A2|ok=ok|res=OK:';
        Cell(10, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:B1:A5 [A5 ]A5 B1 B2 B3 B4 B5 B1 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:B2:|sel=ok:B2:B2 v:B2|ok=ok|res=OK:';
        Cell(10, 4, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5|all=B1:A5 S(A1,A2,A3,A4,B1,B2,B3,B4,B5,) B1 B2 B3 B4 B5 B1 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:B4:B5 [B5 ]B5 B4 B3 B2 B1 A5 A4 A3 A2 A1|all=B4:B4 B4 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) B4 B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B4 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,,|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(10, 9, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_last()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=B5:|val=ok:B5:B5 [B5 ]B5|all=B4:B5 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,) B4 B3 B2 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B4 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,,|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(10, 9, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok::[A1 ]A1|all=:S()|ok=ok|res=OK: || first=No::|rows=|ok=ok|res=OK: || next=No::|sel=ok::v:|ok=ok|res=OK:';
        Cell(1, 0, '', 'delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_noupd_delcur_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1|all=:S()|ok=ok|res=OK: || first=Yes:A1:|rows=A1,,|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(1, 0, '', 'noupd-delcur');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_delother_middle()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|walk=A5:|val=ok:A5:A5 [A5 ]A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|all=A5:A5 A5 S(A1,A2,A3,A4,A5,B1,B2,B4,B5,) A5 A5 B1 B2 B4 B5 A5 A4 A3 A2 A1|ok=ok|res=OK:A5 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B4,B5,,|ok=ok|res=OK: || next=Yes:B1:|sel=ok:B1:B1 v:B1|ok=ok|res=OK:';
        Cell(10, 4, '', 'delother');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure H3_nochg_only()
    begin
        Expected := 'open=A1:A1|val=ok:A1:[A1 ]A1 A1|all=A1:A1 S(A1,) A1 A1|ok=ok|res=OK: || first=Yes:A1:|rows=A1,,|ok=ok|res=OK: || next=Yes::|sel=ok::v:|ok=ok|res=OK:';
        Cell(1, 0, '', 'nochg');
    end;

    local procedure Cell(Count: Integer; NewWalk: Integer; OpenFilter: Code[20]; Mode: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
        Lines: Page "LT WR3 WsIns";
        Result: Action;
    begin
        Out := '';
        Walk := NewWalk;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Out += ' || ';
            Log.Take();
            TempLine.Reset();
            TempLine.DeleteAll();
            Fill(TempLine, Count);
            if TempLine.FindSet() then;
            Clear(Lines);
            Lines.SetMode(Mode, OpenFilter);
            Lines.SetLinesToDisplay(TempLine);
            Lines.Editable(true);
            Result := Lines.RunModal();
            Out += '|res=' + Format(Result) + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary; Count: Integer)
    var
        N: Integer;
        Half: Integer;
        Doc: Integer;
        Nr: Integer;
    begin
        Half := (Count + 1) div 2;
        for N := 1 to Count do begin
            if N <= Half then begin Doc := 1; Nr := N; end else begin Doc := 2; Nr := N - Half; end;
            TempLine.Init();
            TempLine."Document No." := 'P' + Format(Doc);
            TempLine."Line No." := Nr * 10000;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            TempLine.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryValidate(var P: TestPage "LT WR3 WsIns")
    begin
        P.OrderNoFld.SetValue('X');
    end;

    [TryFunction]
    local procedure TrySelect(var P: TestPage "LT WR3 WsIns")
    begin
        P.SelFld.SetValue(true);
    end;

    [TryFunction]
    local procedure TryOk(var P: TestPage "LT WR3 WsIns")
    begin
        P.OK().Invoke();
    end;

    local procedure Result(Ok: Boolean) Outcome: Text
    begin
        Outcome := 'ok';
        if not Ok then
            Outcome := GetLastErrorCode();
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 WsIns")
    var
        Rows: Text;
        Outcome: Text;
        I: Integer;
    begin
        if Phase = 1 then
            Out += 'open=' + P.Tag.Value() + ':' + Log.Take();
        for I := 1 to Walk do
            P.Next();
        if (Phase = 1) and (Walk > 0) then
            Out += '|walk=' + P.Tag.Value() + ':' + Log.Take();
        Outcome := Result(TryValidate(P));
        if Phase = 1 then
            Out += '|val=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
        Log.Take();
        case Phase of
            1:
                begin
                    P.SelectAllAction.Invoke();
                    Out += '|all=' + P.Tag.Value() + ':' + Log.Take();
                end;
            2:
                begin
                    Out += 'first=' + Format(P.First()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if P.Tag.Value() <> '' then
                        repeat
                            Rows += P.Tag.Value() + ',';
                        until not P.Next();
                    Out += '|rows=' + Rows;
                    Log.Take();
                end;
            3:
                begin
                    Out += 'next=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    Outcome := Result(TrySelect(P));
                    Out += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        Outcome := Result(TryOk(P));
        Out += '|ok=' + Outcome;
    end;
}
