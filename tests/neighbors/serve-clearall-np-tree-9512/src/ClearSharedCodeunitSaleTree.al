// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); objects 83201 to 83217 and 83219; the table "CSB Rec" (83218) is
//   also used by the four ClearSharedCodeunitTree*.al files, the other objects of this file only here
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9657, follows ClearSharedCodeunitSelfHold.al and ClearSharedCodeunitSelfTreeKinds.al on
//   ClearAll of a codeunit that holds itself), observed first, then asserted.
// Facts: ClearAll of a codeunit global Sale whose tree is wider than the earlier probes: Sale holds itself, Setup, Front, Line and Pay;
//   Line and Pay hold Sale back, Setup and Front; Setup and Front are the SAME instances in four holders; Front holds a SingleInstance
//   session codeunit and two Stack instances; the session holds Front, Sale, the same Setup, and nodes only it holds (Avail -> Sale,
//   Store, View, TaskApi -> TaskMgr, Refresh -> three leaves). Globals: Record, Boolean, Decimal, Text, Code, Guid, Enum, Variant,
//   Label (Locked), List, Dictionary (also nested), JsonObject, JsonArray, array[1024] of RecordRef, temporary Record.
//   State text: every node prints its globals; "Sale[...]" = the sale with the state of its Setup, Front, Line and Pay.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - ClearAll() as the last statement of a test (Tree_ClearAllAtEnd, read in Tree_NextTestReads) and ClearAll() followed by a read
//     in the same test (Tree_ClearAllSameTest): Sale and every non-SingleInstance node reachable from it (Setup, Front, Line, Pay, both
//     Stacks) are reset IN PLACE: Records read empty with no filter, Booleans No, Decimals 0, Text empty, Variant empty, List
//     count 0, the Label keeps its text. Setup is the instance the session holds: the session's reads of Setup are reset too.
//     Sale.Myself is the same instance, reset (the sale reads "not ready" through itself). Line and Pay taken before the clear stay
//     the same instances and read reset.
//   - The SingleInstance session keeps its own globals (Unit code, temporary record row, dictionaries, open RecordRef with its filter 'Code: U*'
//     still set (read through GetFilters, which raises on a closed RecordRef), Action text, Counter, flags). The nodes only the session holds (Avail, Store, View, TaskApi, Refresh and its leaves) keep their state;
//     Avail reads the reset sale. The session's counter reached through Front (Touched) stays 1.
//   - ClearAll() inside the SingleInstance session (Tree_SessionClearAll_OverDirtyTree) over a dirty tree: right after it the
//     session's own globals are reset (Unit code empty, dictionaries empty, Counter 0, Started No, Action empty), the nodes only it
//     held are reset as well (Avail, Store, View, TaskApi, Refresh and its leaves read their defaults), the temporary record keeps its row
//     and the RecordRef array element is closed (GetFilters raises, Number() returns 0; it read open with its filter before). The shared tree (Sale, Setup, Front, Line, Pay) reads reset. The session's handles
//     still point at the shared instances: a write through its Setup handle after the ClearAll shows in the test's Sale, and
//     Front.Init() through its Front handle shows in the test's tree.
//   - A second setup in the next test (Tree_SecondSetup_SharedAgain: ClearAll in the session, Clear(Sale), a new sale) gives a fresh
//     sale that is shared with the session again: writes through the sale show in the session's reads of Setup and Front.
//   Test order: Tree_NextTestReads reads the tree that the test before it (Tree_ClearAllAtEnd) left: Tree_ClearAllAtEnd must run
//   first, in declaration order, in the same codeunit run. It cannot be self-contained, because the fact is "the NEXT test reads". The
//   other cells call Setup() themselves and stand alone.
//   Not measured (a runner must refuse these; the next probe of this topic measures them):
//   - kinds absent from the tree: Date, DateTime, Option, BigInteger, Time, Duration, Char, DateFormula, TextBuilder, FieldRef, KeyRef,
//     streams, Interface, and a List or Dictionary OF CODEUNITS that holds the store;
//   - a Variant that holds a codeunit (ClearSharedCodeunitSelfTreeKinds.al measured that one);
//   - a temporary Record with rows inside a node that is reset in place (the temporary record of this probe sits only in the SingleInstance
//     session), a Record with inserted rows, a RecordRef with a loaded row;
//   - an owner that is a plain or a SingleInstance codeunit (the owner here is always the test codeunit's global), holders in another test
//     codeunit, a tree deeper than the sale tree here reaches, a SingleInstance node deeper than two levels;
//   - a ClearAll that runs inside a codeunit started with Codeunit.Run.
// BC versions: 27, 28, 29

codeunit 83201 "CSB Setup"
{
    var
        Rec: Record "CSB Rec";
        Cust: Record "CSB Rec";
        Ready: Boolean;
        Flag: Boolean;
        Name: Text;

    procedure Dirty()
    begin
        Rec.Code := 'S1';
        Rec.SetFilter(Code, 'S*');
        Cust."No." := 'S2';
        Ready := true;
        Flag := true;
        Name := 'setup';
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Setup[%1|%2|%3|%4|%5|%6]', Rec.Code, Rec.GetFilter(Code), Cust."No.", Ready, Flag, Name));
    end;
}

codeunit 83202 "CSB Stack"
{
    var
        EmptyErr: Label 'Cannot peek into an empty stack.';
        Items: List of [Integer];
        Count: Integer;

    procedure Dirty()
    begin
        if Items.Count() = 0 then
            Items.Add(7);
        Count := 3;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Stack[%1|%2|%3]', Items.Count(), Count, EmptyErr));
    end;
}

codeunit 83203 "CSB Front"
{
    var
        Sess: Codeunit "CSB Sess";
        StackA: Codeunit "CSB Stack";
        StackB: Codeunit "CSB Stack";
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

codeunit 83204 "CSB Avail"
{
    var
        Cust: Record "CSB Rec";
        Sale: Codeunit "CSB Sale";

    procedure Init(SaleIn: Codeunit "CSB Sale")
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

codeunit 83205 "CSB Store"
{
    var
        Sets: JsonObject;
        Sources: JsonArray;

    procedure Dirty()
    begin
        if not Sets.Contains('k') then
            Sets.Add('k', 1);
        if Sources.Count() = 0 then
            Sources.Add(1);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|%2]', Sets.Keys().Count(), Sources.Count()));
    end;
}

codeunit 83206 "CSB View"
{
    var
        Content: JsonObject;
        Menus: JsonArray;
        Id: Guid;
        Cache: Boolean;
        Kind: Enum "CSB Kind";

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

    procedure State(): Text
    begin
        exit(StrSubstNo('View[%1|%2|%3|%4|%5]', Content.Keys().Count(), Menus.Count(), IsNullGuid(Id), Cache, Kind));
    end;
}

codeunit 83207 "CSB TaskMgr"
{
    var
        Map: Dictionary of [Integer, Integer];
        Params: Dictionary of [Integer, Dictionary of [Text, Text]];
        Queue: List of [Integer];
        LastId: Integer;

    procedure Dirty()
    var
        Inner: Dictionary of [Text, Text];
    begin
        Map.Set(1, 2);
        Inner.Add('a', 'b');
        Params.Set(1, Inner);
        if Queue.Count() = 0 then
            Queue.Add(4);
        LastId := 5;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Mgr[%1|%2|%3|%4]', Map.Count(), Params.Count(), Queue.Count(), LastId));
    end;
}

codeunit 83208 "CSB TaskApi"
{
    var
        Mgr: Codeunit "CSB TaskMgr";
        Ready: Boolean;

    procedure Dirty()
    begin
        Ready := true;
        Mgr.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Api[%1|%2]', Ready, Mgr.State()));
    end;
}

codeunit 83209 "CSB Refresh Leaf"
{
    var
        Rows: Dictionary of [Text, Text];
        New: Dictionary of [Text, Boolean];

    procedure Dirty()
    begin
        Rows.Set('a', 'b');
        New.Set('a', true);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Leaf[%1|%2]', Rows.Count(), New.Count()));
    end;
}

codeunit 83210 "CSB Refresh Leaf2"
{
    var
        Rows: Dictionary of [Text, Text];
        New: Dictionary of [Text, Boolean];

    procedure Dirty()
    begin
        Rows.Set('a', 'b');
        New.Set('a', true);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Leaf2[%1|%2]', Rows.Count(), New.Count()));
    end;
}

codeunit 83211 "CSB Refresh Leaf3"
{
    var
        Rows: Dictionary of [Text, Text];
        New: Dictionary of [Text, Boolean];

    procedure Dirty()
    begin
        Rows.Set('a', 'b');
        New.Set('a', true);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Leaf3[%1|%2]', Rows.Count(), New.Count()));
    end;
}

codeunit 83212 "CSB Refresh"
{
    var
        A: Codeunit "CSB Refresh Leaf";
        B: Codeunit "CSB Refresh Leaf2";
        C: Codeunit "CSB Refresh Leaf3";
        All: Boolean;

    procedure Dirty()
    begin
        All := true;
        A.Dirty();
        B.Dirty();
        C.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Refresh[%1|%2|%3|%4]', All, A.State(), B.State(), C.State()));
    end;
}

codeunit 83213 "CSB Sess"
{
    SingleInstance = true;

    var
        Unit: Record "CSB Rec";
        Front: Codeunit "CSB Front";
        Sale: Codeunit "CSB Sale";
        Setup: Codeunit "CSB Setup";
        Avail: Codeunit "CSB Avail";
        Store: Codeunit "CSB Store";
        View: Codeunit "CSB View";
        Api: Codeunit "CSB TaskApi";
        Refresh: Codeunit "CSB Refresh";
        IntMap: Dictionary of [Text, Integer];
        DecMap: Dictionary of [Text, Decimal];
        TxtMap: Dictionary of [Text, Text];
        GuidMap: Dictionary of [Text, Guid];
        Refs: array[1024] of RecordRef;
        Temp: Record "CSB Rec" temporary;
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

    procedure GetSale(var SaleOut: Codeunit "CSB Sale")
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
        Refs[1].Open(Database::"CSB Rec");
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
        exit(StrSubstNo('Sess[%1|%2|%3|%4|%5|%6|%7|%8|%9|%10|%11|%12|%13|%14|%15|%16|%17|%18|%19]', Unit.Code, Temp.Count(), IntMap.Count(), DecMap.Count(), TxtMap.Count(), GuidMap.Count(), RefOpen(), IsNullGuid(ActionId), Action, Counter, InAction, Started, Err, Setup.State(), Avail.State(), Store.State(), View.State(), Api.State(), Refresh.State()));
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

codeunit 83214 "CSB Line"
{
    var
        Rec: Record "CSB Rec";
        xRec: Record "CSB Rec";
        Cust: Record "CSB Rec";
        Sale: Codeunit "CSB Sale";
        Setup: Codeunit "CSB Setup";
        Front: Codeunit "CSB Front";
        Msg: Label 'Variant is required', Locked = true;
        Ready: Boolean;

    procedure Init(SaleIn: Codeunit "CSB Sale"; SetupIn: Codeunit "CSB Setup"; FrontIn: Codeunit "CSB Front")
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

codeunit 83215 "CSB Pay"
{
    var
        Rec: Record "CSB Rec";
        Cust: Record "CSB Rec";
        RegNo: Code[20];
        Ticket: Code[20];
        Sale: Codeunit "CSB Sale";
        Setup: Codeunit "CSB Setup";
        Front: Codeunit "CSB Front";
        Msg: Label 'Payments approved', Locked = true;
        Ready: Boolean;

    procedure Init(RegIn: Code[20]; TicketIn: Code[20]; SaleIn: Codeunit "CSB Sale"; SetupIn: Codeunit "CSB Setup"; FrontIn: Codeunit "CSB Front")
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

codeunit 83216 "CSB Sale"
{
    var
        Rec: Record "CSB Rec";
        Unit: Record "CSB Rec";
        Last: Record "CSB Rec";
        Myself: Codeunit "CSB Sale";
        Setup: Codeunit "CSB Setup";
        Front: Codeunit "CSB Front";
        Line: Codeunit "CSB Line";
        Pay: Codeunit "CSB Pay";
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

    procedure InitNew(FrontIn: Codeunit "CSB Front"; SetupIn: Codeunit "CSB Setup"; MyselfIn: Codeunit "CSB Sale")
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

    procedure GetContext(var LineOut: Codeunit "CSB Line"; var PayOut: Codeunit "CSB Pay")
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

table 83218 "CSB Rec"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "No."; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

enum 83219 "CSB Kind"
{
    value(0; One) { }
    value(1; Two) { }
}

codeunit 83217 "CSB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSB Sess";
        Sale: Codeunit "CSB Sale";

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
        Observer.Expect('dirty sale', 'Sale[R2|X1|X2|Yes|Yes|Yes|Yes|Yes|1|2|3|4|5|6|d|r|Setup[S1|S*|S2|Yes|Yes|setup]|Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|Cannot peek into an empty stack.]|Stack[1|3|Cannot peek into an empty stack.]|1]|Line[L1|L2|L3|Yes|Variant is required|Yes]|Pay[P1|P2|R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('dirty sess', 'Sess[U1|1|1|1|1|1|open 83218 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[A1|Yes]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('dirty front', 'Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|Cannot peek into an empty stack.]|Stack[1|3|Cannot peek into an empty stack.]|1]');
        Observer.Expect('dirty sale self', 'Yes');
        Observer.Verify();
    end;

    // Depends on the test before it: reads the tree that Tree_ClearAllAtEnd left behind. Alone it fails (nothing was set up).
    [Test]
    procedure Tree_NextTestReads()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ReadAll(Observer, 'next test');
        Observer.Expect('next test sale', 'Sale[|||No|No|No|No|No|0|0|0|0|0|0|||Setup[|||No|No|]|Front[0||No|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]|Line[|||No|Variant is required|No]|Pay[||||No|Payments approved|No]]');
        Observer.Expect('next test sess', 'Sess[U1|1|1|1|1|1|open 83218 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[|||No|No|]|Avail[A1|No]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('next test front', 'Front[0||No|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]');
        Observer.Expect('next test sale self', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Tree_SessionClearAll_OverDirtyTree()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        DirtyAll();
        Sess.ConstructObserved(Observer);
        ReadAll(Observer, 'after construct');
        Observer.Expect('construct pre sale', 'Sale[R2|X1|X2|Yes|Yes|Yes|Yes|Yes|1|2|3|4|5|6|d|r|Setup[S1|S*|S2|Yes|Yes|setup]|Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|Cannot peek into an empty stack.]|Stack[1|3|Cannot peek into an empty stack.]|1]|Line[L1|L2|L3|Yes|Variant is required|Yes]|Pay[P1|P2|R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('construct pre sess', 'Sess[U1|1|1|1|1|1|open 83218 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[A1|Yes]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('construct post sale', 'Sale[|||No|No|No|No|No|0|0|0|0|0|0|||Setup[|||No|No|]|Front[0||No|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|0]|Line[|||No|Variant is required|No]|Pay[||||No|Payments approved|No]]');
        Observer.Expect('construct post sess', 'Sess[|1|0|0|0|0|closed 0|Yes||0|No|No|Action failed|Setup[|||No|No|]|Avail[|No]|Store[0|0]|View[0|0|Yes|No|One]|Api[No|Mgr[0|0|0|0]]|Refresh[No|Leaf[0|0]|Leaf2[0|0]|Leaf3[0|0]]]');
        Observer.Expect('after construct sale', 'Sale[|||No|No|No|No|No|0|0|0|0|0|0|||Setup[S1|S*|S2|Yes|Yes|setup]|Front[0||Yes|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]|Line[|||No|Variant is required|No]|Pay[||||No|Payments approved|No]]');
        Observer.Expect('after construct sess', 'Sess[|1|0|0|0|0|closed 0|Yes||0|No|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[|No]|Store[0|0]|View[0|0|Yes|No|One]|Api[No|Mgr[0|0|0|0]]|Refresh[No|Leaf[0|0]|Leaf2[0|0]|Leaf3[0|0]]]');
        Observer.Expect('after construct front', 'Front[0||Yes|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]');
        Observer.Expect('after construct sale self', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure Tree_SecondSetup_SharedAgain()
    var
        Observer: Codeunit "Probe Observer";
        L: Codeunit "CSB Line";
        P: Codeunit "CSB Pay";
    begin
        Setup();
        Sale.GetContext(L, P);
        ReadAll(Observer, 'fresh');
        DirtyAll();
        ReadAll(Observer, 'dirty');
        Observer.Observe('line', L.State());
        Observer.Observe('pay', P.State());
        Observer.Expect('fresh sale', 'Sale[R1|||No|Yes|No|No|No|0|0|0|0|0|0|||Setup[|||No|No|]|Front[0||Yes|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]|Line[|||Yes|Variant is required|Yes]|Pay[||R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('fresh sess', 'Sess[|1|0|0|0|0|closed 0|Yes||0|No|Yes|Action failed|Setup[|||No|No|]|Avail[|Yes]|Store[0|0]|View[0|0|Yes|No|One]|Api[No|Mgr[0|0|0|0]]|Refresh[No|Leaf[0|0]|Leaf2[0|0]|Leaf3[0|0]]]');
        Observer.Expect('fresh front', 'Front[0||Yes|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]');
        Observer.Expect('fresh sale self', 'Yes');
        Observer.Expect('dirty sale', 'Sale[R2|X1|X2|Yes|Yes|Yes|Yes|Yes|1|2|3|4|5|6|d|r|Setup[S1|S*|S2|Yes|Yes|setup]|Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|Cannot peek into an empty stack.]|Stack[1|3|Cannot peek into an empty stack.]|1]|Line[L1|L2|L3|Yes|Variant is required|Yes]|Pay[P1|P2|R|T|Yes|Payments approved|Yes]]');
        Observer.Expect('dirty sess', 'Sess[U1|1|1|1|1|1|open 83218 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[S1|S*|S2|Yes|Yes|setup]|Avail[A1|Yes]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('dirty front', 'Front[1|resp|Yes|Yes|9|step|locked|Stack[1|3|Cannot peek into an empty stack.]|Stack[1|3|Cannot peek into an empty stack.]|1]');
        Observer.Expect('dirty sale self', 'Yes');
        Observer.Expect('line', 'Line[L1|L2|L3|Yes|Variant is required|Yes]');
        Observer.Expect('pay', 'Pay[P1|P2|R|T|Yes|Payments approved|Yes]');
        Observer.Verify();
    end;

    [Test]
    procedure Tree_ClearAllSameTest()
    var
        Observer: Codeunit "Probe Observer";
        L: Codeunit "CSB Line";
        P: Codeunit "CSB Pay";
    begin
        Setup();
        Sale.GetContext(L, P);
        DirtyAll();
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Observer.Observe('line', L.State());
        Observer.Observe('pay', P.State());
        Observer.Expect('after clearall sale', 'Sale[|||No|No|No|No|No|0|0|0|0|0|0|||Setup[|||No|No|]|Front[0||No|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]|Line[|||No|Variant is required|No]|Pay[||||No|Payments approved|No]]');
        Observer.Expect('after clearall sess', 'Sess[U1|1|1|1|1|1|open 83218 [Code: U*]|No|act|4|Yes|Yes|Action failed|Setup[|||No|No|]|Avail[A1|No]|Store[1|1]|View[1|1|No|Yes|Two]|Api[Yes|Mgr[1|1|1|5]]|Refresh[Yes|Leaf[1|1]|Leaf2[1|1]|Leaf3[1|1]]]');
        Observer.Expect('after clearall front', 'Front[0||No|No|0||locked|Stack[0|0|Cannot peek into an empty stack.]|Stack[0|0|Cannot peek into an empty stack.]|1]');
        Observer.Expect('after clearall sale self', 'No');
        Observer.Expect('line', 'Line[|||No|Variant is required|No]');
        Observer.Expect('pay', 'Pay[||||No|Payments approved|No]');
        Observer.Verify();
    end;
}
