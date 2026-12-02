// Review round 1 of runner PR 9973 (the ClearAll walk, al-runner issue 9512): shapes next to the measured cells of corpus PR
// 1824 that no cell measures. Each changes one fact against a measured cell: the routine that runs ClearAll (Codeunit.Run,
// an interface call, a parameter, a helper chain), the holder of a reached node (a Variant, a List, a Dictionary, an array,
// a plain codeunit, another test codeunit, a Variant of a SingleInstance codeunit), or an unwritten shared tree in an owner
// other than the session. The walk does not serve them: each keeps main's answer. No test asserts a value BC gives: the
// rows only read the state, so the run shows which answer each binary gives.

codeunit 91200 "WR Run Owner"
{
    var
        Sale: Codeunit "WF Sale";

    trigger OnRun()
    begin
        ClearAll();
    end;

    procedure Take(SaleIn: Codeunit "WF Sale")
    begin
        Sale := SaleIn;
    end;

    procedure SaleState(): Text
    begin
        exit(Sale.State());
    end;
}

codeunit 91201 "WR Run TableNo Owner"
{
    TableNo = "WF Rec";

    var
        Sale: Codeunit "WF Sale";

    trigger OnRun()
    begin
        ClearAll();
    end;

    procedure Take(SaleIn: Codeunit "WF Sale")
    begin
        Sale := SaleIn;
    end;

    procedure SaleState(): Text
    begin
        exit(Sale.State());
    end;
}

codeunit 91202 "WR Param Owner"
{
    var
        Sale: Codeunit "WF Sale";

    procedure Take(SaleIn: Codeunit "WF Sale")
    begin
        Sale := SaleIn;
    end;

    procedure ClearGlobalsWith(N: Integer)
    begin
        if N > 0 then
            ClearAll();
    end;

    procedure SaleState(): Text
    begin
        exit(Sale.State());
    end;
}

interface "WR Clearer"
{
    procedure ClearGlobals();
}

codeunit 91203 "WR Iface Owner" implements "WR Clearer"
{
    var
        Sale: Codeunit "WF Sale";

    procedure Take(SaleIn: Codeunit "WF Sale")
    begin
        Sale := SaleIn;
    end;

    procedure ClearGlobals()
    begin
        ClearAll();
    end;

    procedure SaleState(): Text
    begin
        exit(Sale.State());
    end;
}

codeunit 91204 "WR Plain Holder"
{
    var
        V: Codeunit "WF View";

    procedure Take(ViewIn: Codeunit "WF View")
    begin
        V := ViewIn;
    end;

    procedure VState(): Text
    begin
        exit(V.State());
    end;
}

codeunit 91205 "WR Other Test Holder"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        V: Codeunit "WF View";

    procedure Take(ViewIn: Codeunit "WF View")
    begin
        V := ViewIn;
    end;

    procedure VState(): Text
    begin
        exit(V.State());
    end;
}

codeunit 91206 "WR Variant SI"
{
    SingleInstance = true;

    var
        Held: Variant;

    procedure Take(ViewIn: Codeunit "WF View")
    begin
        Held := ViewIn;
    end;

    procedure Drop()
    begin
        Clear(Held);
    end;
}

// The owner and frame rows, over the small tree of ClearSharedCodeunitWalkFacts.al (C12 changes one fact each).
codeunit 91210 "WR Frame Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "WF Sess";
        Sale: Codeunit "WF Sale";
        TestOwner: Codeunit "WF Plain Owner";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetSale(Sale);
    end;

    local procedure ClearViaTestOwner()
    begin
        TestOwner.ClearGlobals();
    end;

    local procedure OuterHelper()
    begin
        InnerHelper();
    end;

    local procedure InnerHelper()
    begin
        ClearAll();
    end;

    [TryFunction]
    local procedure TryClearAll()
    begin
        ClearAll();
    end;

    local procedure Read(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Observe('test sale', Sale.State());
        Observer.Observe('sess view', Sess.ViewState());
        Observer.Observe('sess', Sess.State());
    end;

    // C12_Owner_Plain, the owner's ClearAll in its OnRun started by Codeunit.Run.
    [Test]
    procedure RunOfPlainOwner_ClearAllInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WR Run Owner";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Owner.Take(Sale);
        Owner.Run();
        Observer.Observe('owner sale', Owner.SaleState());
        Read(Observer);
    end;

    // C12_Owner_TableNo, the owner's ClearAll in its OnRun started by Codeunit.Run with a record.
    [Test]
    procedure RunOfTableNoOwner_ClearAllInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WR Run TableNo Owner";
        Rec: Record "WF Rec";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Owner.Take(Sale);
        Owner.Run(Rec);
        Observer.Observe('owner sale', Owner.SaleState());
        Read(Observer);
    end;

    // C12_Owner_Plain, the owner's procedure called through an interface.
    [Test]
    procedure IfaceCalledOwner_ClearGlobals()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WR Iface Owner";
        Clearer: Interface "WR Clearer";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Owner.Take(Sale);
        Clearer := Owner;
        Clearer.ClearGlobals();
        Observer.Observe('owner sale', Owner.SaleState());
        Read(Observer);
    end;

    // C12_Owner_Plain, the owner's procedure takes a by-value Integer parameter.
    [Test]
    procedure OwnerParam_ClearGlobalsWith()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WR Param Owner";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Owner.Take(Sale);
        Owner.ClearGlobalsWith(1);
        Observer.Observe('owner sale', Owner.SaleState());
        Read(Observer);
    end;

    // C12_Owner_Plain, the owner's procedure called by a local procedure of the test codeunit (two frames above the method).
    [Test]
    procedure HelperThenPlainOwner()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Clear(TestOwner);
        TestOwner.Take(Sale);
        ClearViaTestOwner();
        Observer.Observe('owner sale', TestOwner.SaleState());
        Read(Observer);
    end;

    // ClearViaHelper (ClearSharedCodeunitTreeIface.al :368), with one more local procedure between the method and ClearAll.
    [Test]
    procedure TwoHelpers_ClearAll()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        OuterHelper();
        Read(Observer);
    end;

    // ClearViaHelper, the helper a TryFunction whose result is used.
    [Test]
    procedure TryHelper_ClearAll()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        if TryClearAll() then
            Observer.Observe('try', 'ok');
        Read(Observer);
    end;

    // C12_Owner_Plain over a tree nothing wrote since the test's ClearAll reset it (the unwritten tree, Setup :363 of
    // ClearSharedCodeunitTreeIface.al, is measured only for the session's own ClearAll).
    [Test]
    procedure Unwritten_PlainOwner()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WF Plain Owner";
    begin
        Setup();
        ClearAll();
        Owner.Take(Sale);
        Owner.ClearGlobals();
        Observer.Observe('owner sale', Owner.SaleState());
        Read(Observer);
    end;
}

// The holder rows, over the unshared root of ClearSharedCodeunitWalkFactsNested.al (C9 changes the holder of the nested view).
codeunit 91220 "WR Holder Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        A: Codeunit "WF Holder";

    local procedure ClearWithLocal()
    var
        Y: Codeunit "WF View";
    begin
        A.GetV(Y);
        Y.Dirty(3);
        ClearAll();
    end;

    // C9_UnsharedRoot_NestedHeldByLocal, the local in a helper that runs ClearAll.
    [Test]
    procedure C9_HelperLocalHoldsNested()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Clear(A);
        A.DirtyV(5);
        ClearWithLocal();
        Observer.Observe('post root view', A.VState());
    end;

    [Test]
    procedure C9_NestedHeldByVariantLocal()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        V: Variant;
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        V := Y;
        Clear(Y);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        Y := V;
        Observer.Observe('post variant view', Y.State());
    end;

    [Test]
    procedure C9_NestedHeldByListOfIface()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        L: List of [Interface "WF Show"];
        Shown: Interface "WF Show";
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        L.Add(Y);
        Clear(Y);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        Shown := L.Get(1);
        Observer.Observe('post list view', Shown.Show());
    end;

    [Test]
    procedure C9_NestedHeldByDictOfIface()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        D: Dictionary of [Integer, Interface "WF Show"];
        Shown: Interface "WF Show";
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        D.Add(1, Y);
        Clear(Y);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        Shown := D.Get(1);
        Observer.Observe('post dict view', Shown.Show());
    end;

    [Test]
    procedure C9_NestedHeldByOtherTestCodeunitGlobal()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        Other: Codeunit "WR Other Test Holder";
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        Other.Take(Y);
        Clear(Y);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        Observer.Observe('post other view', Other.VState());
    end;

    [Test]
    procedure C9_NestedHeldByPlainHolderGlobal()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        H: Codeunit "WR Plain Holder";
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        H.Take(Y);
        Clear(Y);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        Observer.Observe('post holder view', H.VState());
    end;

    [Test]
    procedure C9_NestedHeldByArrayLocal()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        Arr: array[2] of Codeunit "WF View";
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        Arr[1] := Y;
        Clear(Y);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        Observer.Observe('post array view', Arr[1].State());
    end;

    [Test]
    procedure C9_NestedHeldBySessionVariant()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        VS: Codeunit "WR Variant SI";
    begin
        VS.Drop();
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        VS.Take(Y);
        Clear(Y);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        VS.Drop();
    end;
}

// Round 2: the test-method local the walk names while the session's procedure runs ClearAll (C8_TestLocalHoldsSessionView,
// ClearSharedCodeunitWalkFacts.al :785, a Codeunit local on the session's view, Sess.ClearInside() called by the method),
// with one fact changed each: the local's kind, the owner kind, a helper between the method and the call. Each keeps
// main's answer.
codeunit 91230 "WR Test Local Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "WF Sess";
        Sale: Codeunit "WF Sale";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetSale(Sale);
    end;

    local procedure ClearInsideViaHelper()
    begin
        Sess.ClearInside();
    end;

    // C8, the view held by a Variant local of the method.
    [Test]
    procedure C8_VariantLocalHoldsSessionView()
    var
        Observer: Codeunit "Probe Observer";
        Held: Codeunit "WF View";
        V: Variant;
    begin
        Setup();
        Sess.DirtyView(7);
        Sess.GetView(Held);
        V := Held;
        Clear(Held);
        Sess.ClearInside();
        Held := V;
        Observer.Observe('post held', Held.State());
    end;

    // C8, the view held by an Interface local of the method.
    [Test]
    procedure C8_IfaceLocalHoldsSessionView()
    var
        Observer: Codeunit "Probe Observer";
        Held: Codeunit "WF View";
        Shown: Interface "WF Show";
    begin
        Setup();
        Sess.DirtyView(7);
        Sess.GetView(Held);
        Shown := Held;
        Clear(Held);
        Sess.ClearInside();
        Observer.Observe('post shown', Shown.Show());
    end;

    // C8, the session's ClearInside() called by a local procedure of the test codeunit.
    [Test]
    procedure C8_LocalHoldsSessionView_ViaHelper()
    var
        Observer: Codeunit "Probe Observer";
        Held: Codeunit "WF View";
    begin
        Setup();
        Sess.DirtyView(7);
        Sess.GetView(Held);
        ClearInsideViaHelper();
        Observer.Observe('post held', Held.State());
    end;

    // C12_Owner_Plain, the sale also held by a Codeunit local of the method.
    [Test]
    procedure C12_PlainOwner_TestLocalHoldsSale()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WF Plain Owner";
        Held: Codeunit "WF Sale";
    begin
        Setup();
        Sale.Dirty();
        Held := Sale;
        Clear(Sale);
        Owner.Take(Held);
        Owner.ClearGlobals();
        Observer.Observe('held sale', Held.State());
    end;
}

// Round 2, the two facts the fix of the measured cells adds:
// - The test-method local of C8 is read only when the session's procedure that runs ClearAll has no parameter
//   (ClearInside(), ClearSharedCodeunitWalkFacts.al :797). Here it has one var codeunit parameter, which it could reassign.
// - A reference held by instances that only their own cycle keeps alive is not counted as a holder (the replaced trees of
//   ClearSharedCodeunitSaleTreeIfaceView.al). When such a cycle is the only other holder of a node, nothing outside holds it,
//   so the answer is main's fresh instance, not the walk's reset in place.
codeunit 91207 "WR Observed SI"
{
    SingleInstance = true;

    var
        View: Codeunit "WF View";

    procedure Take(ViewIn: Codeunit "WF View")
    begin
        View := ViewIn;
    end;

    procedure ClearInsideObserved(var Other: Codeunit "WF View")
    begin
        ClearAll();
    end;
}

codeunit 91208 "WR Cycle Node"
{
    var
        Peer: Codeunit "WR Cycle Node";
        View: Codeunit "WF View";

    procedure Hold(ViewIn: Codeunit "WF View")
    begin
        View := ViewIn;
    end;

    procedure Pair(var PeerIn: Codeunit "WR Cycle Node")
    begin
        Peer := PeerIn;
    end;
}

codeunit 91240 "WR Round2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stack: Codeunit "WF Stack";

    local procedure LeaveCycleOn(ViewIn: Codeunit "WF View")
    var
        A: Codeunit "WR Cycle Node";
        B: Codeunit "WR Cycle Node";
    begin
        A.Hold(ViewIn);
        A.Pair(B);
        B.Pair(A);
    end;

    local procedure Build()
    var
        V: Codeunit "WF View";
    begin
        V.Dirty(3);
        Stack.SetView(V);
        LeaveCycleOn(V);
    end;

    // C8, the session's procedure that runs ClearAll has one var codeunit parameter.
    [Test]
    procedure C8_ParamOwner_TestLocalHoldsView()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WR Observed SI";
        Held: Codeunit "WF View";
        Other: Codeunit "WF View";
    begin
        Held.Dirty(7);
        Owner.Take(Held);
        Owner.ClearInsideObserved(Other);
        Observer.Observe('post held', Held.State());
    end;

    // C9_UnsharedRoot_NestedNotHeld (ClearSharedCodeunitWalkFactsNested.al :189), the nested view also held by a cycle of
    // two instances that nothing else holds.
    [Test]
    procedure DeadCycleHoldsNested_UnsharedRoot()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Build();
        ClearAll();
        Observer.Observe('post stack view', Stack.ViewState());
    end;
}
