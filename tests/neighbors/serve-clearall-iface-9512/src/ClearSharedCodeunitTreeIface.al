// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); objects 83280 to 83290 and the interfaces "CSI Get Set" and "CSI Twice" (also used by
//   ClearSharedCodeunitTreeIfaceVar.al and ClearSharedCodeunitTreeIfaceTestGlobal.al)
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9512), observed first, then asserted.
// Facts: ClearAll of a test codeunit global whose tree holds nodes that IMPLEMENT interfaces, each held through a CODEUNIT variable.
//   The same shape as ClearSharedCodeunitTreeDiamond.al (a store that holds itself, a SingleInstance session that holds the store),
//   with a chain Store (level 0) -> Front (1) -> Mid (2) -> Low (3) and these interface nodes, Integers only:
//   "CSI V2" (one interface) at level 2 under Front; "CSI V3" (two interfaces) at level 3 under Mid; "CSI V4" at level 4 under Low;
//   "CSI VS" at level 3, the SAME instance held by Mid and Low; "CSI SV" held only by the SingleInstance session "CSI A Sess",
//   which sits at level 2 under Front and holds the store.
//   Cells: ClearAllAtEnd + NextTestReads (ClearAll() last in the test, the next test reads), ClearAllSameTest (ClearAll() then read;
//   a local Interface variable of the test method took V2 before), ClearAllInHelper (ClearAll() in a local procedure of the test
//   codeunit), SessionClearAll_OverDirtyTree (ClearAll() inside the session).
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - ClearAll in the test method and in a helper of the test codeunit give the same result: the store and every node it reaches
//     (V2, V3, V4, VS included) are reset in place (Integers 0); the session keeps its count and SV keeps its value (66).
//   - VS is still one instance: a write through Mid shows through Low. Store links (myself, back) and the session's handle still point
//     at the same store (writes cross both ways).
//   - The local Interface variable taken before the ClearAll still points at V2 ("is" Yes), reads it reset (0), and a write through it
//     shows in the tree.
//   - ClearAll inside the session also resets SV and the session's count, and the whole tree.
//   Test order: NextTestReads reads the tree ClearAllAtEnd left; they must run in declaration order in one codeunit run.
//   Not measured (a runner must refuse these): interface nodes that hold other kinds than Integers and codeunits, a List, Dictionary
//   or Variant holding an interface, an interface node that is SingleInstance, ClearAll in a codeunit run by Codeunit.Run, other owners.
// BC versions: 27, 28, 29

interface "CSI Get Set"
{
    procedure GetN(): Integer;
    procedure SetN(V: Integer);
}

interface "CSI Twice"
{
    procedure GetTwice(): Integer;
    procedure SetHalf(V: Integer);
}

codeunit 83280 "CSI V2" implements "CSI Get Set"
{
    var
        N: Integer;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;
}

codeunit 83281 "CSI V3" implements "CSI Get Set", "CSI Twice"
{
    var
        N: Integer;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetTwice(): Integer
    begin
        exit(2 * N);
    end;

    procedure SetHalf(V: Integer)
    begin
        N := V;
    end;
}

codeunit 83282 "CSI V4" implements "CSI Get Set"
{
    var
        N: Integer;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;
}

codeunit 83283 "CSI VS" implements "CSI Get Set"
{
    var
        N: Integer;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;
}

codeunit 83284 "CSI SV" implements "CSI Get Set"
{
    var
        N: Integer;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;
}

codeunit 83285 "CSI A Low"
{
    var
        N: Integer;
        V4: Codeunit "CSI V4";
        VS: Codeunit "CSI VS";

    procedure Init(VSIn: Codeunit "CSI VS")
    begin
        VS := VSIn;
    end;

    procedure Dirty()
    begin
        N := 4;
        V4.SetN(40);
    end;

    procedure VSN(): Integer
    begin
        exit(VS.GetN());
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Low[%1|v4 %2|vs %3]', N, V4.GetN(), VS.GetN()));
    end;
}

codeunit 83286 "CSI A Mid"
{
    var
        N: Integer;
        Low: Codeunit "CSI A Low";
        V3: Codeunit "CSI V3";
        VS: Codeunit "CSI VS";

    procedure Init()
    begin
        Low.Init(VS);
    end;

    procedure Dirty()
    begin
        N := 3;
        V3.SetN(30);
        VS.SetN(35);
        Low.Dirty();
    end;

    procedure SetVS(V: Integer)
    begin
        VS.SetN(V);
    end;

    procedure VSViaLow(): Integer
    begin
        exit(Low.VSN());
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Mid[%1|v3 %2 twice %3|vs %4|%5]', N, V3.GetN(), V3.GetTwice(), VS.GetN(), Low.State()));
    end;
}

codeunit 83287 "CSI A Front"
{
    var
        N: Integer;
        Back: Codeunit "CSI A Store";
        Sess: Codeunit "CSI A Sess";
        Mid: Codeunit "CSI A Mid";
        V2: Codeunit "CSI V2";

    procedure Init(StoreIn: Codeunit "CSI A Store")
    begin
        Back := StoreIn;
        Mid.Init();
    end;

    procedure Dirty()
    begin
        N := 2;
        V2.SetN(20);
        Mid.Dirty();
        Sess.DirtyOwn();
    end;

    procedure GetV2(var I: Interface "CSI Get Set")
    begin
        I := V2;
    end;

    procedure SetVSViaMid(V: Integer)
    begin
        Mid.SetVS(V);
    end;

    procedure VSViaLow(): Integer
    begin
        exit(Mid.VSViaLow());
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Front[%1|back %2|v2 %3|sess %4|%5]', N, Back.GetN(), V2.GetN(), Sess.GetCount(), Mid.State()));
    end;
}

codeunit 83288 "CSI A Store"
{
    var
        N: Integer;
        Myself: Codeunit "CSI A Store";
        Front: Codeunit "CSI A Front";

    procedure Init(ThisIn: Codeunit "CSI A Store")
    begin
        Myself := ThisIn;
        Front.Init(ThisIn);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure Dirty()
    begin
        N := 1;
        Front.Dirty();
    end;

    procedure GetV2(var I: Interface "CSI Get Set")
    begin
        Front.GetV2(I);
    end;

    procedure SetVSViaMid(V: Integer)
    begin
        Front.SetVSViaMid(V);
    end;

    procedure VSViaLow(): Integer
    begin
        exit(Front.VSViaLow());
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|%3]', N, Myself.GetN(), Front.State()));
    end;
}

codeunit 83289 "CSI A Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSI A Store";
        SV: Codeunit "CSI SV";
        Count: Integer;

    procedure Construct()
    begin
        ClearAll();
    end;

    // The same as Construct(), reading the tree before ClearAll() and right after it.
    procedure ConstructObserved(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Observe('construct pre store', Store.State());
        Observer.Observe('construct pre sess', State());
        ClearAll();
        Observer.Observe('construct post store', Store.State());
        Observer.Observe('construct post sess', State());
    end;

    procedure Start()
    begin
        Clear(Store);
        Store.Init(Store);
        Count := 6;
    end;

    procedure DirtyOwn()
    begin
        SV.SetN(66);
    end;

    procedure GetCount(): Integer
    begin
        exit(Count);
    end;

    procedure GetStore(var StoreOut: Codeunit "CSI A Store")
    begin
        StoreOut := Store;
    end;

    procedure StoreN(): Integer
    begin
        exit(Store.GetN());
    end;

    procedure SetStoreN(V: Integer)
    begin
        Store.SetN(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Sess[%1|sv %2|%3]', Count, SV.GetN(), Store.State()));
    end;
}

codeunit 83290 "CSI A Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSI A Sess";
        S: Codeunit "CSI A Store";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
    end;

    local procedure ClearViaHelper()
    begin
        ClearAll();
    end;

    local procedure ReadAll(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        Observer.Observe(Prefix + ' store', S.State());
        Observer.Observe(Prefix + ' sess', Sess.State());
    end;

    // A write through the test's variable shows through the session's handle, and back; a write through the shared node VS from
    // Mid shows when read through Low.
    local procedure Cross(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        S.SetN(77);
        Observer.Observe(Prefix + ' cross to sess', Format(Sess.StoreN()));
        Sess.SetStoreN(78);
        Observer.Observe(Prefix + ' cross to test', Format(S.GetN()));
        S.SetVSViaMid(55);
        Observer.Observe(Prefix + ' shared vs mid to low', Format(S.VSViaLow()));
    end;

    [Test]
    procedure ClearAllAtEnd()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        S.Dirty();
        ReadAll(Observer, 'dirty');
        ClearAll();
        Observer.Expect('dirty store', 'Store[1|myself 1|Front[2|back 1|v2 20|sess 6|Mid[3|v3 30 twice 60|vs 35|Low[4|v4 40|vs 35]]]]');
        Observer.Expect('dirty sess', 'Sess[6|sv 66|Store[1|myself 1|Front[2|back 1|v2 20|sess 6|Mid[3|v3 30 twice 60|vs 35|Low[4|v4 40|vs 35]]]]]');
        Observer.Verify();
    end;


    [Test]
    procedure ClearAllSameTest()
    var
        Observer: Codeunit "Probe Observer";
        IL: Interface "CSI Get Set";
    begin
        Setup();
        S.Dirty();
        S.GetV2(IL);
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Observer.Observe('local iface to v2 is', Format(IL is "CSI Get Set"));
        Observer.Observe('local iface to v2 n', Format(IL.GetN()));
        IL.SetN(23);
        Observer.Observe('local iface write seen by tree', S.State());
        Cross(Observer, 'after clearall');
        Observer.Expect('after clearall store', 'Store[0|myself 0|Front[0|back 0|v2 0|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Expect('after clearall sess', 'Sess[6|sv 66|Store[0|myself 0|Front[0|back 0|v2 0|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]]');
        Observer.Expect('local iface to v2 is', 'Yes');
        Observer.Expect('local iface to v2 n', '0');
        Observer.Expect('local iface write seen by tree', 'Store[0|myself 0|Front[0|back 0|v2 23|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Expect('after clearall cross to sess', '77');
        Observer.Expect('after clearall cross to test', '78');
        Observer.Expect('after clearall shared vs mid to low', '55');
        Observer.Verify();
    end;

    [Test]
    procedure ClearAllInHelper()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        S.Dirty();
        ClearViaHelper();
        ReadAll(Observer, 'after helper');
        Cross(Observer, 'after helper');
        Observer.Expect('after helper store', 'Store[0|myself 0|Front[0|back 0|v2 0|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Expect('after helper sess', 'Sess[6|sv 66|Store[0|myself 0|Front[0|back 0|v2 0|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]]');
        Observer.Expect('after helper cross to sess', '77');
        Observer.Expect('after helper cross to test', '78');
        Observer.Expect('after helper shared vs mid to low', '55');
        Observer.Verify();
    end;

    [Test]
    procedure SessionClearAll_OverDirtyTree()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        S.Dirty();
        Sess.ConstructObserved(Observer);
        ReadAll(Observer, 'after construct');
        Cross(Observer, 'after construct');
        Observer.Expect('construct pre store', 'Store[1|myself 1|Front[2|back 1|v2 20|sess 6|Mid[3|v3 30 twice 60|vs 35|Low[4|v4 40|vs 35]]]]');
        Observer.Expect('construct pre sess', 'Sess[6|sv 66|Store[1|myself 1|Front[2|back 1|v2 20|sess 6|Mid[3|v3 30 twice 60|vs 35|Low[4|v4 40|vs 35]]]]]');
        Observer.Expect('construct post store', 'Store[0|myself 0|Front[0|back 0|v2 0|sess 0|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Expect('construct post sess', 'Sess[0|sv 0|Store[0|myself 0|Front[0|back 0|v2 0|sess 0|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]]');
        Observer.Expect('after construct store', 'Store[0|myself 0|Front[0|back 0|v2 0|sess 0|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Expect('after construct sess', 'Sess[0|sv 0|Store[0|myself 0|Front[0|back 0|v2 0|sess 0|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]]');
        Observer.Expect('after construct cross to sess', '77');
        Observer.Expect('after construct cross to test', '78');
        Observer.Expect('after construct shared vs mid to low', '55');
        Observer.Verify();
    end;
}
