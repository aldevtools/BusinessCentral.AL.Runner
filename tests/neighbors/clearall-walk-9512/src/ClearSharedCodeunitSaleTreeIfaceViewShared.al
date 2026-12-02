// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); the nodes 83100 to 83111 and the interface "CSX Serializable" of
//   ClearSharedCodeunitSaleTreeIfaceView.al; objects 83119 to 83125
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9512), observed first, then asserted.
// Facts: the tree of ClearSharedCodeunitSaleTreeIfaceView.al with one fact changed: the view (it implements "CSX Serializable") is ALSO
//   held by Front, a plain node of the shared tree. The session hands its view to Front (Front.SetView(View), a codeunit assignment)
//   in Construct(); Front prints it as its 11th field. Identity reads: a write through the session's handle (Cache := Yes), read through
//   Front's handle, then a write through Front's handle (Cache := No), read through the session's.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - ClearAll() in the test (at the end, and then read) resets the view IN PLACE, because Front reaches it: the session's view reads
//     View[0|0|Yes|No|One] as well (unlike ClearSharedCodeunitSaleTreeIfaceView.al, where it keeps its state). The rest of the tree reads
//     as in that file.
//   - The view stays one instance in its two holders after every ClearAll (in the test, at the end, inside the session): writes cross
//     both ways.
//   - ClearAll() inside the session and the second setup read as in ClearSharedCodeunitSaleTreeIfaceView.al, with Front's view reset.
//   Test order: Tree_NextTestReads reads the tree that Tree_ClearAllAtEnd left; they must run in declaration order in one codeunit run.
//   Not measured: see ClearSharedCodeunitSaleTreeIfaceView.al.
// BC versions: 27, 28, 29

codeunit 83119 "CSX1 Front"
{
    var
        Sess: Codeunit "CSX1 Sess";
        StackA: Codeunit "CSX Stack";
        StackB: Codeunit "CSX Stack";
        View: Codeunit "CSX View";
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

    procedure SetView(ViewIn: Codeunit "CSX View")
    begin
        View := ViewIn;
    end;

    procedure SetViewCache(NewCache: Boolean)
    begin
        View.SetCache(NewCache);
    end;

    procedure ViewState(): Text
    begin
        exit(View.Serialize());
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
        exit(StrSubstNo('Front[%1|%2|%3|%4|%5|%6|%7|%8|%9|%10|%11]', Names.Count(), Format(Resp), Ready, Flag, WfId, Step, Locked, StackA.State(), StackB.State(), Sess.Touched(), View.Serialize()));
    end;
}

codeunit 83120 "CSX1 Avail"
{
    var
        Cust: Record "CSX Rec";
        Sale: Codeunit "CSX1 Sale";

    procedure Init(SaleIn: Codeunit "CSX1 Sale")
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

codeunit 83121 "CSX1 Sess"
{
    SingleInstance = true;

    var
        Unit: Record "CSX Rec";
        Front: Codeunit "CSX1 Front";
        Sale: Codeunit "CSX1 Sale";
        Setup: Codeunit "CSX Setup";
        Avail: Codeunit "CSX1 Avail";
        Store: Codeunit "CSX Store";
        View: Codeunit "CSX View";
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
        Front.SetView(View);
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
        Front.SetView(View);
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

    procedure GetSale(var SaleOut: Codeunit "CSX1 Sale")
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

    procedure SetViewCache(NewCache: Boolean)
    begin
        View.SetCache(NewCache);
    end;

    procedure FrontSetViewCache(NewCache: Boolean)
    begin
        Front.SetViewCache(NewCache);
    end;

    procedure ViewState(): Text
    begin
        exit(View.Serialize());
    end;

    procedure FrontViewState(): Text
    begin
        exit(Front.ViewState());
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

codeunit 83122 "CSX1 Line"
{
    var
        Rec: Record "CSX Rec";
        xRec: Record "CSX Rec";
        Cust: Record "CSX Rec";
        Sale: Codeunit "CSX1 Sale";
        Setup: Codeunit "CSX Setup";
        Front: Codeunit "CSX1 Front";
        Msg: Label 'Variant is required', Locked = true;
        Ready: Boolean;

    procedure Init(SaleIn: Codeunit "CSX1 Sale"; SetupIn: Codeunit "CSX Setup"; FrontIn: Codeunit "CSX1 Front")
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

codeunit 83123 "CSX1 Pay"
{
    var
        Rec: Record "CSX Rec";
        Cust: Record "CSX Rec";
        RegNo: Code[20];
        Ticket: Code[20];
        Sale: Codeunit "CSX1 Sale";
        Setup: Codeunit "CSX Setup";
        Front: Codeunit "CSX1 Front";
        Msg: Label 'Payments approved', Locked = true;
        Ready: Boolean;

    procedure Init(RegIn: Code[20]; TicketIn: Code[20]; SaleIn: Codeunit "CSX1 Sale"; SetupIn: Codeunit "CSX Setup"; FrontIn: Codeunit "CSX1 Front")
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

codeunit 83124 "CSX1 Sale"
{
    var
        Rec: Record "CSX Rec";
        Unit: Record "CSX Rec";
        Last: Record "CSX Rec";
        Myself: Codeunit "CSX1 Sale";
        Setup: Codeunit "CSX Setup";
        Front: Codeunit "CSX1 Front";
        Line: Codeunit "CSX1 Line";
        Pay: Codeunit "CSX1 Pay";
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

    procedure InitNew(FrontIn: Codeunit "CSX1 Front"; SetupIn: Codeunit "CSX Setup"; MyselfIn: Codeunit "CSX1 Sale")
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

    procedure GetContext(var LineOut: Codeunit "CSX1 Line"; var PayOut: Codeunit "CSX1 Pay")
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

codeunit 83125 "CSX1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSX1 Sess";
        Sale: Codeunit "CSX1 Sale";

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

    // The view is one instance in its two holders: a write through the session's handle shows through Front's, and back.
    local procedure Identity(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        Sess.SetViewCache(true);
        Observer.Observe(Prefix + ' front view after sess write', Sess.FrontViewState());
        Sess.FrontSetViewCache(false);
        Observer.Observe(Prefix + ' sess view after front write', Sess.ViewState());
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
        Observer.Expect('dirty sale', 'Sale[R2|X1|X2|Yes|Yes|Yes|Yes|Yes|1|2|3|4|5|6|d|r|Setup[S1|S*|S2|Yes|Yes|setup]|Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|32]|Stack[1|3|32]|1|View[1|1|No|Yes|Two]]|Line[L1|L2|L3|Yes|Variant is required|Yes]|Pay[P1|P2|R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('dirty sess', 'Sess[U1|1|1|1|1|1|open 83110 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[A1|Yes]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('dirty front', 'Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|32]|Stack[1|3|32]|1|View[1|1|No|Yes|Two]]');
        Observer.Expect('dirty sale self', 'Yes');
        Observer.Verify();
    end;

    // Depends on the test before it: reads the tree that Tree_ClearAllAtEnd left behind. Alone it fails (nothing was set up).

    [Test]
    procedure Tree_SessionClearAll_OverDirtyTree()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        DirtyAll();
        Sess.ConstructObserved(Observer);
        ReadAll(Observer, 'after construct');
        Identity(Observer, 'after construct');
        Observer.Expect('construct pre sale', 'Sale[R2|X1|X2|Yes|Yes|Yes|Yes|Yes|1|2|3|4|5|6|d|r|Setup[S1|S*|S2|Yes|Yes|setup]|Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|32]|Stack[1|3|32]|1|View[1|1|No|Yes|Two]]|Line[L1|L2|L3|Yes|Variant is required|Yes]|Pay[P1|P2|R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('construct pre sess', 'Sess[U1|1|1|1|1|1|open 83110 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[A1|Yes]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('construct post sale', 'Sale[|||No|No|No|No|No|0|0|0|0|0|0|||Setup[|||No|No|]|Front[0||No|No|0||locked|Stack[0|0|32]|Stack[0|0|32]|0|View[0|0|Yes|No|One]]|Line[|||No|Variant is required|No]|Pay[||||No|Payments approved|No]]');
        Observer.Expect('construct post sess', 'Sess[|1|0|0|0|0|closed 0|Yes||0|No|No|Action failed|Setup[|||No|No|]|Avail[|No]|Store[0|0]|View[0|0|Yes|No|One]|Api[No|Mgr[0|0|0|0]]|Refresh[No|Leaf[0|0]|Leaf2[0|0]|Leaf3[0|0]]]');
        Observer.Expect('after construct sale', 'Sale[|||No|No|No|No|No|0|0|0|0|0|0|||Setup[S1|S*|S2|Yes|Yes|setup]|Front[0||Yes|No|0||locked|Stack[0|0|32]|Stack[0|0|32]|1|View[0|0|Yes|No|One]]|Line[|||No|Variant is required|No]|Pay[||||No|Payments approved|No]]');
        Observer.Expect('after construct sess', 'Sess[|1|0|0|0|0|closed 0|Yes||0|No|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[|No]|Store[0|0]|View[0|0|Yes|No|One]|Api[No|Mgr[0|0|0|0]]|Refresh[No|Leaf[0|0]|Leaf2[0|0]|Leaf3[0|0]]]');
        Observer.Expect('after construct front', 'Front[0||Yes|No|0||locked|Stack[0|0|32]|Stack[0|0|32]|1|View[0|0|Yes|No|One]]');
        Observer.Expect('after construct sale self', 'No');
        Observer.Expect('after construct front view after sess write', 'View[0|0|Yes|Yes|One]');
        Observer.Expect('after construct sess view after front write', 'View[0|0|Yes|No|One]');
        Observer.Verify();
    end;

    [Test]
    procedure Tree_SecondSetup_SharedAgain()
    var
        Observer: Codeunit "Probe Observer";
        L: Codeunit "CSX1 Line";
        P: Codeunit "CSX1 Pay";
    begin
        Setup();
        Sale.GetContext(L, P);
        ReadAll(Observer, 'fresh');
        DirtyAll();
        ReadAll(Observer, 'dirty');
        Observer.Observe('line', L.State());
        Observer.Observe('pay', P.State());
        Identity(Observer, 'dirty');
        Observer.Expect('fresh sale', 'Sale[R1|||No|Yes|No|No|No|0|0|0|0|0|0|||Setup[|||No|No|]|Front[0||Yes|No|0||locked|Stack[0|0|32]|Stack[0|0|32]|1|View[0|0|Yes|No|One]]|Line[|||Yes|Variant is required|Yes]|Pay[||R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('fresh sess', 'Sess[|1|0|0|0|0|closed 0|Yes||0|No|Yes|Action failed|Setup[|||No|No|]|Avail[|Yes]|Store[0|0]|View[0|0|Yes|No|One]|Api[No|Mgr[0|0|0|0]]|Refresh[No|Leaf[0|0]|Leaf2[0|0]|Leaf3[0|0]]]');
        Observer.Expect('fresh front', 'Front[0||Yes|No|0||locked|Stack[0|0|32]|Stack[0|0|32]|1|View[0|0|Yes|No|One]]');
        Observer.Expect('fresh sale self', 'Yes');
        Observer.Expect('dirty sale', 'Sale[R2|X1|X2|Yes|Yes|Yes|Yes|Yes|1|2|3|4|5|6|d|r|Setup[S1|S*|S2|Yes|Yes|setup]|Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|32]|Stack[1|3|32]|1|View[1|1|No|Yes|Two]]|Line[L1|L2|L3|Yes|Variant is required|Yes]|Pay[P1|P2|R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('dirty sess', 'Sess[U1|1|1|1|1|1|open 83110 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[A1|Yes]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('dirty front', 'Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|32]|Stack[1|3|32]|1|View[1|1|No|Yes|Two]]');
        Observer.Expect('dirty sale self', 'Yes');
        Observer.Expect('line', 'Line[L1|L2|L3|Yes|Variant is required|Yes]');
        Observer.Expect('pay', 'Pay[P1|P2|R|T|Yes|Payments approved|Yes]');
        Observer.Expect('dirty front view after sess write', 'View[1|1|No|Yes|Two]');
        Observer.Expect('dirty sess view after front write', 'View[1|1|No|No|Two]');
        Observer.Verify();
    end;

    [Test]
    procedure Tree_ClearAllSameTest()
    var
        Observer: Codeunit "Probe Observer";
        L: Codeunit "CSX1 Line";
        P: Codeunit "CSX1 Pay";
    begin
        Setup();
        Sale.GetContext(L, P);
        DirtyAll();
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Identity(Observer, 'after clearall');
        Observer.Observe('line', L.State());
        Observer.Observe('pay', P.State());
        Observer.Expect('after clearall sale', 'Sale[|||No|No|No|No|No|0|0|0|0|0|0|||Setup[|||No|No|]|Front[0||No|No|0||locked|Stack[0|0|32]|Stack[0|0|32]|1|View[0|0|Yes|No|One]]|Line[|||No|Variant is required|No]|Pay[||||No|Payments approved|No]]');
        Observer.Expect('after clearall sess', 'Sess[U1|1|1|1|1|1|open 83110 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[|||No|No|]|Avail[A1|No]|Store[1|1]|View[0|0|Yes|No|One]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('after clearall front', 'Front[0||No|No|0||locked|Stack[0|0|32]|Stack[0|0|32]|1|View[0|0|Yes|No|One]]');
        Observer.Expect('after clearall sale self', 'No');
        Observer.Expect('after clearall front view after sess write', 'View[0|0|Yes|Yes|One]');
        Observer.Expect('after clearall sess view after front write', 'View[0|0|Yes|No|One]');
        Observer.Expect('line', 'Line[|||No|Variant is required|No]');
        Observer.Expect('pay', 'Pay[||||No|Payments approved|No]');
        Observer.Verify();
    end;
}
