// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// A list part without stored rows, no second part. Cells: M1_<Single or SingleBoth: UpdatePropagation>_UpdateTrue[Denied]_<host row>_Typed<values>.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53105 "NPX R2 Empty Part Tests"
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
    local procedure TryNewSingle(var Host: TestPage "NPX R2 Single")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemSingle(var Host: TestPage "NPX R2 Single")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtySingle(var Host: TestPage "NPX R2 Single")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownSingle(var Host: TestPage "NPX R2 Single"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseSingle(var Host: TestPage "NPX R2 Single")
    begin
        Host.Close();
    end;

    local procedure RunSingle(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Single";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewSingle(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemSingle(Host));
            ObserveStep('item read', TryShownSingle(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtySingle(Host));
            Shown := '';
            ObserveStep('last read', TryShownSingle(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseSingle(Host));
    end;

    [TryFunction]
    local procedure TryNewSingleBoth(var Host: TestPage "NPX R2 SingleBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemSingleBoth(var Host: TestPage "NPX R2 SingleBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtySingleBoth(var Host: TestPage "NPX R2 SingleBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownSingleBoth(var Host: TestPage "NPX R2 SingleBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseSingleBoth(var Host: TestPage "NPX R2 SingleBoth")
    begin
        Host.Close();
    end;

    local procedure RunSingleBoth(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 SingleBoth";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.GoToKey('H1');
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewSingleBoth(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemSingleBoth(Host));
            ObserveStep('item read', TryShownSingleBoth(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtySingleBoth(Host));
            Shown := '';
            ObserveStep('last read', TryShownSingleBoth(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseSingleBoth(Host));
    end;

    [Test]
    procedure M1_Single_UpdateTrue_HostSame_Typed1()
    begin
        Initialize(0, true, 'ITEM');
        RunSingle(1, 1, 1, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) T.INS(20000 NEW q=0) L.V.end(20000 NEW) L.AGR(20000 NEW q=0 x=0) L.AGR(20000 NEW q=0 x=20000) L.AGCR(20000 NEW q=0 x=20000)');
        Observer.Expect('item stored', 'rows H1/20000:NEW:0 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/20000:NEW:0 H1:t=1');
        Observer.Expect('item shown', 'line=20000 item=NEW qty=0');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows H1/20000:NEW:0 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure M1_Single_UpdateTrueDenied_HostSame_Typed1()
    begin
        Initialize(0, true, 'ITEM DENY');
        RunSingle(1, 1, 1, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) L.V.end(20000 NEW) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', 'rows H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1:t=1');
        Observer.Expect('item shown', 'line=0 item= qty=0');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure M1_SingleBoth_UpdateTrueDenied_HostChanged_Typed1()
    begin
        Initialize(0, true, 'ITEM HOST DENY');
        RunSingleBoth(1, 1, 1, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) L.V.end(20000 NEW) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0)');
        Observer.Expect('item stored', 'rows H1:t=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1:t=2');
        Observer.Expect('item shown', 'line=0 item= qty=0');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', '');
        Observer.Expect('close stored', 'rows H1:t=2');
        Observer.Verify();
    end;
}
