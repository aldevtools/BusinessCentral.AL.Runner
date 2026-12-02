// Neighbors of the helper route of corpus PR 1805 (ClearSharedCodeunitTreeIface.al ClearAllInHelper): the measured helper
// `ClearViaHelper()` has no parameter, no local and no attribute. Each codeunit changes one of these facts on the A tree.

codeunit 91117 "NI T 91117"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSI A Sess";
        S: Codeunit "CSI A Store";

    local procedure ClearViaHelper()
    var
        IL: Interface "CSI Get Set";
    begin
        S.GetV2(IL);
        ClearAll();
    end;

    // The helper holds V2 in an Interface local.
    [Test]
    procedure HelperIfaceLocal()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
        S.Dirty();
        ClearViaHelper();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|Front[0|back 0|v2 0|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Verify();
    end;
}

codeunit 91118 "NI T 91118"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSI A Sess";
        S: Codeunit "CSI A Store";

    local procedure ClearViaHelper(Store: Codeunit "CSI A Store")
    begin
        ClearAll();
    end;

    // The helper has a codeunit parameter that holds the store.
    [Test]
    procedure HelperStoreParam()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
        S.Dirty();
        ClearViaHelper(S);
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|Front[0|back 0|v2 0|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Verify();
    end;
}

codeunit 91119 "NI T 91119"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSI A Sess";
        S: Codeunit "CSI A Store";

    [TryFunction]
    local procedure ClearViaHelper()
    begin
        ClearAll();
    end;

    // The helper is a TryFunction.
    [Test]
    procedure HelperTryFunction()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
        S.Dirty();
        if ClearViaHelper() then;
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|Front[0|back 0|v2 0|sess 6|Mid[0|v3 0 twice 0|vs 0|Low[0|v4 0|vs 0]]]]');
        Observer.Verify();
    end;
}
