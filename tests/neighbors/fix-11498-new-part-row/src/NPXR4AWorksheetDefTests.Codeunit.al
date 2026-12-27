// Scope: in-scope. Fixtures used: Probe Observer (codeunit 53131); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// Matrix of runner PR 11658, review round 4.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53131 "NPX R4 A WorksheetDef Tests"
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
    local procedure TryNewWorksheetDef(var Host: TestPage "NPX R4 A WorksheetDef")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheetDef(var Host: TestPage "NPX R4 A WorksheetDef")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheetDef(var Host: TestPage "NPX R4 A WorksheetDef")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheetDef(var Host: TestPage "NPX R4 A WorksheetDef"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheetDef(var Host: TestPage "NPX R4 A WorksheetDef")
    begin
        Host.Close();
    end;

    local procedure RunWorksheetDef(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R4 A WorksheetDef";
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
        ObserveStep('new', TryNewWorksheetDef(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheetDef(Host));
            ObserveStep('item read', TryShownWorksheetDef(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheetDef(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheetDef(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheetDef(Host));
    end;

    [Test]
    procedure A_Worksheet_R1of45_Def_Row1_UT_Ins_Chg()
    begin
        Initialize(3, true, 'ITEM HOST');
        AddHeads(0, 44);
        RunWorksheetDef(1, 1, 2, false, false);
        Observer.Finish();
    end;

    [Test]
    procedure A_Worksheet_R3of4_Def_Row1_UT_Ins_Chg()
    begin
        Initialize(3, true, 'ITEM HOST');
        AddHeads(2, 1);
        RunWorksheetDef(1, 1, 2, false, false);
        Observer.Finish();
    end;

    [Test]
    procedure A_Worksheet_R31of45_Def_Row1_UT_Ins_Chg()
    begin
        Initialize(3, true, 'ITEM HOST');
        AddHeads(30, 14);
        RunWorksheetDef(1, 1, 2, false, false);
        Observer.Finish();
    end;
}
