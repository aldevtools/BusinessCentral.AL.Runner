codeunit 50155 "P2 M1 plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Expected: Text;
        Log: Codeunit "P2 Log";
    [Test]
    procedure M_plain_edit_keep()
    begin
        Expected := 'open:C:A1|f:I1=ok::[A1 ]A1 C:A1|amt=ok:<11.00><11.00><10000><I1>:|rows=ok:A1,B1,,:C:B1 C:';
        Cell('edit', 'f:I1;amt;rows');
    end;
    [Test]
    procedure M_plain_view_keep()
    begin
        Expected := 'open:C:A1|f:I1=ok::[A1 ]A1 C:A1|amt=ok:<11.00><11.00><10000><I1>:|rows=ok:A1,B1,:C:B1';
        Cell('view', 'f:I1;amt;rows');
    end;
    [Test]
    procedure M_plain_edit_empty()
    begin
        Expected := 'open:C:A1|f:I9=ok::[A1 ]A1 C: C:|amt=ok:<0.00><><0><>:|tag=ok::|dec=ok:0:|editable=ok:YesYesYesYes:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'f:I9;amt;tag;dec;editable;rows;db');
    end;
    [Test]
    procedure M_plain_edit_two()
    begin
        Expected := 'open:C:A1|f:I2=ok::[A1 ]A1 C:A2|f:I9=ok::[A2 ]A2 C: C:|amt=ok:<0.00><><0><>:';
        Cell('edit', 'f:I2;f:I9;amt');
    end;
    [Test]
    procedure M_plain_view_empty()
    begin
        Expected := 'open:C:A1|f:I9=ok::[A1 ]A1|amt=ok:<><><><>:|tag=ok::|dec=ok:0:|editable=ok:NoNoYesYes:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('view', 'f:I9;amt;tag;dec;editable;rows;db');
    end;
    [Test]
    procedure M_plain_view_two()
    begin
        Expected := 'open:C:A1|f:I2=ok::[A1 ]A1 C:A2|f:I9=ok::[A2 ]A2|amt=ok:<><><><>:';
        Cell('view', 'f:I2;f:I9;amt');
    end;

    local procedure Cell(OpenMode: Text; Script: Text)
    var
        P: TestPage "P2 SQ";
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
    local procedure TryStep(var P: TestPage "P2 SQ"; Step: Text; var Ret: Text)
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
