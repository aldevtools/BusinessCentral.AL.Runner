// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// Matrix of runner PR 11658, review round 5.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53145 "NPX R5 W WorksheetBoth Tests"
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
        N: Integer;
    begin
        Result := 'n=' + Format(Line.Count()) + ' h=' + Format(Head.Count());
        if Line.FindSet() then
            repeat
                N := Line."Line No." div 10000;
                if (Line."Doc No." <> 'H1') or (Line."Line No." mod 10000 <> 0) or (Line.Item <> 'R' + Format(N)) or (Line.Qty <> N) then
                    Result += ' ' + Line."Doc No." + '/' + Format(Line."Line No.", 0, 9) + ':' + Line.Item + ':' + Format(Line.Qty);
            until Line.Next() = 0;
        if Head.FindSet() then
            repeat
                if Head.Total <> 1 then
                    Result += ' ' + Head."No." + ':t=' + Format(Head.Total);
            until Head.Next() = 0;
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
    local procedure TryNewWorksheetBothKey(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheetBothKey(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheetBothKey(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheetBothKey(var Host: TestPage "NPX R5 W WorksheetBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheetBothKey(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Close();
    end;

    local procedure RunWorksheetBothKey(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 W WorksheetBoth";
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
        ObserveStep('new', TryNewWorksheetBothKey(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheetBothKey(Host));
            ObserveStep('item read', TryShownWorksheetBothKey(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheetBothKey(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheetBothKey(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheetBothKey(Host));
    end;

    [TryFunction]
    local procedure TryNewWorksheetBothNext(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheetBothNext(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheetBothNext(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheetBothNext(var Host: TestPage "NPX R5 W WorksheetBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheetBothNext(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Close();
    end;

    local procedure RunWorksheetBothNext(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 W WorksheetBoth";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        for i := 2 to HostRow do
            Host.Next();
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewWorksheetBothNext(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheetBothNext(Host));
            ObserveStep('item read', TryShownWorksheetBothNext(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheetBothNext(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheetBothNext(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheetBothNext(Host));
    end;

    [TryFunction]
    local procedure TryNewWorksheetBothLast(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheetBothLast(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheetBothLast(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheetBothLast(var Host: TestPage "NPX R5 W WorksheetBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheetBothLast(var Host: TestPage "NPX R5 W WorksheetBoth")
    begin
        Host.Close();
    end;

    local procedure RunWorksheetBothLast(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 W WorksheetBoth";
        Shown: Text;
        i: Integer;
    begin
        Host.OpenEdit();
        Host.Last();
        for i := 2 to Stand do
            Host.Lines.Next();
        Log.Take();
        if Arm then
            Log.Arm();
        ObserveStep('new', TryNewWorksheetBothLast(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheetBothLast(Host));
            ObserveStep('item read', TryShownWorksheetBothLast(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheetBothLast(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheetBothLast(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheetBothLast(Host));
    end;

    [Test]
    procedure W_Worksheet_45_22_Key()
    begin
        Initialize(3, false, 'ITEM');
        AddHeads(21, 23);
        RunWorksheetBothKey(22, 1, 1, 1, false, false);
        Observer.Finish();
    end;

    [Test]
    procedure W_Worksheet_45_45_Key()
    begin
        Initialize(3, false, 'ITEM');
        AddHeads(44, 0);
        RunWorksheetBothKey(45, 1, 1, 1, false, false);
        Observer.Finish();
    end;
}
