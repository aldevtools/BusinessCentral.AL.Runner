codeunit 50162 "P2 H5 agr edit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Expected: Text;
        Log: Codeunit "P2 Log";
    [Test]
    procedure H5_agr_edit_20()
    begin
        Expected := 'open:A1 A2 A3 B1 B2 B3 A1|last=ok:Yes:|go:A1=ok::|close=ok::A1';
        Cell('edit', 'last;go:A1;close');
    end;
    [Test]
    procedure H5_agr_edit_00()
    begin
        Expected := 'open:A1 A2 A3 B1 B2 B3 A1|go:A3=ok::|go:A1=ok::|close=ok::';
        Cell('edit', 'go:A3;go:A1;close');
    end;
    [Test]
    procedure H5_agr_edit_04()
    begin
        Expected := 'open:A1 A2 A3 B1 B2 B3 A1|go:A3=ok::|go:A1=ok::|tag=ok:A1:|close=ok::';
        Cell('edit', 'go:A3;go:A1;tag;close');
    end;
    [Test]
    procedure H5_agr_edit_08()
    begin
        Expected := 'open:A1 A2 A3 B1 B2 B3 A1|go:A3=ok::|go:A1=ok::|go:A1=ok::|close=ok::';
        Cell('edit', 'go:A3;go:A1;go:A1;close');
    end;
    [Test]
    procedure H5_agr_edit_19()
    begin
        Expected := 'open:A1 A2 A3 B1 B2 B3 A1|go:A1=ok::|close=ok::';
        Cell('edit', 'go:A1;close');
    end;

    local procedure Cell(OpenMode: Text; Script: Text)
    var
        P: TestPage "P2 AGR";
        Step: Text;
        Out: Text;
        Outcome: Text;
        Ret: Text;
    begin
        Fill();
        Log.Take();
        if OpenMode = 'view' then P.OpenView() else P.OpenEdit();
        Out := 'open:' + Log.Take();
        foreach Step in Script.Split(';') do begin
            Ret := '';
            if TryStep(P, Step, Ret) then
                Outcome := 'ok'
            else
                Outcome := GetLastErrorCode();
            ClearLastError();
            Out += '|' + Step + '=' + Outcome + ':' + Ret + ':' + Log.Take();
        end;
        if DelChr(Out, '>', ' ') <> Expected then
            Error('is %1', Out);
    end;

    local procedure Fill()
    var
        Line: Record "P2 Line";
        Doc: Integer;
        N: Integer;
    begin
        Line.DeleteAll();
        for Doc := 1 to 2 do
            for N := 1 to 3 do begin
                Line.Init();
                Line."Document No." := 'P' + Format(Doc);
                Line."Line No." := N * 10000;
                Line."No." := 'I' + Format(N);
                Line.Amount := Doc * 10 + N;
                Line.Tag := CopyStr('AB', Doc, 1) + Format(N);
                Line.Insert();
            end;
    end;

    [TryFunction]
    local procedure TryStep(var P: TestPage "P2 AGR"; Step: Text; var Ret: Text)
    var
        Op: Text;
        Arg: Text;
        N: Integer;
        Line: Record "P2 Line";
        Got: Text;
    begin
        Op := Step.Split(':').Get(1);
        if Step.Contains(':') then Arg := Step.Split(':').Get(2);
        case Op of
            'f': begin P.FiltFld.SetValue(Arg); end;
            'go': begin Evaluate(N, CopyStr(Arg, 2, 1)); if CopyStr(Arg, 1, 1) = 'A' then P.GoToKey('P1', N * 10000) else P.GoToKey('P2', N * 10000); end;
            'tag': Ret := P.Tag.Value();
            'hdr': Ret := P.FiltFld.Value();
            'amt': Ret := '<' + P.Amount.Value() + '><' + P.AmountBZ.Value() + '><' + P."Line No.".Value() + '><' + P."No.".Value() + '>';
            'dec': Ret := Format(P.Amount.AsDecimal());
            'first': Ret := Format(P.First());
            'last': Ret := Format(P.Last());
            'next': Ret := Format(P.Next());
            'prev': Ret := Format(P.Previous());
            'rows': begin
                    if P.First() then
                        repeat
                            Got += P.Tag.Value() + ',';
                        until not P.Next();
                    Ret := Got;
                end;
            'db': begin
                    if Line.FindSet() then
                        repeat
                            Got += Line.Tag + '/' + Line."No." + ',';
                        until Line.Next() = 0;
                    Ret := Got;
                end;
            'act': P.Noop.Invoke();
            'upd': P.Upd.Invoke();
            'new': P.New();
            'recw': P.Tag.SetValue('X1');
            'recwno': P."No.".SetValue('I9');
            'edit': P.Edit().Invoke();
            'view': P.View().Invoke();
            'expand': P.Expand(true);
            'assert': P.Tag.AssertEquals(P.Tag.Value());
            'editable': Ret := Format(P.Editable()) + Format(P.Tag.Editable()) + Format(P.Tag.Enabled()) + Format(P.Tag.Visible());
            'caption': Ret := P.Caption();
            'getfilter': Ret := P.Filter.GetFilter("No.");
            'curkey': Ret := P.Filter.CurrentKey();
            'find': Ret := Format(P.FindFirstField(P.Tag, 'B2'));
            'findn': Ret := Format(P.FindNextField(P.Tag, 'B2'));
            'findp': Ret := Format(P.FindPreviousField(P.Tag, 'A2'));
            'fs': P.Filter.SetFilter("Document No.", Arg);
            'trap': Ret := Format(P.GetValidationError());
            'close': P.Close();
            'ok': P.OK().Invoke();
        end;
    end;
}
