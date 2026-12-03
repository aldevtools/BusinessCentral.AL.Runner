// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); self-contained objects 54900 to 54919 ("WF" objects)
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9512), observed first, then asserted.
// Facts: composition cells for ClearAll() over a codeunit tree that a SingleInstance session shares. The tree is a small copy of the sale
//   tree of ClearSharedCodeunitSaleTreeIfaceView.al: the test codeunit holds Sale (plain), Sale holds Front (plain), Front holds two
//   Stacks (plain) and the session "WF Sess" (SingleInstance); the session holds Sale, Front and a view ("WF View", it implements the
//   interface "WF Show"). The test's Sale handle and the handles the test takes from the session are the session's own instances. Every cell changes ONE fact against
//   the measured files: where the view is held. State texts: View[<Integer>|<Text>] (empty text and 0 after a reset), Sale[...]. Each
//   test starts with Sess.Construct(), which runs ClearAll() inside the session and then makes Front, the view and the interface variable
//   fresh: ClearAll() keeps the codeunit links of an instance it resets (a handle still points at the same instance), so a link left by
//   one test would reach the next one. ClearAll() runs in the test as a statement, then the cell reads in the same test.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - Bridge cells (the small tree gives what the measured files give): a view held only by the session keeps its state on the test's
//     ClearAll() and is reset by the session's own ClearAll(); a view the session also hands to Front is reset by the test's ClearAll()
//     and stays one instance in both holders (a write through either side shows through the other); a view in each of the two Stacks
//     (the session holds none) is reset in both; a view the session holds only through an Interface variable keeps its state on the
//     test's ClearAll(), and the session's ClearAll() resets it in place with the Interface variable still bound ("is" Yes).
//   - C1 (the view is held by Front only) and C2 (held by Sale only): the view is reset in place, a later write through the holder
//     starts from 0.
//   - C3 (Sale, Front and the session each hold their own view): Sale's and Front's views are reset, the session's keeps its state; the
//     three are three instances (a write through Sale's view does not show in Front's).
//   - C4 (the view is a test codeunit global, the session holds it too): reset in place, both read 0, a write through the session shows
//     in the test's handle.
//   - C5 (Front and the session both declare a view, SetView is never called): two instances; Front's is reset, the session's keeps
//     its state.
//   - C6 (one view instance in both Stacks): reset once, one instance (a write through Stack A reads 1 in both).
//   - C7 (Front's StackB := StackA): the one Stack and its view are reset; a write through StackA shows in StackB.
//   - C8 (a test local holds the session's view): the view keeps its state on the test's ClearAll() (local and session read the old
//     value); the session's own ClearAll() resets it, the local reads 0.
//   - C12 (the base tree, the view only in the session, ClearAll() run by an owner other than the test): a codeunit without Subtype, a
//     codeunit with Subtype = Normal, a codeunit with TableNo, a report used as a variable and a SingleInstance codeunit other than
//     the session all read as the test does: Sale (through the owner's handle and the test's) is reset, the session's view and the session
//     keep their state. The owner took Sale by a codeunit assignment.
//   Not measured (a runner must refuse these): the other kinds of global in a nested node (Record, List, Dictionary, JsonObject, handles),
//   an Interface global on a SingleInstance implementing codeunit, a TableNo codeunit reached inside the tree, a routine of a reset node
//   that runs while the owner's ClearAll() resets it, ClearAll() in a codeunit started by Codeunit.Run, a BindSubscription-bound
//   instance, a temporary record shared by Copy(x, true).
// BC versions: 27, 28, 29

interface "WF Show"
{
    procedure Show(): Text;
}

codeunit 54900 "WF View" implements "WF Show"
{
    var
        N: Integer;
        Tag: Text;

    procedure Dirty(NewN: Integer)
    begin
        N := NewN;
        Tag := 't';
    end;

    procedure Bump()
    begin
        N += 1;
    end;

    procedure Show(): Text
    begin
        exit(State());
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('View[%1|%2]', N, Tag));
    end;
}

codeunit 54901 "WF Stack"
{
    var
        V: Codeunit "WF View";
        N: Integer;

    procedure Dirty()
    begin
        N := 3;
    end;

    procedure Bump()
    begin
        N += 1;
    end;

    procedure DirtyView(NewN: Integer)
    begin
        V.Dirty(NewN);
    end;

    procedure SetView(ViewIn: Codeunit "WF View")
    begin
        V := ViewIn;
    end;

    procedure GetView(var ViewOut: Codeunit "WF View")
    begin
        ViewOut := V;
    end;

    procedure BumpView()
    begin
        V.Bump();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Stack[%1]', N));
    end;

    procedure ViewState(): Text
    begin
        exit(V.State());
    end;
}

codeunit 54902 "WF Front"
{
    var
        Sess: Codeunit "WF Sess";
        StackA: Codeunit "WF Stack";
        StackB: Codeunit "WF Stack";
        V: Codeunit "WF View";
        N: Integer;
        Ready: Boolean;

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
        N := 9;
        StackA.Dirty();
        StackB.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Front[%1|%2|%3|%4|%5]', N, Ready, StackA.State(), StackB.State(), Sess.Touched()));
    end;

    procedure SetView(ViewIn: Codeunit "WF View")
    begin
        V := ViewIn;
    end;

    procedure DirtyView(NewN: Integer)
    begin
        V.Dirty(NewN);
    end;

    procedure BumpView()
    begin
        V.Bump();
    end;

    procedure ViewState(): Text
    begin
        exit(V.State());
    end;

    procedure DirtyStackViews(NewA: Integer; NewB: Integer)
    begin
        StackA.DirtyView(NewA);
        StackB.DirtyView(NewB);
    end;

    procedure StackViewStates(): Text
    begin
        exit(StrSubstNo('%1 %2', StackA.ViewState(), StackB.ViewState()));
    end;

    procedure ShareStackView()
    var
        Shared: Codeunit "WF View";
    begin
        StackA.GetView(Shared);
        StackB.SetView(Shared);
    end;

    procedure BumpStackAView()
    begin
        StackA.BumpView();
    end;

    procedure AliasStacks()
    begin
        StackB := StackA;
    end;

    procedure BumpStackA()
    begin
        StackA.Bump();
    end;

    procedure StackStates(): Text
    begin
        exit(StrSubstNo('%1 %2 %3 %4', StackA.State(), StackB.State(), StackA.ViewState(), StackB.ViewState()));
    end;
}

codeunit 54903 "WF Sale"
{
    var
        Front: Codeunit "WF Front";
        V: Codeunit "WF View";
        N: Integer;
        Ready: Boolean;

    procedure InitNew(FrontIn: Codeunit "WF Front")
    begin
        Ready := true;
        Front := FrontIn;
    end;

    procedure Dirty()
    begin
        N := 1;
        Front.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Sale[%1|%2|%3]', N, Ready, Front.State()));
    end;

    procedure DirtyView(NewN: Integer)
    begin
        V.Dirty(NewN);
    end;

    procedure BumpView()
    begin
        V.Bump();
    end;

    procedure ViewState(): Text
    begin
        exit(V.State());
    end;
}

codeunit 54904 "WF Sess"
{
    SingleInstance = true;

    var
        Sale: Codeunit "WF Sale";
        Front: Codeunit "WF Front";
        View: Codeunit "WF View";
        Shown: Interface "WF Show";
        N: Integer;
        Started: Boolean;
        Touches: Integer;

    // ClearAll() keeps the codeunit links of a reset instance (a handle still points at the same instance), so the nodes the cells
    // change are made fresh here: every test starts from a tree with no link left over from the test before it.
    procedure Construct()
    begin
        ClearAll();
        Clear(Front);
        Clear(View);
        Clear(Shown);
        Front.Init();
        Front.Hook();
        Started := true;
    end;

    procedure ClearInside()
    begin
        ClearAll();
    end;

    procedure Start()
    begin
        Clear(Sale);
        Sale.InitNew(Front);
    end;

    procedure GetSale(var SaleOut: Codeunit "WF Sale")
    begin
        SaleOut := Sale;
    end;

    procedure GetFront(var FrontOut: Codeunit "WF Front")
    begin
        FrontOut := Front;
    end;

    procedure GetView(var ViewOut: Codeunit "WF View")
    begin
        ViewOut := View;
    end;

    procedure TakeView(ViewIn: Codeunit "WF View")
    begin
        View := ViewIn;
    end;

    procedure GiveViewToFront()
    begin
        Front.SetView(View);
    end;

    procedure Touch()
    begin
        Touches += 1;
    end;

    procedure Touched(): Integer
    begin
        exit(Touches);
    end;

    procedure Dirty()
    begin
        N := 4;
    end;

    procedure DirtyView(NewN: Integer)
    begin
        View.Dirty(NewN);
    end;

    procedure BumpView()
    begin
        View.Bump();
    end;

    procedure ViewState(): Text
    begin
        exit(View.State());
    end;

    procedure BindShown(NewN: Integer)
    var
        Fresh: Codeunit "WF View";
    begin
        Fresh.Dirty(NewN);
        Shown := Fresh;
    end;

    procedure ShownText(): Text
    begin
        exit(StrSubstNo('%1 is %2', Shown.Show(), Shown is "WF Show"));
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Sess[%1|%2|%3]', N, Started, Touches));
    end;
}

table 54910 "WF Rec"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

// Owners other than the test codeunit: each takes the sale (a codeunit assignment) and runs ClearAll() in itself.
codeunit 54906 "WF Plain Owner"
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

codeunit 54907 "WF Normal Owner"
{
    Subtype = Normal;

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

codeunit 54908 "WF TableNo Owner"
{
    TableNo = "WF Rec";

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

report 54909 "WF Report Owner"
{
    ProcessingOnly = true;
    UseRequestPage = false;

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

codeunit 54911 "WF SI Owner"
{
    SingleInstance = true;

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

codeunit 54905 "WF Walk Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "WF Sess";
        Sale: Codeunit "WF Sale";
        TestView: Codeunit "WF View";

    local procedure Setup()
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetSale(Sale);
    end;

    // The session's view is reached only through the session: bridge to the base cells of ClearSharedCodeunitSaleTreeIfaceView.al.
    [Test]
    procedure Bridge_Base_ViewOnlyInSession()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Observer.Observe('pre sale', Sale.State());
        Observer.Observe('pre view', Sess.ViewState());
        ClearAll();
        Observer.Observe('post sale', Sale.State());
        Observer.Observe('post view', Sess.ViewState());
        Observer.Observe('post sess', Sess.State());
        Sess.ClearInside();
        Observer.Observe('after session clearall view', Sess.ViewState());
        Observer.Observe('after session clearall sess', Sess.State());
        Observer.Expect('pre sale', 'Sale[1|Yes|Front[9|Yes|Stack[3]|Stack[3]|1]]');
        Observer.Expect('pre view', 'View[7|t]');
        Observer.Expect('post sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('post view', 'View[7|t]');
        Observer.Expect('post sess', 'Sess[4|Yes|1]');
        Observer.Expect('after session clearall view', 'View[0|]');
        Observer.Expect('after session clearall sess', 'Sess[0|No|0]');
        Observer.Verify();
    end;

    // Bridge to ...IfaceViewShared.al: the session hands its view to Front.
    [Test]
    procedure Bridge_Shared_ViewAlsoInFront()
    var
        Observer: Codeunit "Probe Observer";
        Fr: Codeunit "WF Front";
    begin
        Setup();
        Sess.GetFront(Fr);
        Sess.GiveViewToFront();
        Sale.Dirty();
        Sess.DirtyView(7);
        Observer.Observe('pre sess view', Sess.ViewState());
        Observer.Observe('pre front view', Fr.ViewState());
        ClearAll();
        Observer.Observe('post sess view', Sess.ViewState());
        Observer.Observe('post front view', Fr.ViewState());
        Sess.BumpView();
        Observer.Observe('bump via sess, front view', Fr.ViewState());
        Fr.BumpView();
        Observer.Observe('bump via front, sess view', Sess.ViewState());
        Observer.Expect('pre sess view', 'View[7|t]');
        Observer.Expect('pre front view', 'View[7|t]');
        Observer.Expect('post sess view', 'View[0|]');
        Observer.Expect('post front view', 'View[0|]');
        Observer.Expect('bump via sess, front view', 'View[1|]');
        Observer.Expect('bump via front, sess view', 'View[2|]');
        Observer.Verify();
    end;

    // Bridge to ...IfaceViewDeep.al: each Stack reaches its own view, the session has none in use.
    [Test]
    procedure Bridge_Deep_ViewInEachStack()
    var
        Observer: Codeunit "Probe Observer";
        Fr: Codeunit "WF Front";
    begin
        Setup();
        Sess.GetFront(Fr);
        Sale.Dirty();
        Fr.DirtyStackViews(5, 6);
        Observer.Observe('pre stack views', Fr.StackViewStates());
        ClearAll();
        Observer.Observe('post stack views', Fr.StackViewStates());
        Observer.Observe('post sale', Sale.State());
        Observer.Expect('pre stack views', 'View[5|t] View[6|t]');
        Observer.Expect('post stack views', 'View[0|] View[0|]');
        Observer.Expect('post sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Verify();
    end;

    // Bridge to ...IfaceViewIfaceVar.al: the session holds the view through an Interface variable only.
    [Test]
    procedure Bridge_IfaceVar_ViewInSessionInterface()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Sess.BindShown(7);
        Sale.Dirty();
        Observer.Observe('pre shown', Sess.ShownText());
        ClearAll();
        Observer.Observe('post shown', Sess.ShownText());
        Observer.Observe('post sale', Sale.State());
        Sess.ClearInside();
        Observer.Observe('after session clearall shown', Sess.ShownText());
        Observer.Expect('pre shown', 'View[7|t] is Yes');
        Observer.Expect('post shown', 'View[7|t] is Yes');
        Observer.Expect('post sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('after session clearall shown', 'View[0|] is Yes');
        Observer.Verify();
    end;

    // C1: the view is held by Front only (the session does not hold one).
    [Test]
    procedure C1_ViewHeldByFrontOnly()
    var
        Observer: Codeunit "Probe Observer";
        Fr: Codeunit "WF Front";
    begin
        Setup();
        Sess.GetFront(Fr);
        Sale.Dirty();
        Fr.DirtyView(7);
        Observer.Observe('pre front view', Fr.ViewState());
        ClearAll();
        Observer.Observe('post front view', Fr.ViewState());
        Observer.Observe('post sale', Sale.State());
        Fr.BumpView();
        Observer.Observe('bump after clearall', Fr.ViewState());
        Observer.Expect('pre front view', 'View[7|t]');
        Observer.Expect('post front view', 'View[0|]');
        Observer.Expect('post sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('bump after clearall', 'View[1|]');
        Observer.Verify();
    end;

    // C2: the view is held by the Sale root only.
    [Test]
    procedure C2_ViewHeldBySaleOnly()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Sale.Dirty();
        Sale.DirtyView(7);
        Observer.Observe('pre sale view', Sale.ViewState());
        ClearAll();
        Observer.Observe('post sale view', Sale.ViewState());
        Observer.Observe('post sale', Sale.State());
        Sale.BumpView();
        Observer.Observe('bump after clearall', Sale.ViewState());
        Observer.Expect('pre sale view', 'View[7|t]');
        Observer.Expect('post sale view', 'View[0|]');
        Observer.Expect('post sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('bump after clearall', 'View[1|]');
        Observer.Verify();
    end;

    // C3: two views in one tree: Sale holds one, Front holds another, the session holds a third.
    [Test]
    procedure C3_TwoViewsInOneTree()
    var
        Observer: Codeunit "Probe Observer";
        Fr: Codeunit "WF Front";
    begin
        Setup();
        Sess.GetFront(Fr);
        Sale.Dirty();
        Sale.DirtyView(7);
        Fr.DirtyView(8);
        Sess.DirtyView(9);
        Observer.Observe('pre sale view', Sale.ViewState());
        Observer.Observe('pre front view', Fr.ViewState());
        Observer.Observe('pre sess view', Sess.ViewState());
        ClearAll();
        Observer.Observe('post sale view', Sale.ViewState());
        Observer.Observe('post front view', Fr.ViewState());
        Observer.Observe('post sess view', Sess.ViewState());
        Sale.BumpView();
        Observer.Observe('bump sale view, front view', Fr.ViewState());
        Observer.Expect('pre sale view', 'View[7|t]');
        Observer.Expect('pre front view', 'View[8|t]');
        Observer.Expect('pre sess view', 'View[9|t]');
        Observer.Expect('post sale view', 'View[0|]');
        Observer.Expect('post front view', 'View[0|]');
        Observer.Expect('post sess view', 'View[9|t]');
        Observer.Expect('bump sale view, front view', 'View[0|]');
        Observer.Verify();
    end;

    // C4: the view is the root: a test codeunit global, also held by the SingleInstance session.
    [Test]
    procedure C4_ViewIsRoot_SessionHoldsIt()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Clear(TestView);
        TestView.Dirty(7);
        Sess.TakeView(TestView);
        Observer.Observe('pre test view', TestView.State());
        Observer.Observe('pre sess view', Sess.ViewState());
        ClearAll();
        Observer.Observe('post test view', TestView.State());
        Observer.Observe('post sess view', Sess.ViewState());
        Sess.BumpView();
        Observer.Observe('bump via sess, test view', TestView.State());
        Observer.Expect('pre test view', 'View[7|t]');
        Observer.Expect('pre sess view', 'View[7|t]');
        Observer.Expect('post test view', 'View[0|]');
        Observer.Expect('post sess view', 'View[0|]');
        Observer.Expect('bump via sess, test view', 'View[1|]');
        Observer.Verify();
    end;

    // C5: both Front and the session declare a view, SetView is never called: two instances.
    [Test]
    procedure C5_FrontAndSessionViews_NeverShared()
    var
        Observer: Codeunit "Probe Observer";
        Fr: Codeunit "WF Front";
    begin
        Setup();
        Sess.GetFront(Fr);
        Sale.Dirty();
        Sess.DirtyView(7);
        Fr.DirtyView(8);
        Observer.Observe('pre sess view', Sess.ViewState());
        Observer.Observe('pre front view', Fr.ViewState());
        ClearAll();
        Observer.Observe('post sess view', Sess.ViewState());
        Observer.Observe('post front view', Fr.ViewState());
        Observer.Expect('pre sess view', 'View[7|t]');
        Observer.Expect('pre front view', 'View[8|t]');
        Observer.Expect('post sess view', 'View[7|t]');
        Observer.Expect('post front view', 'View[0|]');
        Observer.Verify();
    end;

    // C6: two Stacks, one view instance in both.
    [Test]
    procedure C6_OneViewInBothStacks()
    var
        Observer: Codeunit "Probe Observer";
        Fr: Codeunit "WF Front";
    begin
        Setup();
        Sess.GetFront(Fr);
        Sale.Dirty();
        Fr.DirtyStackViews(5, 6);
        Fr.ShareStackView();
        Observer.Observe('pre stack views', Fr.StackViewStates());
        ClearAll();
        Observer.Observe('post stack views', Fr.StackViewStates());
        Fr.BumpStackAView();
        Observer.Observe('bump via stack A', Fr.StackViewStates());
        Observer.Expect('pre stack views', 'View[5|t] View[5|t]');
        Observer.Expect('post stack views', 'View[0|] View[0|]');
        Observer.Expect('bump via stack A', 'View[1|] View[1|]');
        Observer.Verify();
    end;

    // C7: StackB := StackA, so Front holds one Stack twice.
    [Test]
    procedure C7_StackAliasedInFront()
    var
        Observer: Codeunit "Probe Observer";
        Fr: Codeunit "WF Front";
    begin
        Setup();
        Sess.GetFront(Fr);
        Sale.Dirty();
        Fr.DirtyStackViews(5, 6);
        Fr.AliasStacks();
        Observer.Observe('pre stacks', Fr.StackStates());
        ClearAll();
        Observer.Observe('post stacks', Fr.StackStates());
        Fr.BumpStackA();
        Observer.Observe('bump via stack A', Fr.StackStates());
        Observer.Expect('pre stacks', 'Stack[3] Stack[3] View[5|t] View[5|t]');
        Observer.Expect('post stacks', 'Stack[0] Stack[0] View[0|] View[0|]');
        Observer.Expect('bump via stack A', 'Stack[1] Stack[1] View[0|] View[0|]');
        Observer.Verify();
    end;

    // C8: a test local holds the session's view.
    [Test]
    procedure C8_TestLocalHoldsSessionView()
    var
        Observer: Codeunit "Probe Observer";
        Held: Codeunit "WF View";
    begin
        Setup();
        Sess.DirtyView(7);
        Sess.GetView(Held);
        Observer.Observe('pre held', Held.State());
        ClearAll();
        Observer.Observe('post held', Held.State());
        Observer.Observe('post sess view', Sess.ViewState());
        Sess.ClearInside();
        Observer.Observe('after session clearall held', Held.State());
        Observer.Observe('after session clearall sess view', Sess.ViewState());
        Observer.Expect('pre held', 'View[7|t]');
        Observer.Expect('post held', 'View[7|t]');
        Observer.Expect('post sess view', 'View[7|t]');
        Observer.Expect('after session clearall held', 'View[0|]');
        Observer.Expect('after session clearall sess view', 'View[0|]');
        Observer.Verify();
    end;

    // C12: the base tree (the view only in the session) under owners other than the test codeunit.
    [Test]
    procedure C12_Owner_Plain()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WF Plain Owner";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Owner.Take(Sale);
        Owner.ClearGlobals();
        Observer.Observe('test sale', Sale.State());
        Observer.Observe('owner sale', Owner.SaleState());
        Observer.Observe('sess view', Sess.ViewState());
        Observer.Observe('sess', Sess.State());
        Observer.Expect('test sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('owner sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('sess view', 'View[7|t]');
        Observer.Expect('sess', 'Sess[4|Yes|1]');
        Observer.Verify();
    end;

    [Test]
    procedure C12_Owner_Normal()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WF Normal Owner";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Owner.Take(Sale);
        Owner.ClearGlobals();
        Observer.Observe('test sale', Sale.State());
        Observer.Observe('owner sale', Owner.SaleState());
        Observer.Observe('sess view', Sess.ViewState());
        Observer.Observe('sess', Sess.State());
        Observer.Expect('test sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('owner sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('sess view', 'View[7|t]');
        Observer.Expect('sess', 'Sess[4|Yes|1]');
        Observer.Verify();
    end;

    [Test]
    procedure C12_Owner_TableNo()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WF TableNo Owner";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Owner.Take(Sale);
        Owner.ClearGlobals();
        Observer.Observe('test sale', Sale.State());
        Observer.Observe('owner sale', Owner.SaleState());
        Observer.Observe('sess view', Sess.ViewState());
        Observer.Observe('sess', Sess.State());
        Observer.Expect('test sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('owner sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('sess view', 'View[7|t]');
        Observer.Expect('sess', 'Sess[4|Yes|1]');
        Observer.Verify();
    end;

    [Test]
    procedure C12_Owner_Report()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Report "WF Report Owner";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Owner.Take(Sale);
        Owner.ClearGlobals();
        Observer.Observe('test sale', Sale.State());
        Observer.Observe('owner sale', Owner.SaleState());
        Observer.Observe('sess view', Sess.ViewState());
        Observer.Observe('sess', Sess.State());
        Observer.Expect('test sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('owner sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('sess view', 'View[7|t]');
        Observer.Expect('sess', 'Sess[4|Yes|1]');
        Observer.Verify();
    end;

    [Test]
    procedure C12_Owner_SingleInstanceNotSession()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "WF SI Owner";
    begin
        Setup();
        Sale.Dirty();
        Sess.Dirty();
        Sess.DirtyView(7);
        Owner.Take(Sale);
        Owner.ClearGlobals();
        Observer.Observe('test sale', Sale.State());
        Observer.Observe('owner sale', Owner.SaleState());
        Observer.Observe('sess view', Sess.ViewState());
        Observer.Observe('sess', Sess.State());
        Observer.Expect('test sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('owner sale', 'Sale[0|No|Front[0|No|Stack[0]|Stack[0]|1]]');
        Observer.Expect('sess view', 'View[7|t]');
        Observer.Expect('sess', 'Sess[4|Yes|1]');
        Observer.Verify();
    end;
}
