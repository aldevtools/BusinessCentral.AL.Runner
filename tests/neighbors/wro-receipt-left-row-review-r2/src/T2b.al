codeunit 50151 "P2 H2 Controls"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Expected: Text;
        Log: Codeunit "P2 Log";
        Out: Text;
        Steps: Text;
        Phase: Integer;
    [Test]
    [HandlerFunctions('HH')]
    procedure H2_rep()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|rep:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|all=B1:B1 S(B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1|ok=ok|res=OK: || first=Yes:B1:|rows=B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, '', 'rep:P2');
    end;
    [Test]
    [HandlerFunctions('HH')]
    procedure H2_rep_blank()
    begin
        Expected := 'open=A1:A1 A2 A3 A4 A5 B1 B2 B3 B4 B5 A1|rep:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1|rep:=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|all=B1:B1 B1 S(A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,) B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1|ok=ok|res=OK:B1 || first=Yes:A1:|rows=A1,A2,A3,A4,A5,B1,B2,B3,B4,B5,|ok=ok|res=OK:B5 || next=Yes:B2:|next2=Yes:B3:|sel=ok:B3:B3 v:B3|ok=ok|res=OK:';
        Cell(10, '', 'rep:P2;rep:');
    end;

    local procedure Cell(Count: Integer; Mode: Text; NewSteps: Text)
    var
        TempLine: Record "P2 Line" temporary;
        Lines: Page "P2 H2";
        Result: Action;
    begin
        Out := '';
        Steps := NewSteps;
        for Phase := 1 to 3 do begin
            if Phase > 1 then
                Out += ' || ';
            Log.Take();
            TempLine.Reset();
            TempLine.DeleteAll();
            Fill(TempLine, Count);
            if TempLine.FindSet() then;
            Clear(Lines);
            Lines.SetMode(Mode);
            Lines.SetLinesToDisplay(TempLine);
            Lines.Editable(true);
            Result := Lines.RunModal();
            Out += '|res=' + Format(Result) + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill(var TempLine: Record "P2 Line" temporary; Count: Integer)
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
            TempLine."No." := 'I' + Format(Nr);
            TempLine."Planned Receipt Date" := 20260120D;
            TempLine.Tag := CopyStr('AB', Doc, 1) + Format(Nr);
            if TempLine.Tag = 'A3' then TempLine."Planned Receipt Date" := 20260115D;
            if TempLine.Tag = 'B4' then TempLine."Planned Receipt Date" := 20260117D;
            TempLine.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryStep(var P: TestPage "P2 H2"; Op: Text; Arg: Text)
    var
        Days: Integer;
    begin
        case Op of
            'ord': P.OrderNoFld.SetValue(Arg);
            'date': begin Evaluate(Days, Arg); P.PlannedDateFld.SetValue(20260120D + Days); end;
            'fsno': P.Filter.SetFilter("No.", Arg);
            'goto': P.GoToKey(CopyStr(Arg, 1, 2), 30000);
            'sel': P.SelFld.SetValue(true);
            'rep': P.RepVarFld.SetValue(Arg);
            'bound': P.BoundTag.SetValue(Arg);
            'act': P.SelectAllAction.Invoke();
        end;
    end;
    [TryFunction]
    local procedure TryOk(var P: TestPage "P2 H2")
    begin
        P.OK().Invoke();
    end;
    [ModalPageHandler]
    procedure HH(var P: TestPage "P2 H2")
    var
        Step: Text;
        Outcome: Text;
        Rows: Text;
    begin
        if Phase = 1 then
            Out += 'open=' + P.Tag.Value() + ':' + Log.Take();
        foreach Step in Steps.Split(';') do
            if Step <> '' then begin
                if TryStep(P, Step.Split(':').Get(1), Step.Split(':').Get(2)) then
                    Outcome := 'ok'
                else
                    Outcome := GetLastErrorCode();
                ClearLastError();
                if Phase = 1 then
                    Out += '|' + Step + '=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
            end;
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
                    Out += '|next2=' + Format(P.Next()) + ':' + P.Tag.Value() + ':' + Log.Take();
                    if TryStep(P, 'sel', '') then
                        Outcome := 'ok'
                    else
                        Outcome := GetLastErrorCode();
                    ClearLastError();
                    Out += '|sel=' + Outcome + ':' + P.Tag.Value() + ':' + Log.Take();
                end;
        end;
        if TryOk(P) then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode();
        ClearLastError();
        Out += '|ok=' + Outcome;
    end;
}
