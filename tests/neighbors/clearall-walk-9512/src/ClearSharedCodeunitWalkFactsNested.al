// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); "WF View" (codeunit 54900) and the interface "WF Show" of ClearSharedCodeunitWalkFacts.al;
//   self-contained objects 54920 to 54929
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9512), observed first, then asserted.
// Facts: ClearAll() in a test codeunit whose ROOT global is held by nobody else (an unshared root) while a nested plain node of it is held
//   by something else. Root A ("WF Holder", or "WF Cell Root") is a test codeunit global; its nested node ("WF View" at depth 1, at
//   depth 2 under "WF Holder2", or "WF Cell" with one Integer) is also held by a test local, a SingleInstance codeunit or an Interface
//   variable. Each test starts with Clear() of the root, so no link from an earlier test is left.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - The nested node is reset IN PLACE, and its other holder sees the reset: the local reads 0 (View[0|]; with one Integer: 0) after
//     ClearAll(), the root reads the same instance (a write through the local reads back through the root, and the other way).
//     Held at depth 1 (C9_UnsharedRoot_NestedHeldByLocal, C9_IntegerOnly_LocalWrote, C9_IntegerOnly_RootWrote), at depth 2 below another
//     nested node (C9_UnsharedRoot_DepthTwoHeldByLocal), as the middle node itself (C9_UnsharedRoot_MiddleHeldByLocal), by a
//     SingleInstance codeunit (C9_UnsharedRoot_NestedHeldBySingleInstance) and by an Interface variable
//     (C9_UnsharedRoot_NestedHeldByInterface).
//   - Control cells: a nested node nobody else holds is reset too, and a shared root (a local holds the root as well) gives the same
//     reset as the unshared root.
//   Not measured (a runner must refuse these): a nested node with a temporary record, a Record or any other global kind besides Integer
//   and Text, a nested node held through a Variant, List or Dictionary, a nested node held by a test codeunit global of another test
//   codeunit, ClearAll() in a helper procedure of the test.
// BC versions: 27, 28, 29

codeunit 54920 "WF Holder2"
{
    var
        V: Codeunit "WF View";

    procedure DirtyV(NewN: Integer)
    begin
        V.Dirty(NewN);
    end;

    procedure GetV(var ViewOut: Codeunit "WF View")
    begin
        ViewOut := V;
    end;

    procedure VState(): Text
    begin
        exit(V.State());
    end;
}

codeunit 54921 "WF Holder"
{
    var
        V: Codeunit "WF View";
        Sub: Codeunit "WF Holder2";
        N: Integer;

    procedure SetN(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure DirtyV(NewN: Integer)
    begin
        V.Dirty(NewN);
    end;

    procedure GetV(var ViewOut: Codeunit "WF View")
    begin
        ViewOut := V;
    end;

    procedure VState(): Text
    begin
        exit(V.State());
    end;

    procedure DirtySub(NewN: Integer)
    begin
        Sub.DirtyV(NewN);
    end;

    procedure GetSub(var SubOut: Codeunit "WF Holder2")
    begin
        SubOut := Sub;
    end;

    procedure SubState(): Text
    begin
        exit(Sub.VState());
    end;
}

codeunit 54922 "WF Local SI"
{
    SingleInstance = true;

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

codeunit 54924 "WF Cell"
{
    var
        N: Integer;

    procedure Set(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 54925 "WF Cell Root"
{
    var
        B: Codeunit "WF Cell";

    procedure SetB(NewN: Integer)
    begin
        B.Set(NewN);
    end;

    procedure GetB(): Integer
    begin
        exit(B.Get());
    end;

    procedure GetCell(var CellOut: Codeunit "WF Cell")
    begin
        CellOut := B;
    end;
}

codeunit 54923 "WF Local Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        A: Codeunit "WF Holder";
        Root: Codeunit "WF Cell Root";

    // C9: the root A is a test global and nobody else holds it; its nested view is held by a test local.
    [Test]
    procedure C9_UnsharedRoot_NestedHeldByLocal()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
    begin
        Clear(A);
        A.SetN(1);
        A.DirtyV(5);
        A.GetV(Y);
        Y.Dirty(3);
        Observer.Observe('pre local', Y.State());
        Observer.Observe('pre root view', A.VState());
        ClearAll();
        Observer.Observe('post local', Y.State());
        Observer.Observe('post root view', A.VState());
        Observer.Observe('post root N', Format(A.GetN()));
        Y.Bump();
        Observer.Observe('bump via local, root view', A.VState());
        Observer.Expect('pre local', 'View[3|t]');
        Observer.Expect('pre root view', 'View[3|t]');
        Observer.Expect('post local', 'View[0|]');
        Observer.Expect('post root view', 'View[0|]');
        Observer.Expect('post root N', '0');
        Observer.Expect('bump via local, root view', 'View[1|]');
        Observer.Verify();
    end;

    // C9 control: nobody holds the nested view but the root.
    [Test]
    procedure C9_UnsharedRoot_NestedNotHeld()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Clear(A);
        A.SetN(1);
        A.DirtyV(5);
        ClearAll();
        Observer.Observe('post root view', A.VState());
        Observer.Observe('post root N', Format(A.GetN()));
        Observer.Expect('post root view', 'View[0|]');
        Observer.Expect('post root N', '0');
        Observer.Verify();
    end;

    // C9 control: the root is shared (a local holds it too), the nested view is held by another local.
    [Test]
    procedure C9_SharedRoot_NestedHeldByLocal()
    var
        Observer: Codeunit "Probe Observer";
        Alias: Codeunit "WF Holder";
        Y: Codeunit "WF View";
    begin
        Clear(A);
        Alias := A;
        A.SetN(1);
        A.DirtyV(5);
        A.GetV(Y);
        Y.Dirty(3);
        ClearAll();
        Observer.Observe('post local', Y.State());
        Observer.Observe('post root view', A.VState());
        Observer.Observe('post alias view', Alias.VState());
        Observer.Observe('post alias N', Format(Alias.GetN()));
        Observer.Expect('post local', 'View[0|]');
        Observer.Expect('post root view', 'View[0|]');
        Observer.Expect('post alias view', 'View[0|]');
        Observer.Expect('post alias N', '0');
        Observer.Verify();
    end;

    // C9 neighbor: the held view sits two levels down (A -> Sub -> view).
    [Test]
    procedure C9_UnsharedRoot_DepthTwoHeldByLocal()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        S: Codeunit "WF Holder2";
    begin
        Clear(A);
        A.DirtySub(5);
        A.GetSub(S);
        S.GetV(Y);
        Y.Dirty(3);
        Observer.Observe('pre local', Y.State());
        ClearAll();
        Observer.Observe('post local', Y.State());
        Observer.Observe('post root sub view', A.SubState());
        Observer.Observe('post sub local view', S.VState());
        Observer.Expect('pre local', 'View[3|t]');
        Observer.Expect('post local', 'View[0|]');
        Observer.Expect('post root sub view', 'View[0|]');
        Observer.Expect('post sub local view', 'View[0|]');
        Observer.Verify();
    end;

    // C9 neighbor: the local holds the middle node (A -> Sub), not the view.
    [Test]
    procedure C9_UnsharedRoot_MiddleHeldByLocal()
    var
        Observer: Codeunit "Probe Observer";
        S: Codeunit "WF Holder2";
    begin
        Clear(A);
        A.DirtySub(5);
        A.GetSub(S);
        Observer.Observe('pre sub view', S.VState());
        ClearAll();
        Observer.Observe('post sub view', S.VState());
        Observer.Observe('post root sub view', A.SubState());
        Observer.Expect('pre sub view', 'View[5|t]');
        Observer.Expect('post sub view', 'View[0|]');
        Observer.Expect('post root sub view', 'View[0|]');
        Observer.Verify();
    end;

    // C9 neighbor: the nested view is also held by a SingleInstance codeunit.
    [Test]
    procedure C9_UnsharedRoot_NestedHeldBySingleInstance()
    var
        Observer: Codeunit "Probe Observer";
        Si: Codeunit "WF Local SI";
        Y: Codeunit "WF View";
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        Si.Take(Y);
        Observer.Observe('pre si view', Si.VState());
        ClearAll();
        Observer.Observe('post si view', Si.VState());
        Observer.Observe('post root view', A.VState());
        Observer.Expect('pre si view', 'View[5|t]');
        Observer.Expect('post si view', 'View[0|]');
        Observer.Expect('post root view', 'View[0|]');
        Observer.Verify();
    end;

    // C9 neighbor: the nested view is held by an Interface variable.
    [Test]
    procedure C9_UnsharedRoot_NestedHeldByInterface()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF View";
        Shown: Interface "WF Show";
    begin
        Clear(A);
        A.DirtyV(5);
        A.GetV(Y);
        Shown := Y;
        Observer.Observe('pre shown', Shown.Show());
        ClearAll();
        Observer.Observe('post shown', Shown.Show());
        Observer.Observe('post root view', A.VState());
        Observer.Expect('pre shown', 'View[5|t]');
        Observer.Expect('post shown', 'View[0|]');
        Observer.Expect('post root view', 'View[0|]');
        Observer.Verify();
    end;

    // C9, the shape of the issue: the root is a test global nobody else holds, its nested node has one Integer, a test local holds the node.
    [Test]
    procedure C9_IntegerOnly_LocalWrote()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF Cell";
    begin
        Clear(Root);
        Root.GetCell(Y);
        Y.Set(3);
        Observer.Observe('pre local', Format(Y.Get()));
        Observer.Observe('pre root', Format(Root.GetB()));
        ClearAll();
        Observer.Observe('post local', Format(Y.Get()));
        Observer.Observe('post root', Format(Root.GetB()));
        Y.Set(5);
        Observer.Observe('write via local, root', Format(Root.GetB()));
        Observer.Expect('pre local', '3');
        Observer.Expect('pre root', '3');
        Observer.Expect('post local', '0');
        Observer.Expect('post root', '0');
        Observer.Expect('write via local, root', '5');
        Observer.Verify();
    end;

    // C9: the same, written through the root and not through the local.
    [Test]
    procedure C9_IntegerOnly_RootWrote()
    var
        Observer: Codeunit "Probe Observer";
        Y: Codeunit "WF Cell";
    begin
        Clear(Root);
        Root.SetB(4);
        Root.GetCell(Y);
        Observer.Observe('pre local', Format(Y.Get()));
        ClearAll();
        Observer.Observe('post local', Format(Y.Get()));
        Observer.Observe('post root', Format(Root.GetB()));
        Root.SetB(6);
        Observer.Observe('write via root, local', Format(Y.Get()));
        Observer.Expect('pre local', '4');
        Observer.Expect('post local', '0');
        Observer.Expect('post root', '0');
        Observer.Expect('write via root, local', '6');
        Observer.Verify();
    end;
}
