codeunit 50153 "P2 H4 Earlier"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Expected: Text;
        Log: Codeunit "P2 Log";
    [Test]
    procedure H4_find_leave()
    begin
        Expected := 'open:C:A1|find=ok:Yes:C:A2 C:A3 C:B1 C:B2|f:I2=ok::[B2 ]B2 C:B2|tag=ok:B2:|next=ok:Yes:C:|tag=ok::|rows=ok:A2,B2,,:C:A2 C:B2 C:|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'find;f:I2;tag;next;tag;rows;db');
    end;
    [Test]
    procedure H4_upd_next_leave()
    begin
        Expected := 'open:C:A1|upd=ok::U C:A1|next=ok:Yes:C:A2|f:I2=ok::[A2 ]A2 C:A2|tag=ok:A2:|next=ok:Yes:C:B2|tag=ok:B2:|rows=ok:A2,B2,,:C:A2 C:B2 C:|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'upd;next;f:I2;tag;next;tag;rows;db');
    end;
    [Test]
    procedure H4_none_leave()
    begin
        Expected := 'open:C:A1|f:I2=ok::[A1 ]A1 C:A2|tag=ok:A2:|next=ok:Yes:C:B2|tag=ok:B2:|rows=ok:A2,B2,,:C:A2 C:B2 C:|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'f:I2;tag;next;tag;rows;db');
    end;
    [Test]
    procedure H4_none_empty()
    begin
        Expected := 'open:C:A1|f:I9=ok::[A1 ]A1 C: C:|tag=ok::|amt=ok:<0.00><><0><>:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'f:I9;tag;amt;rows;db');
    end;
    [Test]
    procedure H4_none_second()
    begin
        Expected := 'open:C:A1|f:I2=ok::[A1 ]A1 C:A2|f:I3=ok::[A2 ]A2 C:A3|tag=ok:A3:|rows=ok:A3,B3,,:C:B3 C:';
        Cell('edit', 'f:I2;f:I3;tag;rows');
    end;
    [Test]
    procedure H4_act_leave()
    begin
        Expected := 'open:C:A1|act=ok::A C:A1|f:I2=ok::[A1 ]A1 C:A2|tag=ok:A2:|next=ok:Yes:C:B2|tag=ok:B2:|rows=ok:A2,B2,,:C:A2 C:B2 C:|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'act;f:I2;tag;next;tag;rows;db');
    end;
    [Test]
    procedure H4_act_empty()
    begin
        Expected := 'open:C:A1|act=ok::A C:A1|f:I9=ok::[A1 ]A1 C: C:|tag=ok::|amt=ok:<0.00><><0><>:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'act;f:I9;tag;amt;rows;db');
    end;
    [Test]
    procedure H4_act_second()
    begin
        Expected := 'open:C:A1|act=ok::A C:A1|f:I2=ok::[A1 ]A1 C:A2|f:I3=ok::[A2 ]A2 C:A3|tag=ok:A3:|rows=ok:A3,B3,,:C:B3 C:';
        Cell('edit', 'act;f:I2;f:I3;tag;rows');
    end;
    [Test]
    procedure H4_upd_leave()
    begin
        Expected := 'open:C:A1|upd=ok::U C:A1|f:I2=ok::[A1 ]A1 C:A2|tag=ok:A2:|next=ok:Yes:C:B2|tag=ok:B2:|rows=ok:A2,B2,,:C:A2 C:B2 C:|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'upd;f:I2;tag;next;tag;rows;db');
    end;
    [Test]
    procedure H4_upd_empty()
    begin
        Expected := 'open:C:A1|upd=ok::U C:A1|f:I9=ok::[A1 ]A1 C: C:|tag=ok::|amt=ok:<0.00><><0><>:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'upd;f:I9;tag;amt;rows;db');
    end;
    [Test]
    procedure H4_upd_second()
    begin
        Expected := 'open:C:A1|upd=ok::U C:A1|f:I2=ok::[A1 ]A1 C:A2|f:I3=ok::[A2 ]A2 C:A3|tag=ok:A3:|rows=ok:A3,B3,,:C:B3 C:';
        Cell('edit', 'upd;f:I2;f:I3;tag;rows');
    end;
    [Test]
    procedure H4_find_empty()
    begin
        Expected := 'open:C:A1|find=ok:Yes:C:A2 C:A3 C:B1 C:B2|f:I9=ok::[B2 ]B2 C: C:|tag=ok::|amt=ok:<0.00><><0><>:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'find;f:I9;tag;amt;rows;db');
    end;
    [Test]
    procedure H4_find_second()
    begin
        Expected := 'open:C:A1|find=ok:Yes:C:A2 C:A3 C:B1 C:B2|f:I2=ok::[B2 ]B2 C:B2|f:I3=ok::[B2 ]B2 C:B3|tag=ok:B3:|rows=ok:A3,B3,,:C:A3 C:B3 C:';
        Cell('edit', 'find;f:I2;f:I3;tag;rows');
    end;
    [Test]
    procedure H4_act_tag_leave()
    begin
        Expected := 'open:C:A1|act=ok::A C:A1|tag=ok:A1:|f:I2=ok::[A1 ]A1 C:A2|tag=ok:A2:|next=ok:Yes:C:B2|tag=ok:B2:|rows=ok:A2,B2,,:C:A2 C:B2 C:|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'act;tag;f:I2;tag;next;tag;rows;db');
    end;
    [Test]
    procedure H4_act_tag_empty()
    begin
        Expected := 'open:C:A1|act=ok::A C:A1|tag=ok:A1:|f:I9=ok::[A1 ]A1 C: C:|tag=ok::|amt=ok:<0.00><><0><>:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'act;tag;f:I9;tag;amt;rows;db');
    end;
    [Test]
    procedure H4_act_tag_second()
    begin
        Expected := 'open:C:A1|act=ok::A C:A1|tag=ok:A1:|f:I2=ok::[A1 ]A1 C:A2|f:I3=ok::[A2 ]A2 C:A3|tag=ok:A3:|rows=ok:A3,B3,,:C:B3 C:';
        Cell('edit', 'act;tag;f:I2;f:I3;tag;rows');
    end;
    [Test]
    procedure H4_upd_next_empty()
    begin
        Expected := 'open:C:A1|upd=ok::U C:A1|next=ok:Yes:C:A2|f:I9=ok::[A2 ]A2 C: C:|tag=ok::|amt=ok:<0.00><><0><>:|rows=ok::|db=ok:A1/I1,A2/I2,A3/I3,B1/I1,B2/I2,B3/I3,:';
        Cell('edit', 'upd;next;f:I9;tag;amt;rows;db');
    end;
    [Test]
    procedure H4_upd_next_second()
    begin
        Expected := 'open:C:A1|upd=ok::U C:A1|next=ok:Yes:C:A2|f:I2=ok::[A2 ]A2 C:A2|f:I3=ok::[A2 ]A2 C:A3|tag=ok:A3:|rows=ok:A3,B3,,:C:B3 C:';
        Cell('edit', 'upd;next;f:I2;f:I3;tag;rows');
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
