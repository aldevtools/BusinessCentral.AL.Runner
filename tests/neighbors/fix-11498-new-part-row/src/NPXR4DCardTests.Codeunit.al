// Scope: in-scope. Fixtures used: Probe Observer (codeunit 53135); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// Matrix of runner PR 11658, review round 4.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53135 "NPX R4 D Card Tests"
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

    local procedure AddHeads(Before: Integer; After: Integer)
    var
        Head: Record "NPX R2 Head";
        i: Integer;
    begin
        for i := 1 to Before do
            AddHead('A' + Format(100 + i));
        for i := 1 to After do
            AddHead('H' + Format(100 + i));
    end;

    local procedure AddHead(No: Code[20])
    var
        Head: Record "NPX R2 Head";
    begin
        Head."No." := No;
        Head.Total := 1;
        Head.Insert(false);
    end;

    local procedure AddLine(DocNo: Code[20])
    var
        Line: Record "NPX R2 Line";
    begin
        Line."Doc No." := DocNo;
        Line."Line No." := 5000;
        Line.Item := 'Z';
        Line.Qty := 5;
        Line.Insert(false);
    end;

    [TryFunction]
    local procedure TryNewLinkAgcrCard(var Host: TestPage "NPX R4 D LinkAgcrCard")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemLinkAgcrCard(var Host: TestPage "NPX R4 D LinkAgcrCard")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyLinkAgcrCard(var Host: TestPage "NPX R4 D LinkAgcrCard")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownLinkAgcrCard(var Host: TestPage "NPX R4 D LinkAgcrCard"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseLinkAgcrCard(var Host: TestPage "NPX R4 D LinkAgcrCard")
    begin
        Host.Close();
    end;

    local procedure RunLinkAgcrCard(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R4 D LinkAgcrCard";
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
        ObserveStep('new', TryNewLinkAgcrCard(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemLinkAgcrCard(Host));
            ObserveStep('item read', TryShownLinkAgcrCard(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyLinkAgcrCard(Host));
            Shown := '';
            ObserveStep('last read', TryShownLinkAgcrCard(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseLinkAgcrCard(Host));
    end;

    [TryFunction]
    local procedure TryNewLinkNoAgcrCard(var Host: TestPage "NPX R4 D LinkNoAgcrCard")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemLinkNoAgcrCard(var Host: TestPage "NPX R4 D LinkNoAgcrCard")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyLinkNoAgcrCard(var Host: TestPage "NPX R4 D LinkNoAgcrCard")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownLinkNoAgcrCard(var Host: TestPage "NPX R4 D LinkNoAgcrCard"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseLinkNoAgcrCard(var Host: TestPage "NPX R4 D LinkNoAgcrCard")
    begin
        Host.Close();
    end;

    local procedure RunLinkNoAgcrCard(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R4 D LinkNoAgcrCard";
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
        ObserveStep('new', TryNewLinkNoAgcrCard(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemLinkNoAgcrCard(Host));
            ObserveStep('item read', TryShownLinkNoAgcrCard(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyLinkNoAgcrCard(Host));
            Shown := '';
            ObserveStep('last read', TryShownLinkNoAgcrCard(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseLinkNoAgcrCard(Host));
    end;

    [TryFunction]
    local procedure TryNewFaOthCard(var Host: TestPage "NPX R4 D FaOthCard")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemFaOthCard(var Host: TestPage "NPX R4 D FaOthCard")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyFaOthCard(var Host: TestPage "NPX R4 D FaOthCard")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownFaOthCard(var Host: TestPage "NPX R4 D FaOthCard"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseFaOthCard(var Host: TestPage "NPX R4 D FaOthCard")
    begin
        Host.Close();
    end;

    local procedure RunFaOthCard(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R4 D FaOthCard";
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
        ObserveStep('new', TryNewFaOthCard(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemFaOthCard(Host));
            ObserveStep('item read', TryShownFaOthCard(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyFaOthCard(Host));
            Shown := '';
            ObserveStep('last read', TryShownFaOthCard(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseFaOthCard(Host));
    end;

    [TryFunction]
    local procedure TryNewBoxCard(var Host: TestPage "NPX R4 D BoxCard")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemBoxCard(var Host: TestPage "NPX R4 D BoxCard")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyBoxCard(var Host: TestPage "NPX R4 D BoxCard")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownBoxCard(var Host: TestPage "NPX R4 D BoxCard"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseBoxCard(var Host: TestPage "NPX R4 D BoxCard")
    begin
        Host.Close();
    end;

    local procedure RunBoxCard(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R4 D BoxCard";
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
        ObserveStep('new', TryNewBoxCard(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemBoxCard(Host));
            ObserveStep('item read', TryShownBoxCard(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyBoxCard(Host));
            Shown := '';
            ObserveStep('last read', TryShownBoxCard(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseBoxCard(Host));
    end;

    [Test]
    procedure D_LinkAgcr_Card_Chg()
    begin
        Initialize(1, true, 'ITEM HOST DENY');
        RunLinkAgcrCard(1, 1, 2, false, false);
        Observer.Finish();
    end;

    [Test]
    procedure D_LinkNoAgcr_Card_Chg()
    begin
        Initialize(1, true, 'ITEM HOST DENY');
        RunLinkNoAgcrCard(1, 1, 2, false, false);
        Observer.Finish();
    end;

    [Test]
    procedure D_Box_Card_Chg()
    begin
        Initialize(1, true, 'ITEM HOST DENY');
        RunBoxCard(1, 1, 2, false, false);
        Observer.Finish();
    end;

    [Test]
    procedure D_FaOth_Card_Chg()
    begin
        Initialize(1, true, 'ITEM HOST DENY');
        AddLine('H2');
        RunFaOthCard(1, 2, 2, false, false);
        Observer.Finish();
    end;
}
