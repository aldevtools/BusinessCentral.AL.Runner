// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// Matrix of runner PR 11658, review round 5.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53142 "NPX R5 L WorksheetDef Tests"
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
    local procedure TryNewWorksheetDefKey(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheetDefKey(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheetDefKey(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheetDefKey(var Host: TestPage "NPX R5 L WorksheetDef"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheetDefKey(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Close();
    end;

    local procedure RunWorksheetDefKey(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 L WorksheetDef";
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
        ObserveStep('new', TryNewWorksheetDefKey(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheetDefKey(Host));
            ObserveStep('item read', TryShownWorksheetDefKey(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheetDefKey(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheetDefKey(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheetDefKey(Host));
    end;

    [TryFunction]
    local procedure TryNewWorksheetDefNext(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheetDefNext(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheetDefNext(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheetDefNext(var Host: TestPage "NPX R5 L WorksheetDef"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheetDefNext(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Close();
    end;

    local procedure RunWorksheetDefNext(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 L WorksheetDef";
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
        ObserveStep('new', TryNewWorksheetDefNext(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheetDefNext(Host));
            ObserveStep('item read', TryShownWorksheetDefNext(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheetDefNext(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheetDefNext(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheetDefNext(Host));
    end;

    [TryFunction]
    local procedure TryNewWorksheetDefLast(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheetDefLast(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheetDefLast(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheetDefLast(var Host: TestPage "NPX R5 L WorksheetDef"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheetDefLast(var Host: TestPage "NPX R5 L WorksheetDef")
    begin
        Host.Close();
    end;

    local procedure RunWorksheetDefLast(HostRow: Integer; Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R5 L WorksheetDef";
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
        ObserveStep('new', TryNewWorksheetDefLast(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheetDefLast(Host));
            ObserveStep('item read', TryShownWorksheetDefLast(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheetDefLast(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheetDefLast(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheetDefLast(Host));
    end;

    [Test]
    procedure L_Worksheet_Def_21rM_Key_UT_Ins_Chg()
    begin
        Initialize(3, true, 'ITEM HOST');
        AddHeads(10, 10);
        RunWorksheetDefKey(11, 1, 1, 2, false, false);
        Observer.Finish();
    end;
}
