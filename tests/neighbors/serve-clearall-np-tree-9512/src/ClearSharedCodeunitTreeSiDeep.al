// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); "CSB Rec" (table 83218) of ClearSharedCodeunitSaleTree.al; self-contained objects 83240 to 83265
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9657), observed first, then asserted.
// Facts: ClearAll of a test codeunit global whose store holds itself, with ONE extra fact compared with the Integer-only probe
//   (ClearSharedCodeunitSelfHold*.al): a SingleInstance node sits two levels below the store (store -> Mid -> Node; Mid holds the store
//   back). Three trees, one added fact each: S1 = the SingleInstance node has only an Integer; S2 = it also holds a plain codeunit
//   (Leaf, only it holds it); S3 = it also holds the store back (Back).
//   Every tree has a store that holds itself (Myself) and is held back by every node, and a SingleInstance session codeunit that
//   holds the store ("Sess.Start" runs Clear(Store); Store.Init(Store); the test takes the store with GetStore(var S)).
//   Cells (the same four in each tree): ClearAllAtEnd + NextTestReads (the test ends with ClearAll() on its globals S and Sess; the
//   next test reads), ClearAllSameTest (ClearAll() then read in the same test), SessionClearAll_OverDirtyTree (ClearAll() inside the
//   SingleInstance session codeunit, over a dirty tree, read before it, right after it and from the test). "cross" = a write through
//   the test's variable shows through the session's handle and back.
//   "node write from test" = the test writes the node's Integer through the store (store -> Mid -> Node) and reads it back.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three, in all four cells of S1, S2 and S3:
//   - The store and Mid are reset in place (Integers 0); the SingleInstance node keeps its Integer (3). In S2 the Leaf it holds keeps its
//     Integer (4). In S3 its back link still points at the store: it reads the store's reset value (0), and a write to the store shows
//     through it.
//   - The same after the ClearAll inside the SingleInstance session codeunit (the session's own Integer is reset by it).
//   Test order: NextTestReads reads the tree that the test before it (ClearAllAtEnd) left: ClearAllAtEnd must run
//   first, in declaration order, in the same codeunit run. It cannot be self-contained, because the fact is "the NEXT test reads". The
//   other cells call Setup() themselves and stand alone.
//   Not measured: the kinds, owners and depths listed under "Not measured" in ClearSharedCodeunitSaleTree.al (a runner must refuse those);
//   in this file also every kind this tree does not hold.
// BC versions: 27, 28, 29

codeunit 83241 "CSB S1 Node"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Hook(StoreIn: Codeunit "CSB S1 Store")
    begin
        // no back link in this variant
    end;

    procedure Dirty()
    begin
        N := 3;
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Node[%1]', N));
    end;
}

codeunit 83242 "CSB S1 Mid"
{
    var
        N: Integer;
        Node: Codeunit "CSB S1 Node";
        Back: Codeunit "CSB S1 Store";

    procedure Init(StoreIn: Codeunit "CSB S1 Store")
    begin
        Back := StoreIn;
        Node.Hook(StoreIn);
    end;

    procedure Dirty()
    begin
        N := 2;
        Node.Dirty();
    end;

    procedure NodeN(): Integer
    begin
        exit(Node.GetN());
    end;

    procedure SetNodeN(V: Integer)
    begin
        Node.SetN(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Mid[%1|back %2|%3]', N, Back.GetN(), Node.State()));
    end;
}

codeunit 83243 "CSB S1 Store"
{
    var
        N: Integer;
        Myself: Codeunit "CSB S1 Store";
        Mid: Codeunit "CSB S1 Mid";

    procedure Init(ThisIn: Codeunit "CSB S1 Store")
    begin
        Myself := ThisIn;
        Mid.Init(ThisIn);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure NodeN(): Integer
    begin
        exit(Mid.NodeN());
    end;

    procedure SetNodeN(V: Integer)
    begin
        Mid.SetNodeN(V);
    end;

    procedure Dirty()
    begin
        N := 1;
        Mid.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|%3]', N, Myself.GetN(), Mid.State()));
    end;
}

codeunit 83244 "CSB S1 Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSB S1 Store";
        Count: Integer;

    procedure Construct()
    begin
        ClearAll();
    end;

    // The same as Construct(), reading the tree before ClearAll() and right after it, and writing through the session's own handle.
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

    procedure GetStore(var StoreOut: Codeunit "CSB S1 Store")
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
        exit(StrSubstNo('Sess[%1|%2]', Count, Store.State()));
    end;
}

codeunit 83245 "CSB S1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSB S1 Sess";
        S: Codeunit "CSB S1 Store";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
    end;

    local procedure ReadAll(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        Observer.Observe(Prefix + ' store', S.State());
        Observer.Observe(Prefix + ' sess', Sess.State());
    end;

    // A write through the test's variable shows through the session's handle, and back.
    local procedure Cross(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        S.SetN(77);
        Observer.Observe(Prefix + ' cross to sess', Format(Sess.StoreN()));
        Sess.SetStoreN(78);
        Observer.Observe(Prefix + ' cross to test', Format(S.GetN()));
        S.SetNodeN(55);
        Observer.Observe(Prefix + ' node write from test', Format(S.NodeN()));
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
        Observer.Expect('dirty store', 'Store[1|myself 1|Mid[2|back 1|Node[3]]]');
        Observer.Expect('dirty sess', 'Sess[6|Store[1|myself 1|Mid[2|back 1|Node[3]]]]');
        Observer.Verify();
    end;

    // Depends on the test before it: reads the tree that ClearAllAtEnd left behind. Alone it fails (nothing was set up).
    [Test]
    procedure NextTestReads()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ReadAll(Observer, 'next test');
        Cross(Observer, 'next test');
        Observer.Expect('next test store', 'Store[0|myself 0|Mid[0|back 0|Node[3]]]');
        Observer.Expect('next test sess', 'Sess[6|Store[0|myself 0|Mid[0|back 0|Node[3]]]]');
        Observer.Expect('next test cross to sess', '77');
        Observer.Expect('next test cross to test', '78');
        Observer.Expect('next test node write from test', '55');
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
        Observer.Expect('construct pre store', 'Store[1|myself 1|Mid[2|back 1|Node[3]]]');
        Observer.Expect('construct pre sess', 'Sess[6|Store[1|myself 1|Mid[2|back 1|Node[3]]]]');
        Observer.Expect('construct post store', 'Store[0|myself 0|Mid[0|back 0|Node[3]]]');
        Observer.Expect('construct post sess', 'Sess[0|Store[0|myself 0|Mid[0|back 0|Node[3]]]]');
        Observer.Expect('after construct store', 'Store[0|myself 0|Mid[0|back 0|Node[3]]]');
        Observer.Expect('after construct sess', 'Sess[0|Store[0|myself 0|Mid[0|back 0|Node[3]]]]');
        Observer.Expect('after construct cross to sess', '77');
        Observer.Expect('after construct cross to test', '78');
        Observer.Expect('after construct node write from test', '55');
        Observer.Verify();
    end;

    [Test]
    procedure ClearAllSameTest()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        S.Dirty();
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Cross(Observer, 'after clearall');
        Observer.Expect('after clearall store', 'Store[0|myself 0|Mid[0|back 0|Node[3]]]');
        Observer.Expect('after clearall sess', 'Sess[6|Store[0|myself 0|Mid[0|back 0|Node[3]]]]');
        Observer.Expect('after clearall cross to sess', '77');
        Observer.Expect('after clearall cross to test', '78');
        Observer.Expect('after clearall node write from test', '55');
        Observer.Verify();
    end;
}

codeunit 83250 "CSB S2 Leaf"
{
    var
        N: Integer;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;
}

codeunit 83251 "CSB S2 Node"
{
    SingleInstance = true;

    var
        N: Integer;
        Leaf: Codeunit "CSB S2 Leaf";

    procedure Hook(StoreIn: Codeunit "CSB S2 Store")
    begin
        // no back link in this variant
    end;

    procedure Dirty()
    begin
        N := 3;
        Leaf.SetN(4);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Node[%1|leaf %2]', N, Leaf.GetN()));
    end;
}

codeunit 83252 "CSB S2 Mid"
{
    var
        N: Integer;
        Node: Codeunit "CSB S2 Node";
        Back: Codeunit "CSB S2 Store";

    procedure Init(StoreIn: Codeunit "CSB S2 Store")
    begin
        Back := StoreIn;
        Node.Hook(StoreIn);
    end;

    procedure Dirty()
    begin
        N := 2;
        Node.Dirty();
    end;

    procedure NodeN(): Integer
    begin
        exit(Node.GetN());
    end;

    procedure SetNodeN(V: Integer)
    begin
        Node.SetN(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Mid[%1|back %2|%3]', N, Back.GetN(), Node.State()));
    end;
}

codeunit 83253 "CSB S2 Store"
{
    var
        N: Integer;
        Myself: Codeunit "CSB S2 Store";
        Mid: Codeunit "CSB S2 Mid";

    procedure Init(ThisIn: Codeunit "CSB S2 Store")
    begin
        Myself := ThisIn;
        Mid.Init(ThisIn);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure NodeN(): Integer
    begin
        exit(Mid.NodeN());
    end;

    procedure SetNodeN(V: Integer)
    begin
        Mid.SetNodeN(V);
    end;

    procedure Dirty()
    begin
        N := 1;
        Mid.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|%3]', N, Myself.GetN(), Mid.State()));
    end;
}

codeunit 83254 "CSB S2 Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSB S2 Store";
        Count: Integer;

    procedure Construct()
    begin
        ClearAll();
    end;

    // The same as Construct(), reading the tree before ClearAll() and right after it, and writing through the session's own handle.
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

    procedure GetStore(var StoreOut: Codeunit "CSB S2 Store")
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
        exit(StrSubstNo('Sess[%1|%2]', Count, Store.State()));
    end;
}

codeunit 83255 "CSB S2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSB S2 Sess";
        S: Codeunit "CSB S2 Store";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
    end;

    local procedure ReadAll(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        Observer.Observe(Prefix + ' store', S.State());
        Observer.Observe(Prefix + ' sess', Sess.State());
    end;

    // A write through the test's variable shows through the session's handle, and back.
    local procedure Cross(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        S.SetN(77);
        Observer.Observe(Prefix + ' cross to sess', Format(Sess.StoreN()));
        Sess.SetStoreN(78);
        Observer.Observe(Prefix + ' cross to test', Format(S.GetN()));
        S.SetNodeN(55);
        Observer.Observe(Prefix + ' node write from test', Format(S.NodeN()));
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
        Observer.Expect('dirty store', 'Store[1|myself 1|Mid[2|back 1|Node[3|leaf 4]]]');
        Observer.Expect('dirty sess', 'Sess[6|Store[1|myself 1|Mid[2|back 1|Node[3|leaf 4]]]]');
        Observer.Verify();
    end;

    // Depends on the test before it: reads the tree that ClearAllAtEnd left behind. Alone it fails (nothing was set up).
    [Test]
    procedure NextTestReads()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ReadAll(Observer, 'next test');
        Cross(Observer, 'next test');
        Observer.Expect('next test store', 'Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]');
        Observer.Expect('next test sess', 'Sess[6|Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]]');
        Observer.Expect('next test cross to sess', '77');
        Observer.Expect('next test cross to test', '78');
        Observer.Expect('next test node write from test', '55');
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
        Observer.Expect('construct pre store', 'Store[1|myself 1|Mid[2|back 1|Node[3|leaf 4]]]');
        Observer.Expect('construct pre sess', 'Sess[6|Store[1|myself 1|Mid[2|back 1|Node[3|leaf 4]]]]');
        Observer.Expect('construct post store', 'Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]');
        Observer.Expect('construct post sess', 'Sess[0|Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]]');
        Observer.Expect('after construct store', 'Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]');
        Observer.Expect('after construct sess', 'Sess[0|Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]]');
        Observer.Expect('after construct cross to sess', '77');
        Observer.Expect('after construct cross to test', '78');
        Observer.Expect('after construct node write from test', '55');
        Observer.Verify();
    end;

    [Test]
    procedure ClearAllSameTest()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        S.Dirty();
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Cross(Observer, 'after clearall');
        Observer.Expect('after clearall store', 'Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]');
        Observer.Expect('after clearall sess', 'Sess[6|Store[0|myself 0|Mid[0|back 0|Node[3|leaf 4]]]]');
        Observer.Expect('after clearall cross to sess', '77');
        Observer.Expect('after clearall cross to test', '78');
        Observer.Expect('after clearall node write from test', '55');
        Observer.Verify();
    end;
}

codeunit 83261 "CSB S3 Node"
{
    SingleInstance = true;

    var
        N: Integer;
        Back: Codeunit "CSB S3 Store";

    procedure Hook(StoreIn: Codeunit "CSB S3 Store")
    begin
        Back := StoreIn;
    end;

    procedure Dirty()
    begin
        N := 3;
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Node[%1|back %2]', N, Back.GetN()));
    end;
}

codeunit 83262 "CSB S3 Mid"
{
    var
        N: Integer;
        Node: Codeunit "CSB S3 Node";
        Back: Codeunit "CSB S3 Store";

    procedure Init(StoreIn: Codeunit "CSB S3 Store")
    begin
        Back := StoreIn;
        Node.Hook(StoreIn);
    end;

    procedure Dirty()
    begin
        N := 2;
        Node.Dirty();
    end;

    procedure NodeN(): Integer
    begin
        exit(Node.GetN());
    end;

    procedure SetNodeN(V: Integer)
    begin
        Node.SetN(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Mid[%1|back %2|%3]', N, Back.GetN(), Node.State()));
    end;
}

codeunit 83263 "CSB S3 Store"
{
    var
        N: Integer;
        Myself: Codeunit "CSB S3 Store";
        Mid: Codeunit "CSB S3 Mid";

    procedure Init(ThisIn: Codeunit "CSB S3 Store")
    begin
        Myself := ThisIn;
        Mid.Init(ThisIn);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure NodeN(): Integer
    begin
        exit(Mid.NodeN());
    end;

    procedure SetNodeN(V: Integer)
    begin
        Mid.SetNodeN(V);
    end;

    procedure Dirty()
    begin
        N := 1;
        Mid.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|%3]', N, Myself.GetN(), Mid.State()));
    end;
}

codeunit 83264 "CSB S3 Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSB S3 Store";
        Count: Integer;

    procedure Construct()
    begin
        ClearAll();
    end;

    // The same as Construct(), reading the tree before ClearAll() and right after it, and writing through the session's own handle.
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

    procedure GetStore(var StoreOut: Codeunit "CSB S3 Store")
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
        exit(StrSubstNo('Sess[%1|%2]', Count, Store.State()));
    end;
}

codeunit 83265 "CSB S3 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSB S3 Sess";
        S: Codeunit "CSB S3 Store";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
    end;

    local procedure ReadAll(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        Observer.Observe(Prefix + ' store', S.State());
        Observer.Observe(Prefix + ' sess', Sess.State());
    end;

    // A write through the test's variable shows through the session's handle, and back.
    local procedure Cross(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        S.SetN(77);
        Observer.Observe(Prefix + ' cross to sess', Format(Sess.StoreN()));
        Sess.SetStoreN(78);
        Observer.Observe(Prefix + ' cross to test', Format(S.GetN()));
        S.SetNodeN(55);
        Observer.Observe(Prefix + ' node write from test', Format(S.NodeN()));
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
        Observer.Expect('dirty store', 'Store[1|myself 1|Mid[2|back 1|Node[3|back 1]]]');
        Observer.Expect('dirty sess', 'Sess[6|Store[1|myself 1|Mid[2|back 1|Node[3|back 1]]]]');
        Observer.Verify();
    end;

    // Depends on the test before it: reads the tree that ClearAllAtEnd left behind. Alone it fails (nothing was set up).
    [Test]
    procedure NextTestReads()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ReadAll(Observer, 'next test');
        Cross(Observer, 'next test');
        Observer.Expect('next test store', 'Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]');
        Observer.Expect('next test sess', 'Sess[6|Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]]');
        Observer.Expect('next test cross to sess', '77');
        Observer.Expect('next test cross to test', '78');
        Observer.Expect('next test node write from test', '55');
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
        Observer.Expect('construct pre store', 'Store[1|myself 1|Mid[2|back 1|Node[3|back 1]]]');
        Observer.Expect('construct pre sess', 'Sess[6|Store[1|myself 1|Mid[2|back 1|Node[3|back 1]]]]');
        Observer.Expect('construct post store', 'Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]');
        Observer.Expect('construct post sess', 'Sess[0|Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]]');
        Observer.Expect('after construct store', 'Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]');
        Observer.Expect('after construct sess', 'Sess[0|Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]]');
        Observer.Expect('after construct cross to sess', '77');
        Observer.Expect('after construct cross to test', '78');
        Observer.Expect('after construct node write from test', '55');
        Observer.Verify();
    end;

    [Test]
    procedure ClearAllSameTest()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        S.Dirty();
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Cross(Observer, 'after clearall');
        Observer.Expect('after clearall store', 'Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]');
        Observer.Expect('after clearall sess', 'Sess[6|Store[0|myself 0|Mid[0|back 0|Node[3|back 0]]]]');
        Observer.Expect('after clearall cross to sess', '77');
        Observer.Expect('after clearall cross to test', '78');
        Observer.Expect('after clearall node write from test', '55');
        Observer.Verify();
    end;
}

