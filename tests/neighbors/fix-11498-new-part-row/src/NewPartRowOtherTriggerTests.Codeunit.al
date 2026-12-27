// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// A Card host with a second list part that has no OnAfterGetCurrRecord, has OnFindRecord, or has OnNextRecord. Cells:
// H3_<second part>[Both]_<stored rows>Rows[_OtherOn2]_Update<argument>.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53104 "NPX R2 Other Trigger Tests"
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
    local procedure TryNewNoAGCR(var Host: TestPage "NPX R2 Sib NoAGCR")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemNoAGCR(var Host: TestPage "NPX R2 Sib NoAGCR")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyNoAGCR(var Host: TestPage "NPX R2 Sib NoAGCR")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownNoAGCR(var Host: TestPage "NPX R2 Sib NoAGCR"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseNoAGCR(var Host: TestPage "NPX R2 Sib NoAGCR")
    begin
        Host.Close();
    end;

    local procedure RunNoAGCR(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Sib NoAGCR";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewNoAGCR(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemNoAGCR(Host));
            ObserveStep('item read', TryShownNoAGCR(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyNoAGCR(Host));
            Shown := '';
            ObserveStep('last read', TryShownNoAGCR(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseNoAGCR(Host));
    end;

    [TryFunction]
    local procedure TryNewNoAGCRBoth(var Host: TestPage "NPX R2 Sib NoAGCRBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemNoAGCRBoth(var Host: TestPage "NPX R2 Sib NoAGCRBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyNoAGCRBoth(var Host: TestPage "NPX R2 Sib NoAGCRBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownNoAGCRBoth(var Host: TestPage "NPX R2 Sib NoAGCRBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseNoAGCRBoth(var Host: TestPage "NPX R2 Sib NoAGCRBoth")
    begin
        Host.Close();
    end;

    local procedure RunNoAGCRBoth(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Sib NoAGCRBoth";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewNoAGCRBoth(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemNoAGCRBoth(Host));
            ObserveStep('item read', TryShownNoAGCRBoth(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyNoAGCRBoth(Host));
            Shown := '';
            ObserveStep('last read', TryShownNoAGCRBoth(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseNoAGCRBoth(Host));
    end;

    [TryFunction]
    local procedure TryNewFind(var Host: TestPage "NPX R2 Sib Find")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemFind(var Host: TestPage "NPX R2 Sib Find")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyFind(var Host: TestPage "NPX R2 Sib Find")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownFind(var Host: TestPage "NPX R2 Sib Find"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseFind(var Host: TestPage "NPX R2 Sib Find")
    begin
        Host.Close();
    end;

    local procedure RunFind(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Sib Find";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewFind(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemFind(Host));
            ObserveStep('item read', TryShownFind(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyFind(Host));
            Shown := '';
            ObserveStep('last read', TryShownFind(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseFind(Host));
    end;

    [TryFunction]
    local procedure TryNewFindBoth(var Host: TestPage "NPX R2 Sib FindBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemFindBoth(var Host: TestPage "NPX R2 Sib FindBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyFindBoth(var Host: TestPage "NPX R2 Sib FindBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownFindBoth(var Host: TestPage "NPX R2 Sib FindBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseFindBoth(var Host: TestPage "NPX R2 Sib FindBoth")
    begin
        Host.Close();
    end;

    local procedure RunFindBoth(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Sib FindBoth";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewFindBoth(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemFindBoth(Host));
            ObserveStep('item read', TryShownFindBoth(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyFindBoth(Host));
            Shown := '';
            ObserveStep('last read', TryShownFindBoth(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseFindBoth(Host));
    end;

    [TryFunction]
    local procedure TryNewNext(var Host: TestPage "NPX R2 Sib Next")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemNext(var Host: TestPage "NPX R2 Sib Next")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyNext(var Host: TestPage "NPX R2 Sib Next")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownNext(var Host: TestPage "NPX R2 Sib Next"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseNext(var Host: TestPage "NPX R2 Sib Next")
    begin
        Host.Close();
    end;

    local procedure RunNext(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Sib Next";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewNext(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemNext(Host));
            ObserveStep('item read', TryShownNext(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyNext(Host));
            Shown := '';
            ObserveStep('last read', TryShownNext(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseNext(Host));
    end;

    [TryFunction]
    local procedure TryNewNextBoth(var Host: TestPage "NPX R2 Sib NextBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemNextBoth(var Host: TestPage "NPX R2 Sib NextBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyNextBoth(var Host: TestPage "NPX R2 Sib NextBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownNextBoth(var Host: TestPage "NPX R2 Sib NextBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseNextBoth(var Host: TestPage "NPX R2 Sib NextBoth")
    begin
        Host.Close();
    end;

    local procedure RunNextBoth(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Sib NextBoth";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        for i := 2 to OtherRow do
            Host.Other.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewNextBoth(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemNextBoth(Host));
            ObserveStep('item read', TryShownNextBoth(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyNextBoth(Host));
            Shown := '';
            ObserveStep('last read', TryShownNextBoth(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseNextBoth(Host));
    end;

    [Test]
    procedure H3_NoAGCR_3Rows_UpdateTrue()
    begin
        Initialize(3, true, 'ITEM');
        RunNoAGCR(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(15000 NEW q=0 x=10000) O.AGR(15000 NEW q=0 x=15000)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=15000 item=NEW qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(15000 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last shown', 'line=15000 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7) O.AGR(10000 R1 q=1 x=15000)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/15000:NEW:7 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H3_NoAGCRBoth_3Rows_OtherOn2_UpdateTrue()
    begin
        Initialize(3, true, 'ITEM');
        RunNoAGCRBoth(1, 2, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000) O.AGR(20000 R2 q=2 x=10000) O.AGR(20000 R2 q=2 x=20000) O.AGR(30000 R3 q=3 x=20000) O.AGR(20000 R2 q=2 x=30000) O.AGR(15000 NEW q=0 x=20000) O.AGR(10000 R1 q=1 x=15000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=15000 item=NEW qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(15000 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/15000:NEW:0 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last shown', 'line=15000 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7) O.AGR(20000 R2 q=2 x=10000)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/15000:NEW:7 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H3_Find_0Rows_UpdateTrue()
    begin
        Initialize(0, true, 'ITEM');
        RunFind(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) T.INS(20000 NEW q=0) L.V.end(20000 NEW) L.AGR(20000 NEW q=0 x=0) L.AGR(20000 NEW q=0 x=20000) L.AGCR(20000 NEW q=0 x=20000) O.AGR(20000 NEW q=0 x=0) O.FIND(= true 20000) O.AGR(20000 NEW q=0 x=20000) O.AGCR(20000 NEW q=0 x=0) O.FIND(= true 20000) O.AGR(20000 NEW q=0 x=20000) O.AGCR(20000 NEW q=0 x=0)');
        Observer.Expect('item stored', 'rows H1/20000:NEW:0 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/20000:NEW:0 H1:t=1');
        Observer.Expect('item shown', 'line=20000 item=NEW qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(20000 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1/20000:NEW:0 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/20000:NEW:0 H1:t=1');
        Observer.Expect('last shown', 'line=20000 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(20000 NEW q=7) T.MOD(20000 NEW q=7)');
        Observer.Expect('close stored', 'rows H1/20000:NEW:7 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H3_FindBoth_3Rows_UpdateFalse()
    begin
        Initialize(3, false, 'ITEM');
        RunFindBoth(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) O.FIND(=> true 10000) O.AGR(10000 R1 q=1 x=10000) O.AGR(20000 R2 q=2 x=10000) O.AGR(30000 R3 q=3 x=20000) O.AGR(10000 R1 q=1 x=30000) O.FIND(= true 10000) O.AGR(10000 R1 q=1 x=10000) O.AGCR(10000 R1 q=1 x=10000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=0 item=NEW qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(0 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last shown', 'line=0 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(15000 NEW q=7) T.INS(15000 NEW q=7)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/15000:NEW:7 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H3_FindBoth_0Rows_UpdateFalse()
    begin
        Initialize(0, false, 'ITEM');
        RunFindBoth(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) O.FIND(=>< false 0) O.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1:t=1');
        Observer.Expect('item shown', 'line=0 item=NEW qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(0 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1:t=1');
        Observer.Expect('last shown', 'line=0 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(20000 NEW q=7) T.INS(20000 NEW q=7)');
        Observer.Expect('close stored', 'rows H1/20000:NEW:7 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H3_NextBoth_3Rows_OtherOn2_UpdateFalse()
    begin
        Initialize(3, false, 'ITEM');
        RunNextBoth(1, 2, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) O.AGR(20000 R2 q=2 x=20000) O.NEXT(1 1 30000) O.AGR(30000 R3 q=3 x=20000) O.NEXT(1 0 30000) O.AGR(20000 R2 q=2 x=30000) O.NEXT(-1 -1 10000) O.AGR(10000 R1 q=1 x=20000) O.NEXT(-1 0 10000) O.AGR(20000 R2 q=2 x=10000) O.AGR(20000 R2 q=2 x=20000) O.AGCR(20000 R2 q=2 x=20000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=0 item=NEW qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(0 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last shown', 'line=0 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(15000 NEW q=7) T.INS(15000 NEW q=7)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/15000:NEW:7 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;
}
