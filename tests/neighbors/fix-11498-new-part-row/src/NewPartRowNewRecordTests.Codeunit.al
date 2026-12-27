// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// The part's OnAfterGetCurrRecord calls CurrPage.Update(true) on the blank line inside New(). Cells:
// H1_<OnNewRecord: None, Log (no assignment), Same (Qty := Qty), Change (Qty := 9), Sub (subscriber sets Qty)>_<host>_Typed<values>.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53102 "NPX R2 NewRecord Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPX R2 Log";
        Observer: Codeunit "Probe Observer";

    local procedure Initialize(Rows: Integer; SaveArg: Boolean; Flags: Text)
    var
        Head: Record "NPX R2 Head";
        Line: Record "NPX R2 Line";
        i: Integer;
    begin
        Clear(Observer);
        Line.DeleteAll(false);
        Head.DeleteAll(false);
        Head."No." := 'H1';
        Head.Total := 1;
        Head.Insert(false);
        for i := 1 to Rows do begin
            Line.Init();
            Line."Doc No." := 'H1';
            Line."Line No." := i * 10000;
            Line.Item := 'R' + Format(i);
            Line.Qty := i;
            Line.Insert(false);
        end;
        Log.Setup(SaveArg, Flags);
    end;

    local procedure Stored(): Text
    var
        Head: Record "NPX R2 Head";
        Line: Record "NPX R2 Line";
        Result: Text;
    begin
        if Line.FindSet() then
            repeat
                Result += ' ' + Line."Doc No." + '/' + Format(Line."Line No.") + ':' + Line.Item + ':' + Format(Line.Qty);
            until Line.Next() = 0;
        if Head.FindSet() then
            repeat
                Result += ' ' + Head."No." + ':t=' + Format(Head.Total);
            until Head.Next() = 0;
        exit('rows' + Result);
    end;

    local procedure ObserveStep(Step: Text; Succeeded: Boolean)
    begin
        Observer.Observe(Step + ' ok', Format(Succeeded, 0, 9));
        if not Succeeded then
            Observer.ObserveError(Step);
        Observer.Observe(Step + ' log', Log.Take());
        Observer.Observe(Step + ' stored', Stored());
    end;

    [TryFunction]
    local procedure TryNewNone(var Host: TestPage "NPX R2 New None")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemNone(var Host: TestPage "NPX R2 New None")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyNone(var Host: TestPage "NPX R2 New None")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownNone(var Host: TestPage "NPX R2 New None"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseNone(var Host: TestPage "NPX R2 New None")
    begin
        Host.Close();
    end;

    local procedure RunNone(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 New None";
        Shown: Text;
        i: Integer;
    begin
        if NewHost then begin
            Host.OpenNew();
            Host.NoF.SetValue('H2');
        end else begin
            Host.OpenEdit();
            Host.GoToKey('H1');
        end;
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewNone(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemNone(Host));
            ObserveStep('item read', TryShownNone(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyNone(Host));
            Shown := '';
            ObserveStep('last read', TryShownNone(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseNone(Host));
    end;

    [TryFunction]
    local procedure TryNewLog(var Host: TestPage "NPX R2 New Log")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemLog(var Host: TestPage "NPX R2 New Log")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyLog(var Host: TestPage "NPX R2 New Log")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownLog(var Host: TestPage "NPX R2 New Log"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseLog(var Host: TestPage "NPX R2 New Log")
    begin
        Host.Close();
    end;

    local procedure RunLog(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 New Log";
        Shown: Text;
        i: Integer;
    begin
        if NewHost then begin
            Host.OpenNew();
            Host.NoF.SetValue('H2');
        end else begin
            Host.OpenEdit();
            Host.GoToKey('H1');
        end;
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewLog(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemLog(Host));
            ObserveStep('item read', TryShownLog(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyLog(Host));
            Shown := '';
            ObserveStep('last read', TryShownLog(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseLog(Host));
    end;

    [TryFunction]
    local procedure TryNewSame(var Host: TestPage "NPX R2 New Same")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemSame(var Host: TestPage "NPX R2 New Same")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtySame(var Host: TestPage "NPX R2 New Same")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownSame(var Host: TestPage "NPX R2 New Same"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseSame(var Host: TestPage "NPX R2 New Same")
    begin
        Host.Close();
    end;

    local procedure RunSame(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 New Same";
        Shown: Text;
        i: Integer;
    begin
        if NewHost then begin
            Host.OpenNew();
            Host.NoF.SetValue('H2');
        end else begin
            Host.OpenEdit();
            Host.GoToKey('H1');
        end;
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewSame(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemSame(Host));
            ObserveStep('item read', TryShownSame(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtySame(Host));
            Shown := '';
            ObserveStep('last read', TryShownSame(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseSame(Host));
    end;

    [TryFunction]
    local procedure TryNewChange(var Host: TestPage "NPX R2 New Change")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemChange(var Host: TestPage "NPX R2 New Change")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyChange(var Host: TestPage "NPX R2 New Change")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownChange(var Host: TestPage "NPX R2 New Change"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseChange(var Host: TestPage "NPX R2 New Change")
    begin
        Host.Close();
    end;

    local procedure RunChange(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 New Change";
        Shown: Text;
        i: Integer;
    begin
        if NewHost then begin
            Host.OpenNew();
            Host.NoF.SetValue('H2');
        end else begin
            Host.OpenEdit();
            Host.GoToKey('H1');
        end;
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewChange(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemChange(Host));
            ObserveStep('item read', TryShownChange(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyChange(Host));
            Shown := '';
            ObserveStep('last read', TryShownChange(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseChange(Host));
    end;

    [TryFunction]
    local procedure TryNewSub(var Host: TestPage "NPX R2 New Sub")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemSub(var Host: TestPage "NPX R2 New Sub")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtySub(var Host: TestPage "NPX R2 New Sub")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownSub(var Host: TestPage "NPX R2 New Sub"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseSub(var Host: TestPage "NPX R2 New Sub")
    begin
        Host.Close();
    end;

    local procedure RunSub(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 New Sub";
        Shown: Text;
        i: Integer;
    begin
        if NewHost then begin
            Host.OpenNew();
            Host.NoF.SetValue('H2');
        end else begin
            Host.OpenEdit();
            Host.GoToKey('H1');
        end;
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewSub(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemSub(Host));
            ObserveStep('item read', TryShownSub(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtySub(Host));
            Shown := '';
            ObserveStep('last read', TryShownSub(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseSub(Host));
    end;

    [Test]
    procedure H1_None_3Rows_On2_Typed1()
    begin
        Initialize(3, true, '');
        RunNone(2, 1, 1, true, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0) L.ARM L.ARM.end(0  q=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=0 item=NEW qty=0');
        Observer.Expect('close ok', 'false');
        Observer.Expect('close|text', 'The NPX R2 Line does not exist. Identification fields and values: Doc No.=''H1'',Line No.=''0''');
        Observer.Expect('close|code', 'TestWrapped');
        Observer.Expect('close log', 'L.MODR(0 NEW q=0) T.MOD(0 NEW q=0)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H1_Log_3Rows_On2_Typed1()
    begin
        Initialize(3, true, '');
        RunLog(2, 1, 1, true, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=30000) L.AGCR(0  q=0 x=0) L.ARM L.ARM.end(0  q=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=0 item=NEW qty=0');
        Observer.Expect('close ok', 'false');
        Observer.Expect('close|text', 'The NPX R2 Line does not exist. Identification fields and values: Doc No.=''H1'',Line No.=''0''');
        Observer.Expect('close|code', 'TestWrapped');
        Observer.Expect('close log', 'L.MODR(0 NEW q=0) T.MOD(0 NEW q=0)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H1_Same_0Rows_Typed1()
    begin
        Initialize(0, true, '');
        RunSame(1, 1, 1, true, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=0) L.AGCR(0  q=0 x=0) L.ARM L.ARM.end(0  q=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', 'rows H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1:t=1');
        Observer.Expect('item shown', 'line=0 item=NEW qty=0');
        Observer.Expect('close ok', 'false');
        Observer.Expect('close|text', 'The NPX R2 Line does not exist. Identification fields and values: Doc No.=''H1'',Line No.=''0''');
        Observer.Expect('close|code', 'TestWrapped');
        Observer.Expect('close log', 'L.MODR(0 NEW q=0) T.MOD(0 NEW q=0)');
        Observer.Expect('close stored', 'rows H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H1_Change_3Rows_On2_Typed1()
    begin
        Initialize(3, true, '');
        RunChange(2, 1, 1, true, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=30000) L.AGCR(0  q=9 x=0) L.ARM L.INSR(25000  q=9) T.INS(25000  q=9) L.ARM.end(25000  q=9)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/25000::9 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(25000 NEW x=) L.V.end(25000 NEW)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/25000::9 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/25000::9 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=25000 item=NEW qty=9');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=9) T.MOD(25000 NEW q=9)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/25000:NEW:9 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H1_Change_NewHost_Typed1()
    begin
        Initialize(0, true, '');
        RunChange(1, 1, 1, true, true);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=0) L.AGCR(0  q=9 x=0) L.ARM L.INSR(10000  q=9) T.INS(10000  q=9) L.ARM.end(10000  q=9) L.NEW(below=true x=10000) L.AGCR(0  q=9 x=0) L.NEW(below=true x=10000) L.AGCR(0  q=9 x=0) L.NEW(below=true x=10000) L.AGCR(0  q=9 x=0)');
        Observer.Expect('new stored', 'rows H2/10000::9 H1:t=1 H2:t=0');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', 'rows H2/10000::9 H1:t=1 H2:t=0');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H2/10000::9 H1:t=1 H2:t=0');
        Observer.Expect('item shown', 'line=0 item=NEW qty=9');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(20000 NEW q=9) T.INS(20000 NEW q=9)');
        Observer.Expect('close stored', 'rows H2/10000::9 H2/20000:NEW:9 H1:t=1 H2:t=0');
        Observer.Verify();
    end;

    [Test]
    procedure H1_Sub_0Rows_Typed2()
    begin
        Initialize(0, true, '');
        RunSub(1, 1, 2, true, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'S.NEW(below=true x=0) L.AGCR(0  q=9 x=0) L.ARM L.INSR(20000  q=9) T.INS(20000  q=9) L.ARM.end(20000  q=9)');
        Observer.Expect('new stored', 'rows H1/20000::9 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(20000 NEW x=) L.V.end(20000 NEW)');
        Observer.Expect('item stored', 'rows H1/20000::9 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/20000::9 H1:t=1');
        Observer.Expect('item shown', 'line=20000 item=NEW qty=9');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(20000 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1/20000::9 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/20000::9 H1:t=1');
        Observer.Expect('last shown', 'line=20000 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(20000 NEW q=7) T.MOD(20000 NEW q=7)');
        Observer.Expect('close stored', 'rows H1/20000:NEW:7 H1:t=1');
        Observer.Verify();
    end;
}
