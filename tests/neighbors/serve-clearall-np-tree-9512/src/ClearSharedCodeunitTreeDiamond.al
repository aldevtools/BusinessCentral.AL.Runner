// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); "CSB Rec" (table 83218) of ClearSharedCodeunitSaleTree.al; self-contained objects 83230 to 83235
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9657), observed first, then asserted.
// Facts: ClearAll of a test codeunit global whose store holds itself, with ONE extra fact compared with the Integer-only probe
//   (ClearSharedCodeunitSelfHold*.al): one instance is held by several nodes (a diamond). The store holds SideA and SideB (two
//   different codeunits) and its own Shared; both sides hold the SAME Shared instance and the store back. Integers only.
//   Every tree has a store that holds itself (Myself) and is held back by every node, and a SingleInstance session codeunit that
//   holds the store ("Sess.Start" runs Clear(Store); Store.Init(Store); the test takes the store with GetStore(var S)).
//   Cells (the same four in each tree): ClearAllAtEnd + NextTestReads (the test ends with ClearAll() on its globals S and Sess; the
//   next test reads), ClearAllSameTest (ClearAll() then read in the same test), SessionClearAll_OverDirtyTree (ClearAll() inside the
//   SingleInstance session codeunit, over a dirty tree, read before it, right after it and from the test). "cross" = a write through
//   the test's variable shows through the session's handle and back.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three, in all four cells:
//   - Store, SideA, SideB and the Shared instance are all reset in place (Integers 0).
//   - Shared is still one instance after the ClearAll: a write through SideA shows when read through SideB and through the store's own
//     Shared. The same after the ClearAll inside the session.
//   Test order: NextTestReads reads the tree that the test before it (ClearAllAtEnd) left: ClearAllAtEnd must run
//   first, in declaration order, in the same codeunit run. It cannot be self-contained, because the fact is "the NEXT test reads". The
//   other cells call Setup() themselves and stand alone.
//   Not measured: the kinds, owners and depths listed under "Not measured" in ClearSharedCodeunitSaleTree.al (a runner must refuse those);
//   in this file also every kind this tree does not hold.
// BC versions: 27, 28, 29

codeunit 83230 "CSB D Shared"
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

codeunit 83231 "CSB D SideA"
{
    var
        N: Integer;
        Shared: Codeunit "CSB D Shared";
        Back: Codeunit "CSB D Store";

    procedure Init(StoreIn: Codeunit "CSB D Store"; SharedIn: Codeunit "CSB D Shared")
    begin
        Back := StoreIn;
        Shared := SharedIn;
    end;

    procedure Dirty()
    begin
        N := 2;
        Shared.SetN(5);
    end;

    procedure SharedN(): Integer
    begin
        exit(Shared.GetN());
    end;

    procedure SetShared(V: Integer)
    begin
        Shared.SetN(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('SideA[%1|shared %2|back %3]', N, Shared.GetN(), Back.GetN()));
    end;
}

codeunit 83232 "CSB D SideB"
{
    var
        N: Integer;
        Shared: Codeunit "CSB D Shared";
        Back: Codeunit "CSB D Store";

    procedure Init(StoreIn: Codeunit "CSB D Store"; SharedIn: Codeunit "CSB D Shared")
    begin
        Back := StoreIn;
        Shared := SharedIn;
    end;

    procedure Dirty()
    begin
        N := 3;
        Shared.SetN(6);
    end;

    procedure SharedN(): Integer
    begin
        exit(Shared.GetN());
    end;

    procedure SetShared(V: Integer)
    begin
        Shared.SetN(V);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('SideB[%1|shared %2|back %3]', N, Shared.GetN(), Back.GetN()));
    end;
}

codeunit 83233 "CSB D Store"
{
    var
        N: Integer;
        Myself: Codeunit "CSB D Store";
        A: Codeunit "CSB D SideA";
        B: Codeunit "CSB D SideB";
        Shared: Codeunit "CSB D Shared";

    procedure Init(ThisIn: Codeunit "CSB D Store")
    begin
        Myself := ThisIn;
        A.Init(ThisIn, Shared);
        B.Init(ThisIn, Shared);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetSharedViaA(V: Integer)
    begin
        A.SetShared(V);
    end;

    procedure SharedViaB(): Integer
    begin
        exit(B.SharedN());
    end;

    procedure SharedOwn(): Integer
    begin
        exit(Shared.GetN());
    end;

    procedure Dirty()
    begin
        N := 1;
        A.Dirty();
        B.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|%3|%4|own %5]', N, Myself.GetN(), A.State(), B.State(), Shared.GetN()));
    end;
}

codeunit 83234 "CSB D Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSB D Store";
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

    procedure GetStore(var StoreOut: Codeunit "CSB D Store")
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

codeunit 83235 "CSB D Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSB D Sess";
        S: Codeunit "CSB D Store";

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
        S.SetSharedViaA(55);
        Observer.Observe(Prefix + ' diamond A to B', Format(S.SharedViaB()));
        Observer.Observe(Prefix + ' diamond A to store own', Format(S.SharedOwn()));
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
        Observer.Expect('dirty store', 'Store[1|myself 1|SideA[2|shared 6|back 1]|SideB[3|shared 6|back 1]|own 6]');
        Observer.Expect('dirty sess', 'Sess[6|Store[1|myself 1|SideA[2|shared 6|back 1]|SideB[3|shared 6|back 1]|own 6]]');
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
        Observer.Expect('next test store', 'Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]');
        Observer.Expect('next test sess', 'Sess[6|Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]]');
        Observer.Expect('next test cross to sess', '77');
        Observer.Expect('next test cross to test', '78');
        Observer.Expect('next test diamond A to B', '55');
        Observer.Expect('next test diamond A to store own', '55');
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
        Observer.Expect('construct pre store', 'Store[1|myself 1|SideA[2|shared 6|back 1]|SideB[3|shared 6|back 1]|own 6]');
        Observer.Expect('construct pre sess', 'Sess[6|Store[1|myself 1|SideA[2|shared 6|back 1]|SideB[3|shared 6|back 1]|own 6]]');
        Observer.Expect('construct post store', 'Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]');
        Observer.Expect('construct post sess', 'Sess[0|Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]]');
        Observer.Expect('after construct store', 'Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]');
        Observer.Expect('after construct sess', 'Sess[0|Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]]');
        Observer.Expect('after construct cross to sess', '77');
        Observer.Expect('after construct cross to test', '78');
        Observer.Expect('after construct diamond A to B', '55');
        Observer.Expect('after construct diamond A to store own', '55');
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
        Observer.Expect('after clearall store', 'Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]');
        Observer.Expect('after clearall sess', 'Sess[6|Store[0|myself 0|SideA[0|shared 0|back 0]|SideB[0|shared 0|back 0]|own 0]]');
        Observer.Expect('after clearall cross to sess', '77');
        Observer.Expect('after clearall cross to test', '78');
        Observer.Expect('after clearall diamond A to B', '55');
        Observer.Expect('after clearall diamond A to store own', '55');
        Observer.Verify();
    end;
}

