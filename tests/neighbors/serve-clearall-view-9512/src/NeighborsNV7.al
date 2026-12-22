// Neighbor of ClearSharedCodeunitSaleTreeIfaceView.al (corpus PR 1810): the same tree and Tree_ClearAllAtEnd, with one fact changed:
// the session holds a second view codeunit, so the tree has two. No cell measures it; the runner refuses it.

codeunit 91270 "NV7 View" implements "CSX Serializable"
{
    var
        Content: JsonObject;
        Menus: JsonArray;
        Id: Guid;
        Cache: Boolean;
        Kind: Enum "CSX Kind";

    procedure Dirty()
    begin
        if not Content.Contains('k') then
            Content.Add('k', 1);
        if Menus.Count() = 0 then
            Menus.Add(1);
        Id := CreateGuid();
        Cache := true;
        Kind := Kind::Two;
    end;

    procedure Serialize(): Text
    begin
        exit(State());
    end;

    procedure SetCache(NewCache: Boolean)
    begin
        Cache := NewCache;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('View[%1|%2|%3|%4|%5]', Content.Keys().Count(), Menus.Count(), IsNullGuid(Id), Cache, Kind));
    end;
}

codeunit 91278 "NV7 View2" implements "CSX Serializable"
{
    var
        Content: JsonObject;
        Menus: JsonArray;
        Id: Guid;
        Cache: Boolean;
        Kind: Enum "CSX Kind";

    procedure Dirty()
    begin
        if not Content.Contains('k') then
            Content.Add('k', 1);
        if Menus.Count() = 0 then
            Menus.Add(1);
        Id := CreateGuid();
        Cache := true;
        Kind := Kind::Two;
    end;

    procedure Serialize(): Text
    begin
        exit(State());
    end;

    procedure SetCache(NewCache: Boolean)
    begin
        Cache := NewCache;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('View[%1|%2|%3|%4|%5]', Content.Keys().Count(), Menus.Count(), IsNullGuid(Id), Cache, Kind));
    end;
}

codeunit 91271 "NV7 Front"
{
    var
        Sess: Codeunit "NV7 Sess";
        StackA: Codeunit "CSX Stack";
        StackB: Codeunit "CSX Stack";
        Names: List of [Text];
        Resp: Variant;
        Ready: Boolean;
        Flag: Boolean;
        WfId: Integer;
        Step: Text;
        Locked: Label 'locked', Locked = true;

    procedure Init()
    begin
        Ready := true;
    end;

    procedure Hook()
    begin
        Sess.Touch();
    end;

    procedure Dirty()
    begin
        if Names.Count() = 0 then
            Names.Add('n');
        Resp := 'resp';
        Flag := true;
        WfId := 9;
        Step := 'step';
        StackA.Dirty();
        StackB.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Front[%1|%2|%3|%4|%5|%6|%7|%8|%9|%10]', Names.Count(), Format(Resp), Ready, Flag, WfId, Step, Locked, StackA.State(), StackB.State(), Sess.Touched()));
    end;
}

codeunit 91272 "NV7 Avail"
{
    var
        Cust: Record "CSX Rec";
        Sale: Codeunit "NV7 Sale";

    procedure Init(SaleIn: Codeunit "NV7 Sale")
    begin
        Sale := SaleIn;
    end;

    procedure Dirty()
    begin
        Cust."No." := 'A1';
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Avail[%1|%2]', Cust."No.", Sale.Ready()));
    end;
}

codeunit 91273 "NV7 Sess"
{
    SingleInstance = true;

    var
        Unit: Record "CSX Rec";
        Front: Codeunit "NV7 Front";
        Sale: Codeunit "NV7 Sale";
        Setup: Codeunit "CSX Setup";
        Avail: Codeunit "NV7 Avail";
        Store: Codeunit "CSX Store";
        View: Codeunit "NV7 View";
        View2: Codeunit "NV7 View2";
        Api: Codeunit "CSX TaskApi";
        Refresh: Codeunit "CSX Refresh";
        IntMap: Dictionary of [Text, Integer];
        DecMap: Dictionary of [Text, Decimal];
        TxtMap: Dictionary of [Text, Text];
        GuidMap: Dictionary of [Text, Guid];
        Refs: array[1024] of RecordRef;
        Temp: Record "CSX Rec" temporary;
        ActionId: Guid;
        Action: Text;
        Counter: Integer;
        InAction: Boolean;
        Started: Boolean;
        Touches: Integer;
        RefFilters: Text;
        Err: Label 'Action failed', Locked = true;

    procedure Construct()
    begin
        ClearAll();
        Front.Init();
        Front.Hook();
        Started := true;
    end;

    // The same as Construct(), reading the tree before ClearAll(), right after it, and after a write through the session's own handle.
    procedure ConstructObserved(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Observe('construct pre sale', Sale.State());
        Observer.Observe('construct pre sess', State());
        ClearAll();
        Observer.Observe('construct post sale', Sale.State());
        Observer.Observe('construct post sess', State());
        Setup.Dirty();
        Front.Init();
        Front.Hook();
        Started := true;
    end;

    procedure Touch()
    begin
        Touches += 1;
    end;

    procedure Touched(): Integer
    begin
        exit(Touches);
    end;

    procedure Start()
    begin
        Clear(Sale);
        Avail.Init(Sale);
        Sale.InitNew(Front, Setup, Sale);
    end;

    procedure GetSale(var SaleOut: Codeunit "NV7 Sale")
    begin
        SaleOut := Sale;
    end;

    procedure Dirty()
    begin
        Unit.Code := 'U1';
        Temp.Code := 'T1';
        if not Temp.Get('T1') then
            Temp.Insert();
        IntMap.Set('a', 1);
        DecMap.Set('a', 1.5);
        TxtMap.Set('a', 'b');
        GuidMap.Set('a', CreateGuid());
        Refs[1].Close();
        Refs[1].Open(Database::"CSX Rec");
        Refs[1].Field(Unit.FieldNo(Code)).SetFilter('U*');
        ActionId := CreateGuid();
        Action := 'act';
        Counter := 4;
        InAction := true;
        Setup.Dirty();
        Avail.Dirty();
        Store.Dirty();
        View.Dirty();
        View2.Dirty();
        Api.Dirty();
        Refresh.Dirty();
    end;

    [TryFunction]
    local procedure TryRefFilters()
    begin
        RefFilters := Refs[1].GetFilters();
    end;

    // GetFilters raises on a closed RecordRef ("The record is not open."); Number() does not (it returns 0), so Number() alone cannot tell.
    local procedure RefOpen(): Text
    begin
        RefFilters := '';
        if TryRefFilters() then
            exit(StrSubstNo('open %1 [%2]', Refs[1].Number(), RefFilters));
        exit(StrSubstNo('closed %1', Refs[1].Number()));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Sess[%1|%2|%3|%4|%5|%6|%7|%8|%9|%10|%11|%12|%13|%14|%15|%16|%17|%18|%19]', Unit.Code, Temp.Count(), IntMap.Count(), DecMap.Count(), TxtMap.Count(), GuidMap.Count(), RefOpen(), IsNullGuid(ActionId), Action, Counter, InAction, Started, Err, Setup.State(), Avail.State(), Store.State(), View.Serialize(), Api.State(), Refresh.State()));
    end;

    procedure FrontState(): Text
    begin
        exit(Front.State());
    end;

    procedure FrontDirty()
    begin
        Front.Dirty();
    end;
}

codeunit 91274 "NV7 Line"
{
    var
        Rec: Record "CSX Rec";
        xRec: Record "CSX Rec";
        Cust: Record "CSX Rec";
        Sale: Codeunit "NV7 Sale";
        Setup: Codeunit "CSX Setup";
        Front: Codeunit "NV7 Front";
        Msg: Label 'Variant is required', Locked = true;
        Ready: Boolean;

    procedure Init(SaleIn: Codeunit "NV7 Sale"; SetupIn: Codeunit "CSX Setup"; FrontIn: Codeunit "NV7 Front")
    begin
        Clear(Rec);
        Clear(Sale);
        Sale := SaleIn;
        Setup := SetupIn;
        Front := FrontIn;
        Ready := true;
    end;

    procedure Dirty()
    begin
        Rec.Code := 'L1';
        xRec.Code := 'L2';
        Cust."No." := 'L3';
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Line[%1|%2|%3|%4|%5|%6]', Rec.Code, xRec.Code, Cust."No.", Ready, Msg, Sale.Ready()));
    end;
}

codeunit 91275 "NV7 Pay"
{
    var
        Rec: Record "CSX Rec";
        Cust: Record "CSX Rec";
        RegNo: Code[20];
        Ticket: Code[20];
        Sale: Codeunit "NV7 Sale";
        Setup: Codeunit "CSX Setup";
        Front: Codeunit "NV7 Front";
        Msg: Label 'Payments approved', Locked = true;
        Ready: Boolean;

    procedure Init(RegIn: Code[20]; TicketIn: Code[20]; SaleIn: Codeunit "NV7 Sale"; SetupIn: Codeunit "CSX Setup"; FrontIn: Codeunit "NV7 Front")
    begin
        Clear(Rec);
        RegNo := RegIn;
        Ticket := TicketIn;
        Sale := SaleIn;
        Setup := SetupIn;
        Front := FrontIn;
        Ready := true;
    end;

    procedure Dirty()
    begin
        Rec.Code := 'P1';
        Cust."No." := 'P2';
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Pay[%1|%2|%3|%4|%5|%6|%7]', Rec.Code, Cust."No.", RegNo, Ticket, Ready, Msg, Sale.Ready()));
    end;
}

codeunit 91276 "NV7 Sale"
{
    var
        Rec: Record "CSX Rec";
        Unit: Record "CSX Rec";
        Last: Record "CSX Rec";
        Myself: Codeunit "NV7 Sale";
        Setup: Codeunit "CSX Setup";
        Front: Codeunit "NV7 Front";
        Line: Codeunit "NV7 Line";
        Pay: Codeunit "NV7 Pay";
        Modified: Boolean;
        Initialized: Boolean;
        Ended: Boolean;
        Retrieved: Boolean;
        Skip: Boolean;
        Sales: Decimal;
        Paid: Decimal;
        Change: Decimal;
        Rounding: Decimal;
        Total: Decimal;
        Payment: Decimal;
        DateText: Text;
        Receipt: Text;

    procedure InitNew(FrontIn: Codeunit "NV7 Front"; SetupIn: Codeunit "CSX Setup"; MyselfIn: Codeunit "NV7 Sale")
    begin
        Initialized := true;
        Front := FrontIn;
        Setup := SetupIn;
        Myself := MyselfIn;
        Clear(Rec);
        Clear(Retrieved);
        Rec."No." := 'R1';
        Line.Init(Myself, Setup, Front);
        Pay.Init('R', 'T', Myself, Setup, Front);
    end;

    procedure Ready(): Boolean
    begin
        exit(Initialized);
    end;

    procedure GetContext(var LineOut: Codeunit "NV7 Line"; var PayOut: Codeunit "NV7 Pay")
    begin
        LineOut := Line;
        PayOut := Pay;
    end;

    procedure Dirty()
    begin
        Rec."No." := 'R2';
        Unit.Code := 'X1';
        Last.Code := 'X2';
        Modified := true;
        Ended := true;
        Retrieved := true;
        Skip := true;
        Sales := 1;
        Paid := 2;
        Change := 3;
        Rounding := 4;
        Total := 5;
        Payment := 6;
        DateText := 'd';
        Receipt := 'r';
        Setup.Dirty();
        Front.Dirty();
        Line.Dirty();
        Pay.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Sale[%1|%2|%3|%4|%5|%6|%7|%8|%9|%10|%11|%12|%13|%14|%15|%16|%17|%18|%19|%20]', Rec."No.", Unit.Code, Last.Code, Modified, Initialized, Ended, Retrieved, Skip, Sales, Paid, Change, Rounding, Total, Payment, DateText, Receipt, Setup.State(), Front.State(), Line.State(), Pay.State()));
    end;

    procedure SelfReady(): Boolean
    begin
        exit(Myself.Ready());
    end;
}

codeunit 91277 "NV7 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NV7 Sess";
        Sale: Codeunit "NV7 Sale";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetSale(Sale);
    end;

    local procedure DirtyAll()
    begin
        Sale.Dirty();
        Sess.Dirty();
        Sess.FrontDirty();
    end;

    local procedure ReadAll(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        Observer.Observe(Prefix + ' sale', Sale.State());
        Observer.Observe(Prefix + ' sess', Sess.State());
        Observer.Observe(Prefix + ' front', Sess.FrontState());
        Observer.Observe(Prefix + ' sale self', Format(Sale.SelfReady()));
    end;

    [Test]
    procedure Tree_ClearAllAtEnd()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        DirtyAll();
        ReadAll(Observer, 'dirty');
        ClearAll();
        Observer.Expect('dirty sale', 'Sale[R2|X1|X2|Yes|Yes|Yes|Yes|Yes|1|2|3|4|5|6|d|r|Setup[S1|S*|S2|Yes|Yes|setup]|Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|32]|Stack[1|3|32]|1]|Line[L1|L2|L3|Yes|Variant is required|Yes]|Pay[P1|P2|R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('dirty sess', 'Sess[U1|1|1|1|1|1|open 83110 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[A1|Yes]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('dirty front', 'Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|32]|Stack[1|3|32]|1]');
        Observer.Expect('dirty sale self', 'Yes');
        Observer.Verify();
    end;

    // Depends on the test before it: reads the tree that Tree_ClearAllAtEnd left behind. Alone it fails (nothing was set up).
}
