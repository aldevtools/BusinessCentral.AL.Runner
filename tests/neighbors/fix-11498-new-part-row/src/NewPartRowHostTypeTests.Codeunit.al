// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); own fixtures in NewPartRowReview2Objects.al.
// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-update-method
// UpdatePropagation = Both, a second list part and a FactBox. The Item OnValidate on a new line calls CurrPage.Update. Cells:
// H2_<host page type>_<stored rows>Rows_<UpdateFalse, or UpdateTrueDenied: Update(true) and OnInsertRecord answers false>_<host row>.
// Probe: measured on a local Business Central 28.5.
// BC versions: 27, 28, 29

codeunit 53103 "NPX R2 Host Type Tests"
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
    local procedure TryNewWorksheet(var Host: TestPage "NPX R2 Both Worksheet")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemWorksheet(var Host: TestPage "NPX R2 Both Worksheet")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyWorksheet(var Host: TestPage "NPX R2 Both Worksheet")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownWorksheet(var Host: TestPage "NPX R2 Both Worksheet"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseWorksheet(var Host: TestPage "NPX R2 Both Worksheet")
    begin
        Host.Close();
    end;

    local procedure RunWorksheet(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Both Worksheet";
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
        ObserveStep('new', TryNewWorksheet(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemWorksheet(Host));
            ObserveStep('item read', TryShownWorksheet(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyWorksheet(Host));
            Shown := '';
            ObserveStep('last read', TryShownWorksheet(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseWorksheet(Host));
    end;

    [TryFunction]
    local procedure TryNewList(var Host: TestPage "NPX R2 Both List")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemList(var Host: TestPage "NPX R2 Both List")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyList(var Host: TestPage "NPX R2 Both List")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownList(var Host: TestPage "NPX R2 Both List"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseList(var Host: TestPage "NPX R2 Both List")
    begin
        Host.Close();
    end;

    local procedure RunList(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Both List";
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
        ObserveStep('new', TryNewList(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemList(Host));
            ObserveStep('item read', TryShownList(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyList(Host));
            Shown := '';
            ObserveStep('last read', TryShownList(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseList(Host));
    end;

    [TryFunction]
    local procedure TryNewCard(var Host: TestPage "NPX R2 Both Card")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemCard(var Host: TestPage "NPX R2 Both Card")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyCard(var Host: TestPage "NPX R2 Both Card")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownCard(var Host: TestPage "NPX R2 Both Card"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "NPX R2 Both Card")
    begin
        Host.Close();
    end;

    local procedure RunCard(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Both Card";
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
        ObserveStep('new', TryNewCard(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemCard(Host));
            ObserveStep('item read', TryShownCard(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyCard(Host));
            Shown := '';
            ObserveStep('last read', TryShownCard(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseCard(Host));
    end;

    [TryFunction]
    local procedure TryNewDocument(var Host: TestPage "NPX R2 Both Document")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemDocument(var Host: TestPage "NPX R2 Both Document")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyDocument(var Host: TestPage "NPX R2 Both Document")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownDocument(var Host: TestPage "NPX R2 Both Document"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseDocument(var Host: TestPage "NPX R2 Both Document")
    begin
        Host.Close();
    end;

    local procedure RunDocument(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Both Document";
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
        ObserveStep('new', TryNewDocument(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemDocument(Host));
            ObserveStep('item read', TryShownDocument(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyDocument(Host));
            Shown := '';
            ObserveStep('last read', TryShownDocument(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseDocument(Host));
    end;

    [TryFunction]
    local procedure TryNewListPlus(var Host: TestPage "NPX R2 Both ListPlus")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItemListPlus(var Host: TestPage "NPX R2 Both ListPlus")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQtyListPlus(var Host: TestPage "NPX R2 Both ListPlus")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryShownListPlus(var Host: TestPage "NPX R2 Both ListPlus"; var Shown: Text)
    begin
        Shown := 'line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value();
    end;

    [TryFunction]
    local procedure TryCloseListPlus(var Host: TestPage "NPX R2 Both ListPlus")
    begin
        Host.Close();
    end;

    local procedure RunListPlus(Stand: Integer; OtherRow: Integer; Typed: Integer; Arm: Boolean; NewHost: Boolean)
    var
        Host: TestPage "NPX R2 Both ListPlus";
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
        ObserveStep('new', TryNewListPlus(Host));
        if Typed > 0 then begin
            ObserveStep('item', TryItemListPlus(Host));
            ObserveStep('item read', TryShownListPlus(Host, Shown));
            Observer.Observe('item shown', Shown);
        end;
        if Typed > 1 then begin
            ObserveStep('qty', TryQtyListPlus(Host));
            Shown := '';
            ObserveStep('last read', TryShownListPlus(Host, Shown));
            Observer.Observe('last shown', Shown);
        end;
        ObserveStep('close', TryCloseListPlus(Host));
    end;

    [Test]
    procedure H2_Worksheet_3Rows_UpdateTrueDenied_HostSame()
    begin
        Initialize(3, true, 'ITEM DENY');
        RunWorksheet(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=0) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=15000) O.AGR(10000 R1 q=1 x=10000) O.AGR(20000 R2 q=2 x=10000) O.AGR(30000 R3 q=3 x=20000) O.AGR(10000 R1 q=1 x=30000) O.AGR(10000 R1 q=1 x=10000) O.AGCR(10000 R1 q=1 x=10000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=20000 item=R2 qty=2');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(20000 R2 q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last shown', 'line=20000 item=R2 qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(20000 R2 q=7) T.MOD(20000 R2 q=7)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/20000:R2:7 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H2_Worksheet_3Rows_UpdateFalse_HostChanged()
    begin
        Initialize(3, false, 'ITEM HOST');
        RunWorksheet(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=2 x.t=1) H.AGR(t=2 x.t=2) H.AGCR(t=2 x.t=1) O.AGR(10000 R1 q=1 x=10000) O.AGR(20000 R2 q=2 x=10000) O.AGR(30000 R3 q=3 x=20000) O.AGR(10000 R1 q=1 x=30000) O.AGR(10000 R1 q=1 x=10000) O.AGCR(10000 R1 q=1 x=10000) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('item shown', 'line=0 item=NEW qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(0 NEW q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('last shown', 'line=0 item=NEW qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(15000 NEW q=7) T.INS(15000 NEW q=7)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/15000:NEW:7 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Verify();
    end;

    [Test]
    procedure H2_List_0Rows_UpdateTrueDenied_HostSame()
    begin
        Initialize(0, true, 'ITEM DENY');
        RunList(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) L.V.end(20000 NEW) H.AGR(t=1 x.t=1) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1:t=1');
        Observer.Expect('item shown', 'line=0 item= qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(0  q=7)');
        Observer.Expect('qty stored', 'rows H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1:t=1');
        Observer.Expect('last shown', 'line=0 item= qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(10000  q=7)');
        Observer.Expect('close stored', 'rows H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H2_Card_3Rows_UpdateTrueDenied_HostSame()
    begin
        Initialize(3, true, 'ITEM DENY');
        RunCard(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=0) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=15000) O.AGR(10000 R1 q=1 x=10000) O.AGR(20000 R2 q=2 x=10000) O.AGR(30000 R3 q=3 x=20000) O.AGR(10000 R1 q=1 x=30000) O.AGR(10000 R1 q=1 x=10000) O.AGCR(10000 R1 q=1 x=10000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item shown', 'line=20000 item=R2 qty=2');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(20000 R2 q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('last shown', 'line=20000 item=R2 qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(20000 R2 q=7) T.MOD(20000 R2 q=7)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/20000:R2:7 H1/30000:R3:3 H1:t=1');
        Observer.Verify();
    end;

    [Test]
    procedure H2_Card_0Rows_UpdateTrueDenied_HostChanged()
    begin
        Initialize(0, true, 'ITEM HOST DENY');
        RunCard(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(20000 NEW q=0) L.V.end(20000 NEW) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) L.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) O.AGCR(0  q=0 x=0) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows H1:t=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1:t=2');
        Observer.Expect('item shown', 'line=0 item= qty=0');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(0  q=7)');
        Observer.Expect('qty stored', 'rows H1:t=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1:t=2');
        Observer.Expect('last shown', 'line=0 item= qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.INSR(10000  q=7)');
        Observer.Expect('close stored', 'rows H1:t=2');
        Observer.Verify();
    end;

    [Test]
    procedure H2_Document_3Rows_UpdateTrueDenied_HostChanged()
    begin
        Initialize(3, true, 'ITEM HOST DENY');
        RunDocument(1, 1, 2, false, false);
        Observer.Expect('new ok', 'true');
        Observer.Expect('new log', 'L.AGCR(0  q=0 x=0)');
        Observer.Expect('new stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=1');
        Observer.Expect('item ok', 'true');
        Observer.Expect('item log', 'L.V(0 NEW x=) L.INSR(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1) L.AGR(20000 R2 q=2 x=0) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=15000) O.AGR(10000 R1 q=1 x=10000) O.AGR(20000 R2 q=2 x=10000) O.AGR(30000 R3 q=3 x=20000) O.AGR(10000 R1 q=1 x=30000) O.AGR(10000 R1 q=1 x=10000) O.AGCR(10000 R1 q=1 x=10000) B.AGR(t=2 x.t=1) B.AGCR(t=2 x.t=1)');
        Observer.Expect('item stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('item read ok', 'true');
        Observer.Expect('item read log', '');
        Observer.Expect('item read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('item shown', 'line=20000 item=R2 qty=2');
        Observer.Expect('qty ok', 'true');
        Observer.Expect('qty log', 'L.Q(20000 R2 q=7)');
        Observer.Expect('qty stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('last read ok', 'true');
        Observer.Expect('last read log', '');
        Observer.Expect('last read stored', 'rows H1/10000:R1:1 H1/20000:R2:2 H1/30000:R3:3 H1:t=2');
        Observer.Expect('last shown', 'line=20000 item=R2 qty=7');
        Observer.Expect('close ok', 'true');
        Observer.Expect('close log', 'L.MODR(20000 R2 q=7) T.MOD(20000 R2 q=7)');
        Observer.Expect('close stored', 'rows H1/10000:R1:1 H1/20000:R2:7 H1/30000:R3:3 H1:t=2');
        Observer.Verify();
    end;
}
