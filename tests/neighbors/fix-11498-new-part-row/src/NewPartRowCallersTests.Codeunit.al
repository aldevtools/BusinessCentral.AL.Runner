// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowCallersObjects.al.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// Claim: what CurrPage.Update(true) and CurrPage.Update(false) do when the ListPart stands on a new row, by the row the part stood on before New(),
//   the number of rows, DelayedInsert, the host page type, UpdatePropagation and the caller of Update.
// Area (one test per cell, named <host>_<rows>Rows_On<row>_<caller>_Update<argument>):
//   caller: OnValidate of the first field (ItemValidate) or the second (QtyValidate), a page action of the part, OnAfterGetCurrRecord of the blank
//   new row, a procedure the host calls on the part. CardNew: the part has an OnNewRecord that assigns a field. NoDI: DelayedInsert = false.
// Follows the OnValidate cells of NewPartRowUpdateTests.Codeunit.al.
// BC versions: 27, 28, 29

codeunit 85152 "NPX Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPX Log";
        Observer: Codeunit "Probe Observer";

    local procedure Initialize(Rows: Integer; SaveArg: Boolean; Caller: Text)
    var
        Head: Record "NPX Head";
        Line: Record "NPX Line";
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
        Log.Setup(SaveArg, Caller);
    end;

    local procedure Stored(): Text
    var
        Line: Record "NPX Line";
        Result: Text;
    begin
        if Line.FindSet() then
            repeat
                Result += ' ' + Format(Line."Line No.") + ':' + Line.Item + ':' + Format(Line.Qty);
            until Line.Next() = 0;
        exit(Result);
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
    local procedure TryStandCardPlain(var Host: TestPage "NPX Host CardPlain"; Stand: Integer)
    var
        i: Integer;
    begin
        Host.Lines.First();
        for i := 2 to Stand do
            Host.Lines.Next();
    end;

    [TryFunction]
    local procedure TryNewCardPlain(var Host: TestPage "NPX Host CardPlain")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemCardPlain(var Host: TestPage "NPX Host CardPlain"; Value: Text)
    begin
        Host.Lines.ItemF.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryQtyCardPlain(var Host: TestPage "NPX Host CardPlain")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryActCardPlain(var Host: TestPage "NPX Host CardPlain"; Caller: Text)
    begin
        if Caller = 'act' then
            Host.Lines.DoUpd.Invoke()
        else
            Host.HostUpd.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseCardPlain(var Host: TestPage "NPX Host CardPlain")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryShownCardPlain(var Host: TestPage "NPX Host CardPlain"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value() + ' total=' + Host.TotalF.Value();
    end;

    local procedure ReadCardPlain(var Host: TestPage "NPX Host CardPlain"; Step: Text)
    var
        Shown: Text;
    begin
        ObserveStep(Step, TryShownCardPlain(Host, Shown));
        Observer.Observe(Step + ' shown', Shown);
    end;

    local procedure RunCardPlain(Caller: Text; Stand: Integer)
    var
        Host: TestPage "NPX Host CardPlain";
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        ObserveStep('stand', TryStandCardPlain(Host, Stand));
        if Caller = 'agcr' then
            Log.Arm();
        ObserveStep('new', TryNewCardPlain(Host));
        ObserveStep('item', TryItemCardPlain(Host, 'NEW'));
        if Caller in ['act', 'proc'] then
            ObserveStep('call', TryActCardPlain(Host, Caller));
        if Caller = 'qty' then
            ObserveStep('call', TryQtyCardPlain(Host));
        ReadCardPlain(Host, 'read');
        if Caller = 'qty' then
            ObserveStep('next', TryItemCardPlain(Host, 'NXT'))
        else
            ObserveStep('next', TryQtyCardPlain(Host));
        ReadCardPlain(Host, 'read next');
        ObserveStep('close', TryCloseCardPlain(Host));
    end;

    [TryFunction]
    local procedure TryStandCardNew(var Host: TestPage "NPX Host CardNew"; Stand: Integer)
    var
        i: Integer;
    begin
        Host.Lines.First();
        for i := 2 to Stand do
            Host.Lines.Next();
    end;

    [TryFunction]
    local procedure TryNewCardNew(var Host: TestPage "NPX Host CardNew")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemCardNew(var Host: TestPage "NPX Host CardNew"; Value: Text)
    begin
        Host.Lines.ItemF.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryQtyCardNew(var Host: TestPage "NPX Host CardNew")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryActCardNew(var Host: TestPage "NPX Host CardNew"; Caller: Text)
    begin
        if Caller = 'act' then
            Host.Lines.DoUpd.Invoke()
        else
            Host.HostUpd.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseCardNew(var Host: TestPage "NPX Host CardNew")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryShownCardNew(var Host: TestPage "NPX Host CardNew"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value() + ' total=' + Host.TotalF.Value();
    end;

    local procedure ReadCardNew(var Host: TestPage "NPX Host CardNew"; Step: Text)
    var
        Shown: Text;
    begin
        ObserveStep(Step, TryShownCardNew(Host, Shown));
        Observer.Observe(Step + ' shown', Shown);
    end;

    local procedure RunCardNew(Caller: Text; Stand: Integer)
    var
        Host: TestPage "NPX Host CardNew";
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        ObserveStep('stand', TryStandCardNew(Host, Stand));
        if Caller = 'agcr' then
            Log.Arm();
        ObserveStep('new', TryNewCardNew(Host));
        ObserveStep('item', TryItemCardNew(Host, 'NEW'));
        if Caller in ['act', 'proc'] then
            ObserveStep('call', TryActCardNew(Host, Caller));
        if Caller = 'qty' then
            ObserveStep('call', TryQtyCardNew(Host));
        ReadCardNew(Host, 'read');
        if Caller = 'qty' then
            ObserveStep('next', TryItemCardNew(Host, 'NXT'))
        else
            ObserveStep('next', TryQtyCardNew(Host));
        ReadCardNew(Host, 'read next');
        ObserveStep('close', TryCloseCardNew(Host));
    end;

    [TryFunction]
    local procedure TryStandCardNoDI(var Host: TestPage "NPX Host CardNoDI"; Stand: Integer)
    var
        i: Integer;
    begin
        Host.Lines.First();
        for i := 2 to Stand do
            Host.Lines.Next();
    end;

    [TryFunction]
    local procedure TryNewCardNoDI(var Host: TestPage "NPX Host CardNoDI")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemCardNoDI(var Host: TestPage "NPX Host CardNoDI"; Value: Text)
    begin
        Host.Lines.ItemF.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryQtyCardNoDI(var Host: TestPage "NPX Host CardNoDI")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryActCardNoDI(var Host: TestPage "NPX Host CardNoDI"; Caller: Text)
    begin
        if Caller = 'act' then
            Host.Lines.DoUpd.Invoke()
        else
            Host.HostUpd.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseCardNoDI(var Host: TestPage "NPX Host CardNoDI")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryShownCardNoDI(var Host: TestPage "NPX Host CardNoDI"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value() + ' total=' + Host.TotalF.Value();
    end;

    local procedure ReadCardNoDI(var Host: TestPage "NPX Host CardNoDI"; Step: Text)
    var
        Shown: Text;
    begin
        ObserveStep(Step, TryShownCardNoDI(Host, Shown));
        Observer.Observe(Step + ' shown', Shown);
    end;

    local procedure RunCardNoDI(Caller: Text; Stand: Integer)
    var
        Host: TestPage "NPX Host CardNoDI";
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        ObserveStep('stand', TryStandCardNoDI(Host, Stand));
        if Caller = 'agcr' then
            Log.Arm();
        ObserveStep('new', TryNewCardNoDI(Host));
        ObserveStep('item', TryItemCardNoDI(Host, 'NEW'));
        if Caller in ['act', 'proc'] then
            ObserveStep('call', TryActCardNoDI(Host, Caller));
        if Caller = 'qty' then
            ObserveStep('call', TryQtyCardNoDI(Host));
        ReadCardNoDI(Host, 'read');
        if Caller = 'qty' then
            ObserveStep('next', TryItemCardNoDI(Host, 'NXT'))
        else
            ObserveStep('next', TryQtyCardNoDI(Host));
        ReadCardNoDI(Host, 'read next');
        ObserveStep('close', TryCloseCardNoDI(Host));
    end;

    [TryFunction]
    local procedure TryStandBothPlain(var Host: TestPage "NPX Host BothPlain"; Stand: Integer)
    var
        i: Integer;
    begin
        Host.Lines.First();
        for i := 2 to Stand do
            Host.Lines.Next();
    end;

    [TryFunction]
    local procedure TryNewBothPlain(var Host: TestPage "NPX Host BothPlain")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemBothPlain(var Host: TestPage "NPX Host BothPlain"; Value: Text)
    begin
        Host.Lines.ItemF.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryQtyBothPlain(var Host: TestPage "NPX Host BothPlain")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryActBothPlain(var Host: TestPage "NPX Host BothPlain"; Caller: Text)
    begin
        if Caller = 'act' then
            Host.Lines.DoUpd.Invoke()
        else
            Host.HostUpd.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseBothPlain(var Host: TestPage "NPX Host BothPlain")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryShownBothPlain(var Host: TestPage "NPX Host BothPlain"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value() + ' total=' + Host.TotalF.Value();
    end;

    local procedure ReadBothPlain(var Host: TestPage "NPX Host BothPlain"; Step: Text)
    var
        Shown: Text;
    begin
        ObserveStep(Step, TryShownBothPlain(Host, Shown));
        Observer.Observe(Step + ' shown', Shown);
    end;

    local procedure RunBothPlain(Caller: Text; Stand: Integer)
    var
        Host: TestPage "NPX Host BothPlain";
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        ObserveStep('stand', TryStandBothPlain(Host, Stand));
        if Caller = 'agcr' then
            Log.Arm();
        ObserveStep('new', TryNewBothPlain(Host));
        ObserveStep('item', TryItemBothPlain(Host, 'NEW'));
        if Caller in ['act', 'proc'] then
            ObserveStep('call', TryActBothPlain(Host, Caller));
        if Caller = 'qty' then
            ObserveStep('call', TryQtyBothPlain(Host));
        ReadBothPlain(Host, 'read');
        if Caller = 'qty' then
            ObserveStep('next', TryItemBothPlain(Host, 'NXT'))
        else
            ObserveStep('next', TryQtyBothPlain(Host));
        ReadBothPlain(Host, 'read next');
        ObserveStep('close', TryCloseBothPlain(Host));
    end;

    [TryFunction]
    local procedure TryStandBothNoDI(var Host: TestPage "NPX Host BothNoDI"; Stand: Integer)
    var
        i: Integer;
    begin
        Host.Lines.First();
        for i := 2 to Stand do
            Host.Lines.Next();
    end;

    [TryFunction]
    local procedure TryNewBothNoDI(var Host: TestPage "NPX Host BothNoDI")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemBothNoDI(var Host: TestPage "NPX Host BothNoDI"; Value: Text)
    begin
        Host.Lines.ItemF.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryQtyBothNoDI(var Host: TestPage "NPX Host BothNoDI")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryActBothNoDI(var Host: TestPage "NPX Host BothNoDI"; Caller: Text)
    begin
        if Caller = 'act' then
            Host.Lines.DoUpd.Invoke()
        else
            Host.HostUpd.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseBothNoDI(var Host: TestPage "NPX Host BothNoDI")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryShownBothNoDI(var Host: TestPage "NPX Host BothNoDI"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value() + ' total=' + Host.TotalF.Value();
    end;

    local procedure ReadBothNoDI(var Host: TestPage "NPX Host BothNoDI"; Step: Text)
    var
        Shown: Text;
    begin
        ObserveStep(Step, TryShownBothNoDI(Host, Shown));
        Observer.Observe(Step + ' shown', Shown);
    end;

    local procedure RunBothNoDI(Caller: Text; Stand: Integer)
    var
        Host: TestPage "NPX Host BothNoDI";
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        ObserveStep('stand', TryStandBothNoDI(Host, Stand));
        if Caller = 'agcr' then
            Log.Arm();
        ObserveStep('new', TryNewBothNoDI(Host));
        ObserveStep('item', TryItemBothNoDI(Host, 'NEW'));
        if Caller in ['act', 'proc'] then
            ObserveStep('call', TryActBothNoDI(Host, Caller));
        if Caller = 'qty' then
            ObserveStep('call', TryQtyBothNoDI(Host));
        ReadBothNoDI(Host, 'read');
        if Caller = 'qty' then
            ObserveStep('next', TryItemBothNoDI(Host, 'NXT'))
        else
            ObserveStep('next', TryQtyBothNoDI(Host));
        ReadBothNoDI(Host, 'read next');
        ObserveStep('close', TryCloseBothNoDI(Host));
    end;

    [TryFunction]
    local procedure TryStandDocPlain(var Host: TestPage "NPX Host DocPlain"; Stand: Integer)
    var
        i: Integer;
    begin
        Host.Lines.First();
        for i := 2 to Stand do
            Host.Lines.Next();
    end;

    [TryFunction]
    local procedure TryNewDocPlain(var Host: TestPage "NPX Host DocPlain")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemDocPlain(var Host: TestPage "NPX Host DocPlain"; Value: Text)
    begin
        Host.Lines.ItemF.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryQtyDocPlain(var Host: TestPage "NPX Host DocPlain")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryActDocPlain(var Host: TestPage "NPX Host DocPlain"; Caller: Text)
    begin
        if Caller = 'act' then
            Host.Lines.DoUpd.Invoke()
        else
            Host.HostUpd.Invoke();
    end;

    [TryFunction]
    local procedure TryCloseDocPlain(var Host: TestPage "NPX Host DocPlain")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryShownDocPlain(var Host: TestPage "NPX Host DocPlain"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value() + ' total=' + Host.TotalF.Value();
    end;

    local procedure ReadDocPlain(var Host: TestPage "NPX Host DocPlain"; Step: Text)
    var
        Shown: Text;
    begin
        ObserveStep(Step, TryShownDocPlain(Host, Shown));
        Observer.Observe(Step + ' shown', Shown);
    end;

    local procedure RunDocPlain(Caller: Text; Stand: Integer)
    var
        Host: TestPage "NPX Host DocPlain";
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        ObserveStep('stand', TryStandDocPlain(Host, Stand));
        if Caller = 'agcr' then
            Log.Arm();
        ObserveStep('new', TryNewDocPlain(Host));
        ObserveStep('item', TryItemDocPlain(Host, 'NEW'));
        if Caller in ['act', 'proc'] then
            ObserveStep('call', TryActDocPlain(Host, Caller));
        if Caller = 'qty' then
            ObserveStep('call', TryQtyDocPlain(Host));
        ReadDocPlain(Host, 'read');
        if Caller = 'qty' then
            ObserveStep('next', TryItemDocPlain(Host, 'NXT'))
        else
            ObserveStep('next', TryQtyDocPlain(Host));
        ReadDocPlain(Host, 'read next');
        ObserveStep('close', TryCloseDocPlain(Host));
    end;

    [TryFunction]
    local procedure TryStandPlusPlain(var Host: TestPage "NPX Host PlusPlain"; Stand: Integer)
    var
        i: Integer;
    begin
        Host.Lines.First();
        for i := 2 to Stand do
            Host.Lines.Next();
    end;

    [TryFunction]
    local procedure TryNewPlusPlain(var Host: TestPage "NPX Host PlusPlain")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemPlusPlain(var Host: TestPage "NPX Host PlusPlain"; Value: Text)
    begin
        Host.Lines.ItemF.SetValue(Value);
    end;

    [TryFunction]
    local procedure TryQtyPlusPlain(var Host: TestPage "NPX Host PlusPlain")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryActPlusPlain(var Host: TestPage "NPX Host PlusPlain"; Caller: Text)
    begin
        if Caller = 'act' then
            Host.Lines.DoUpd.Invoke()
        else
            Host.HostUpd.Invoke();
    end;

    [TryFunction]
    local procedure TryClosePlusPlain(var Host: TestPage "NPX Host PlusPlain")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryShownPlusPlain(var Host: TestPage "NPX Host PlusPlain"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value() + ' total=' + Host.TotalF.Value();
    end;

    local procedure ReadPlusPlain(var Host: TestPage "NPX Host PlusPlain"; Step: Text)
    var
        Shown: Text;
    begin
        ObserveStep(Step, TryShownPlusPlain(Host, Shown));
        Observer.Observe(Step + ' shown', Shown);
    end;

    local procedure RunPlusPlain(Caller: Text; Stand: Integer)
    var
        Host: TestPage "NPX Host PlusPlain";
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        ObserveStep('stand', TryStandPlusPlain(Host, Stand));
        if Caller = 'agcr' then
            Log.Arm();
        ObserveStep('new', TryNewPlusPlain(Host));
        ObserveStep('item', TryItemPlusPlain(Host, 'NEW'));
        if Caller in ['act', 'proc'] then
            ObserveStep('call', TryActPlusPlain(Host, Caller));
        if Caller = 'qty' then
            ObserveStep('call', TryQtyPlusPlain(Host));
        ReadPlusPlain(Host, 'read');
        if Caller = 'qty' then
            ObserveStep('next', TryItemPlusPlain(Host, 'NXT'))
        else
            ObserveStep('next', TryQtyPlusPlain(Host));
        ReadPlusPlain(Host, 'read next');
        ObserveStep('close', TryClosePlusPlain(Host));
    end;

    [Test]
    procedure CardPlain_1Rows_On1_ItemValidate_UpdateFalse()
    // CLAIM: host CardPlain, 1 rows, the part on row 1 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(1, false, 'item');
        RunCardPlain('item', 1);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)');
        Observer.Expect('stand stored', ' 10000:R1:1');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(10000 R1 q=1 x=0) L.AGR(10000 R1 q=1 x=10000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=10000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(20000  q=7) T.INS(20000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On1_ItemValidate_UpdateFalse()
    // CLAIM: host CardPlain, 3 rows, the part on row 1 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunCardPlain('item', 1);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(10000 R1 q=1 x=0) L.AGR(10000 R1 q=1 x=10000) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=10000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000  q=7) T.INS(40000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On2_ItemValidate_UpdateFalse()
    // CLAIM: host CardPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunCardPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(20000 R2 q=2 x=0) L.AGR(20000 R2 q=2 x=20000) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=20000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000  q=7) T.INS(40000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On3_ItemValidate_UpdateFalse()
    // CLAIM: host CardPlain, 3 rows, the part on row 3 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunCardPlain('item', 3);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=20000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(30000 R3 q=3 x=0) L.AGR(30000 R3 q=3 x=30000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(30000 R3 q=3 x=10000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=30000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000  q=7) T.INS(40000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_5Rows_On1_ItemValidate_UpdateFalse()
    // CLAIM: host CardPlain, 5 rows, the part on row 1 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(5, false, 'item');
        RunCardPlain('item', 1);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(10000 R1 q=1 x=50000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(10000 R1 q=1 x=0) L.AGR(10000 R1 q=1 x=10000) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(10000 R1 q=1 x=50000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=10000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(60000  q=7) T.INS(60000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_5Rows_On3_ItemValidate_UpdateFalse()
    // CLAIM: host CardPlain, 5 rows, the part on row 3 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(5, false, 'item');
        RunCardPlain('item', 3);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(10000 R1 q=1 x=50000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=20000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(30000 R3 q=3 x=0) L.AGR(30000 R3 q=3 x=30000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(30000 R3 q=3 x=50000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(30000 R3 q=3 x=10000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=30000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(60000  q=7) T.INS(60000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_5Rows_On5_ItemValidate_UpdateFalse()
    // CLAIM: host CardPlain, 5 rows, the part on row 5 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(5, false, 'item');
        RunCardPlain('item', 5);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(10000 R1 q=1 x=50000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(40000 R4 q=4 x=40000) L.AGCR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(50000 R5 q=5 x=50000) L.AGCR(50000 R5 q=5 x=40000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(50000 R5 q=5 x=0) L.AGR(50000 R5 q=5 x=50000) L.AGR(40000 R4 q=4 x=50000) L.AGR(30000 R3 q=3 x=40000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(50000 R5 q=5 x=10000) L.AGR(50000 R5 q=5 x=50000) L.AGCR(50000 R5 q=5 x=50000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(60000  q=7) T.INS(60000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardNew_3Rows_On2_ItemValidate_UpdateFalse()
    // CLAIM: host CardNew, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunCardNew('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=30000) L.AGCR(0  q=9 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(20000 R2 q=2 x=0) L.AGR(20000 R2 q=2 x=20000) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=20000) L.NEW(below=true x=30000) L.AGCR(0  q=9 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=9 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000  q=7) T.INS(40000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardNew_5Rows_On5_ItemValidate_UpdateFalse()
    // CLAIM: host CardNew, 5 rows, the part on row 5 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(5, false, 'item');
        RunCardNew('item', 5);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(10000 R1 q=1 x=50000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(40000 R4 q=4 x=40000) L.AGCR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(50000 R5 q=5 x=50000) L.AGCR(50000 R5 q=5 x=40000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=50000) L.AGCR(0  q=9 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(50000 R5 q=5 x=0) L.AGR(50000 R5 q=5 x=50000) L.AGR(40000 R4 q=4 x=50000) L.AGR(30000 R3 q=3 x=40000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(50000 R5 q=5 x=10000) L.AGR(50000 R5 q=5 x=50000) L.AGCR(50000 R5 q=5 x=50000) L.NEW(below=true x=50000) L.AGCR(0  q=9 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read shown', 'line=0 item= qty=9 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(60000  q=7) T.INS(60000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On1_ItemValidate_UpdateTrue()
    // CLAIM: host CardPlain, 3 rows, the part on row 1 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunCardPlain('item', 1);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000)');
        Observer.Expect('item stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=15000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(15000 NEW q=7) L.Q.end(15000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=15000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host CardPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunCardPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.V.end(25000 NEW) L.AGR(25000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On3_ItemValidate_UpdateTrue()
    // CLAIM: host CardPlain, 3 rows, the part on row 3 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunCardPlain('item', 3);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=20000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(40000 NEW q=0) T.INS(40000 NEW q=0) L.V.end(40000 NEW) L.AGR(40000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=40000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(40000 NEW q=0 x=10000) L.AGR(40000 NEW q=0 x=40000) L.AGCR(40000 NEW q=0 x=40000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:NEW:0');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:NEW:0');
        Observer.Expect('read shown', 'line=40000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(40000 NEW q=7) L.Q.end(40000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:NEW:0');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:NEW:0');
        Observer.Expect('read next shown', 'line=40000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(40000 NEW q=7) T.MOD(40000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:NEW:7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_5Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host CardPlain, 5 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(5, true, 'item');
        RunCardPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(10000 R1 q=1 x=50000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.V.end(25000 NEW) L.AGR(25000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(25000 NEW q=0 x=50000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_5Rows_On5_ItemValidate_UpdateTrue()
    // CLAIM: host CardPlain, 5 rows, the part on row 5 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(5, true, 'item');
        RunCardPlain('item', 5);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(10000 R1 q=1 x=50000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(30000 R3 q=3 x=30000) L.AGCR(30000 R3 q=3 x=20000) L.AGR(40000 R4 q=4 x=30000) L.AGR(40000 R4 q=4 x=40000) L.AGCR(40000 R4 q=4 x=30000) L.AGR(50000 R5 q=5 x=40000) L.AGR(50000 R5 q=5 x=50000) L.AGCR(50000 R5 q=5 x=40000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(60000 NEW q=0) T.INS(60000 NEW q=0) L.V.end(60000 NEW) L.AGR(60000 NEW q=0 x=0) L.AGR(50000 R5 q=5 x=60000) L.AGR(40000 R4 q=4 x=50000) L.AGR(30000 R3 q=3 x=40000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(60000 NEW q=0 x=10000) L.AGR(60000 NEW q=0 x=60000) L.AGCR(60000 NEW q=0 x=60000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000:NEW:0');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000:NEW:0');
        Observer.Expect('read shown', 'line=60000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(60000 NEW q=7) L.Q.end(60000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000:NEW:0');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000:NEW:0');
        Observer.Expect('read next shown', 'line=60000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(60000 NEW q=7) T.MOD(60000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:R4:4 50000:R5:5 60000:NEW:7');
        Observer.Verify();
    end;


    [Test]
    procedure CardNew_3Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host CardNew, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunCardNew('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=30000) L.AGCR(0  q=9 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=9) T.INS(25000 NEW q=9) L.V.end(25000 NEW) L.AGR(25000 NEW q=9 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=9 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=9 x=10000) L.AGR(25000 NEW q=9 x=25000) L.AGCR(25000 NEW q=9 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:9 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:9 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=9 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:9 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:9 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardNoDI_3Rows_On2_QtyValidate_UpdateTrue()
    // CLAIM: host CardNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from QtyValidate.
    begin
        Initialize(3, true, 'qty');
        RunCardNoDI('qty', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('call ok', 'true');
        Observer.Expect('call log', 'L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.Q(25000 NEW q=7) L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7) L.Q.end(25000 NEW) L.AGR(25000 NEW q=7 x=20000) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=7 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=7 x=10000) L.AGR(25000 NEW q=7 x=25000) L.AGCR(25000 NEW q=7 x=25000)');
        Observer.Expect('call stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.V(25000 NXT x=NEW) L.V.end(25000 NXT)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NXT qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NXT q=7) T.MOD(25000 NXT q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NXT:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardNoDI_3Rows_On2_QtyValidate_UpdateFalse()
    // CLAIM: host CardNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from QtyValidate.
    begin
        Initialize(3, false, 'qty');
        RunCardNoDI('qty', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('call ok', 'true');
        Observer.Expect('call log', 'L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.Q(25000 NEW q=7) L.Q.end(25000 NEW) L.AGR(25000 NEW q=0 x=20000) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('call stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.V(25000 NXT x=NEW) L.V.end(25000 NXT)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NXT qty=0 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NXT q=0) T.MOD(25000 NXT q=0)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NXT:0 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardNoDI_3Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host CardNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunCardNoDI('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.V.end(25000 NEW) L.AGR(25000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardNoDI_3Rows_On2_ItemValidate_UpdateFalse()
    // CLAIM: host CardNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunCardNoDI('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(20000 R2 q=2 x=0) L.AGR(20000 R2 q=2 x=20000) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=20000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000  q=7) T.INS(40000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000::7');
        Observer.Verify();
    end;

    [Test]
    procedure BothNoDI_3Rows_On2_QtyValidate_UpdateTrue()
    // CLAIM: host BothNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from QtyValidate.
    begin
        Initialize(3, true, 'qty');
        RunBothNoDI('qty', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('call ok', 'true');
        Observer.Expect('call log', 'L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.Q(25000 NEW q=7) L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7) L.Q.end(25000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(25000 NEW q=7 x=20000) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=7 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=7 x=10000) L.AGR(25000 NEW q=7 x=25000) L.AGCR(25000 NEW q=7 x=25000)');
        Observer.Expect('call stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.V(25000 NXT x=NEW) L.V.end(25000 NXT)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NXT qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NXT q=7) T.MOD(25000 NXT q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NXT:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure BothNoDI_3Rows_On2_QtyValidate_UpdateFalse()
    // CLAIM: host BothNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from QtyValidate.
    begin
        Initialize(3, false, 'qty');
        RunBothNoDI('qty', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('call ok', 'true');
        Observer.Expect('call log', 'L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.Q(25000 NEW q=7) L.Q.end(25000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(25000 NEW q=0 x=20000) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('call stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.V(25000 NXT x=NEW) L.V.end(25000 NXT)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NXT qty=0 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NXT q=0) T.MOD(25000 NXT q=0)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NXT:0 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure BothNoDI_3Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host BothNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunBothNoDI('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.V.end(25000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(25000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure BothNoDI_3Rows_On2_ItemValidate_UpdateFalse()
    // CLAIM: host BothNoDI, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunBothNoDI('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardNoDI_3Rows_On1_QtyValidate_UpdateFalse()
    // CLAIM: host CardNoDI, 3 rows, the part on row 1 before New(), CurrPage.Update(false) from QtyValidate.
    begin
        Initialize(3, false, 'qty');
        RunCardNoDI('qty', 1);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('call ok', 'true');
        Observer.Expect('call log', 'L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.Q(15000 NEW q=7) L.Q.end(15000 NEW) L.AGR(15000 NEW q=0 x=10000) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000)');
        Observer.Expect('call stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=15000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.V(15000 NXT x=NEW) L.V.end(15000 NXT)');
        Observer.Expect('next stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 15000:NEW:0 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=15000 item=NXT qty=0 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NXT q=0) T.MOD(15000 NXT q=0)');
        Observer.Expect('close stored', ' 10000:R1:1 15000:NXT:0 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure BothPlain_3Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host BothPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunBothPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.V.end(25000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(25000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure BothPlain_3Rows_On2_ItemValidate_UpdateFalse()
    // CLAIM: host BothPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunBothPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0 NEW q=7) L.Q.end(0 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(25000 NEW q=7) T.INS(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure DocPlain_3Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host DocPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunDocPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.V.end(25000 NEW) L.AGR(25000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure DocPlain_3Rows_On2_ItemValidate_UpdateFalse()
    // CLAIM: host DocPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunDocPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(20000 R2 q=2 x=0) L.AGR(20000 R2 q=2 x=20000) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=20000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000  q=7) T.INS(40000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000::7');
        Observer.Verify();
    end;

    [Test]
    procedure PlusPlain_3Rows_On2_ItemValidate_UpdateTrue()
    // CLAIM: host PlusPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from ItemValidate.
    begin
        Initialize(3, true, 'item');
        RunPlusPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(25000 NEW q=0) T.INS(25000 NEW q=0) L.V.end(25000 NEW) L.AGR(25000 NEW q=0 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=0 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=0 x=10000) L.AGR(25000 NEW q=0 x=25000) L.AGCR(25000 NEW q=0 x=25000)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:0 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure PlusPlain_3Rows_On2_ItemValidate_UpdateFalse()
    // CLAIM: host PlusPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from ItemValidate.
    begin
        Initialize(3, false, 'item');
        RunPlusPlain('item', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(20000 R2 q=2 x=0) L.AGR(20000 R2 q=2 x=20000) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=20000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0  q=7) L.Q.end(0 )');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item= qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000  q=7) T.INS(40000  q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000::7');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On2_QtyValidate_UpdateTrue()
    // CLAIM: host CardPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from QtyValidate.
    begin
        Initialize(3, true, 'qty');
        RunCardPlain('qty', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('call ok', 'true');
        Observer.Expect('call log', 'L.Q(0 NEW q=7) L.INSR(25000 NEW q=7) T.INS(25000 NEW q=7) L.Q.end(25000 NEW) L.AGR(25000 NEW q=7 x=0) L.AGR(30000 R3 q=3 x=25000) L.AGR(25000 NEW q=7 x=30000) L.AGR(20000 R2 q=2 x=25000) L.AGR(10000 R1 q=1 x=20000) L.AGR(25000 NEW q=7 x=10000) L.AGR(25000 NEW q=7 x=25000) L.AGCR(25000 NEW q=7 x=25000)');
        Observer.Expect('call stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.V(25000 NXT x=NEW) L.V.end(25000 NXT)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NXT qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NXT q=7) T.MOD(25000 NXT q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NXT:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On2_QtyValidate_UpdateFalse()
    // CLAIM: host CardPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from QtyValidate.
    begin
        Initialize(3, false, 'qty');
        RunCardPlain('qty', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('call ok', 'true');
        Observer.Expect('call log', 'L.Q(0 NEW q=7) L.Q.end(0 NEW) L.AGR(20000 R2 q=2 x=0) L.AGR(20000 R2 q=2 x=20000) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=20000) L.AGCR(0  q=0 x=0)');
        Observer.Expect('call stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item= qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.V(0 NXT x=) L.V.end(0 NXT)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item=NXT qty=0 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(40000 NXT q=0) T.INS(40000 NXT q=0)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3 40000:NXT:0');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On2_PartAGCR_UpdateTrue()
    // CLAIM: host CardPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from PartAGCR.
    begin
        Initialize(3, true, 'agcr');
        RunCardPlain('agcr', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0) L.ARM L.ARM.end(0 )');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0 NEW q=7) L.Q.end(0 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'false');
        Observer.Expect('close|text', 'The NPX Line does not exist. Identification fields and values: Doc No.=''H1'',Line No.=''0''');
        Observer.Expect('close|code', 'TestWrapped');
        Observer.Expect('close log', 'L.MODR(0 NEW q=7) T.MOD(0 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardPlain_3Rows_On2_PartAGCR_UpdateFalse()
    // CLAIM: host CardPlain, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from PartAGCR.
    begin
        Initialize(3, false, 'agcr');
        RunCardPlain('agcr', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0) L.ARM L.ARM.end(0 )');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item=NEW qty=0 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0 NEW q=7) L.Q.end(0 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(25000 NEW q=7) T.INS(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardNew_3Rows_On2_PartAGCR_UpdateTrue()
    // CLAIM: host CardNew, 3 rows, the part on row 2 before New(), CurrPage.Update(true) from PartAGCR.
    begin
        Initialize(3, true, 'agcr');
        RunCardNew('agcr', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=30000) L.AGCR(0  q=9 x=0) L.ARM L.INSR(25000  q=9) T.INS(25000  q=9) L.ARM.end(25000 )');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 25000::9 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(25000 NEW x=) L.V.end(25000 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 25000::9 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 25000::9 30000:R3:3');
        Observer.Expect('read shown', 'line=25000 item=NEW qty=9 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(25000 NEW q=7) L.Q.end(25000 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 25000::9 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 25000::9 30000:R3:3');
        Observer.Expect('read next shown', 'line=25000 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(25000 NEW q=7) T.MOD(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

    [Test]
    procedure CardNew_3Rows_On2_PartAGCR_UpdateFalse()
    // CLAIM: host CardNew, 3 rows, the part on row 2 before New(), CurrPage.Update(false) from PartAGCR.
    begin
        Initialize(3, false, 'agcr');
        RunCardNew('agcr', 2);
        Observer.Expect('stand ok', 'true');
        Observer.Expect('stand log', 'H.AGR(t=1 x.t=0) H.AGCR(t=1 x.t=0) L.AGR(10000 R1 q=1 x=0) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=0) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=10000)');
        Observer.Expect('stand stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.NEW(below=true x=30000) L.AGCR(0  q=9 x=0) L.ARM L.ARM.end(0 )');
        Observer.Expect('new stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW)');
        Observer.Expect('item stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read ok', 'true');
        Observer.Expect('read log', '');
        Observer.Expect('read stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read shown', 'line=0 item=NEW qty=9 total=1');
        Observer.Expect('next ok', 'true');
        Observer.Expect('next log', 'L.Q(0 NEW q=7) L.Q.end(0 NEW)');
        Observer.Expect('next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next ok', 'true');
        Observer.Expect('read next log', '');
        Observer.Expect('read next stored', ' 10000:R1:1 20000:R2:2 30000:R3:3');
        Observer.Expect('read next shown', 'line=0 item=NEW qty=7 total=1');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(25000 NEW q=7) T.INS(25000 NEW q=7)');
        Observer.Expect('close stored', ' 10000:R1:1 20000:R2:2 25000:NEW:7 30000:R3:3');
        Observer.Verify();
    end;

}
