// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// Matrix of runner PR 11658, review round 5.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53144 "NPX R5 S Worksheet Tests"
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
    local procedure TryNewSWorksheetBothKey(var Host: TestPage "NPX R5 SWorksheetBoth")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemSWorksheetBothKey(var Host: TestPage "NPX R5 SWorksheetBoth")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtySWorksheetBothKey(var Host: TestPage "NPX R5 SWorksheetBoth")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownSWorksheetBothKey(var Host: TestPage "NPX R5 SWorksheetBoth"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseSWorksheetBothKey(var Host: TestPage "NPX R5 SWorksheetBoth")
    begin
        Host.Close();
    end;

    local procedure RunSWorksheetBothKey(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 SWorksheetBoth";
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
        ObserveStep('new', TryNewSWorksheetBothKey(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemSWorksheetBothKey(Host));
            ObserveStep('item read', TryShownSWorksheetBothKey(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtySWorksheetBothKey(Host));
            Shown := '';
            ObserveStep('last read', TryShownSWorksheetBothKey(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseSWorksheetBothKey(Host));
    end;

    [TryFunction]
    local procedure TryNewSWorksheetDefKey(var Host: TestPage "NPX R5 SWorksheetDef")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemSWorksheetDefKey(var Host: TestPage "NPX R5 SWorksheetDef")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtySWorksheetDefKey(var Host: TestPage "NPX R5 SWorksheetDef")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownSWorksheetDefKey(var Host: TestPage "NPX R5 SWorksheetDef"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseSWorksheetDefKey(var Host: TestPage "NPX R5 SWorksheetDef")
    begin
        Host.Close();
    end;

    local procedure RunSWorksheetDefKey(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 SWorksheetDef";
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
        ObserveStep('new', TryNewSWorksheetDefKey(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemSWorksheetDefKey(Host));
            ObserveStep('item read', TryShownSWorksheetDefKey(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtySWorksheetDefKey(Host));
            Shown := '';
            ObserveStep('last read', TryShownSWorksheetDefKey(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseSWorksheetDefKey(Host));
    end;

    [Test]
    procedure S_Worksheet_Def_5r2_UT_Ins_Chg()
    begin
        Initialize(3, true, 'ITEM HOST');
        AddHeads(1, 3);
        RunSWorksheetDefKey(2, 1, 1, 2, false, false);
        Observer.Finish();
    end;
}
