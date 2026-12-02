// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); interface "CSI Get Set" and "CSI V2" (83280) of ClearSharedCodeunitTreeIface.al;
//   objects 83279 and 83297 to 83299
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9512), observed first, then asserted.
// Facts: Interface variables that are globals of the TEST codeunit itself, next to the shared store. The store holds itself and,
//   through an interface variable IV, a node "CSI C Node" (level 1) that implements the interface and holds the store back.
//   TI (test global) holds the same node as IV; TU (test global) holds a "CSI V2" instance nothing else holds.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - ClearAll in the test method (last statement, read in the next test, or read in the same test): TI and TU stay assigned ("is"
//     Yes, calls work), both instances read reset (0); TI is still the store's node: a write through TI shows through the store's IV.
//   - ClearAll inside the SingleInstance session: the store and its node reset (TI reads 0, still shared with IV); TU, which the
//     session does not reach, keeps its value (9).
//   Test order: NextTestReads reads what ClearAllAtEnd left; they must run in declaration order in one codeunit run.
//   Not measured: see ClearSharedCodeunitTreeIface.al.
// BC versions: 27, 28, 29

codeunit 83297 "CSI C Node" implements "CSI Get Set"
{
    var
        N: Integer;
        Back: Codeunit "CSI C Store";

    procedure Init(StoreIn: Codeunit "CSI C Store")
    begin
        Back := StoreIn;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure BackN(): Integer
    begin
        exit(Back.GetN());
    end;
}

codeunit 83298 "CSI C Store"
{
    var
        N: Integer;
        Myself: Codeunit "CSI C Store";
        IV: Interface "CSI Get Set";

    procedure Init(ThisIn: Codeunit "CSI C Store")
    var
        Node: Codeunit "CSI C Node";
    begin
        Myself := ThisIn;
        Node.Init(ThisIn);
        IV := Node;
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
        IV.SetN(10);
    end;

    procedure GetIV(var I: Interface "CSI Get Set")
    begin
        I := IV;
    end;

    [TryFunction]
    local procedure TryIV(var R: Integer)
    begin
        R := IV.GetN();
    end;

    procedure State(): Text
    var
        R: Integer;
        IVText: Text;
    begin
        IVText := 'unset';
        if TryIV(R) then
            IVText := Format(R);
        exit(StrSubstNo('Store[%1|myself %2|iv %3 is %4]', N, Myself.GetN(), IVText, IV is "CSI Get Set"));
    end;
}

codeunit 83299 "CSI C Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSI C Store";
        Count: Integer;

    procedure Construct()
    begin
        ClearAll();
    end;

    // The same as Construct(), reading the tree before ClearAll() and right after it.
    procedure ConstructObserved(var Observer: Codeunit "Probe Observer")
    begin
        Observer.Observe('construct pre sess', State());
        ClearAll();
        Observer.Observe('construct post sess', State());
    end;

    procedure Start()
    begin
        Clear(Store);
        Store.Init(Store);
        Count := 6;
    end;

    procedure GetStore(var StoreOut: Codeunit "CSI C Store")
    begin
        StoreOut := Store;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Sess[%1|%2]', Count, Store.State()));
    end;
}

codeunit 83279 "CSI C Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSI C Sess";
        S: Codeunit "CSI C Store";
        TI: Interface "CSI Get Set";
        TU: Interface "CSI Get Set";

    // TI holds the store's node (also held by the store's interface variable IV); TU holds an instance nothing else holds.
    local procedure Setup()
    var
        Free: Codeunit "CSI V2";
    begin
        Sess.Construct();
        Sess.Start();
        Sess.GetStore(S);
        S.GetIV(TI);
        TU := Free;
    end;

    local procedure Dirty()
    begin
        S.Dirty();
        TU.SetN(9);
    end;

    [TryFunction]
    local procedure TryTI(var R: Integer)
    begin
        R := TI.GetN();
    end;

    [TryFunction]
    local procedure TryTU(var R: Integer)
    begin
        R := TU.GetN();
    end;

    local procedure ReadAll(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    var
        R: Integer;
    begin
        Observer.Observe(Prefix + ' store', S.State());
        Observer.Observe(Prefix + ' sess', Sess.State());
        Observer.Observe(Prefix + ' ti is', Format(TI is "CSI Get Set"));
        ClearLastError();
        if TryTI(R) then
            Observer.Observe(Prefix + ' ti n', Format(R))
        else
            Observer.Observe(Prefix + ' ti n error', GetLastErrorText());
        Observer.Observe(Prefix + ' tu is', Format(TU is "CSI Get Set"));
        ClearLastError();
        if TryTU(R) then
            Observer.Observe(Prefix + ' tu n', Format(R))
        else
            Observer.Observe(Prefix + ' tu n error', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TrySetTI(V: Integer)
    begin
        TI.SetN(V);
    end;

    // A write through the test's interface variable TI shows in the store's IV (same instance), and the store's back link.
    local procedure Cross(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        S.SetN(77);
        Observer.Observe(Prefix + ' cross to sess', Sess.State());
        if TrySetTI(44) then
            Observer.Observe(Prefix + ' ti write seen by store', S.State())
        else
            Observer.Observe(Prefix + ' ti write', 'unset');
    end;

    [Test]
    procedure ClearAllAtEnd()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Dirty();
        ReadAll(Observer, 'dirty');
        ClearAll();
        Observer.Expect('dirty store', 'Store[1|myself 1|iv 10 is Yes]');
        Observer.Expect('dirty sess', 'Sess[6|Store[1|myself 1|iv 10 is Yes]]');
        Observer.Expect('dirty ti is', 'Yes');
        Observer.Expect('dirty ti n', '10');
        Observer.Expect('dirty tu is', 'Yes');
        Observer.Expect('dirty tu n', '9');
        Observer.Verify();
    end;


    [Test]
    procedure ClearAllSameTest()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Dirty();
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Cross(Observer, 'after clearall');
        Observer.Expect('after clearall store', 'Store[0|myself 0|iv 0 is Yes]');
        Observer.Expect('after clearall sess', 'Sess[6|Store[0|myself 0|iv 0 is Yes]]');
        Observer.Expect('after clearall ti is', 'Yes');
        Observer.Expect('after clearall ti n', '0');
        Observer.Expect('after clearall tu is', 'Yes');
        Observer.Expect('after clearall tu n', '0');
        Observer.Expect('after clearall cross to sess', 'Sess[6|Store[77|myself 77|iv 0 is Yes]]');
        Observer.Expect('after clearall ti write seen by store', 'Store[77|myself 77|iv 44 is Yes]');
        Observer.Verify();
    end;

    [Test]
    procedure SessionClearAll_OverDirtyTree()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Setup();
        Dirty();
        Sess.ConstructObserved(Observer);
        ReadAll(Observer, 'after construct');
        Cross(Observer, 'after construct');
        Observer.Expect('construct pre sess', 'Sess[6|Store[1|myself 1|iv 10 is Yes]]');
        Observer.Expect('construct post sess', 'Sess[0|Store[0|myself 0|iv 0 is Yes]]');
        Observer.Expect('after construct store', 'Store[0|myself 0|iv 0 is Yes]');
        Observer.Expect('after construct sess', 'Sess[0|Store[0|myself 0|iv 0 is Yes]]');
        Observer.Expect('after construct ti is', 'Yes');
        Observer.Expect('after construct ti n', '0');
        Observer.Expect('after construct tu is', 'Yes');
        Observer.Expect('after construct tu n', '9');
        Observer.Expect('after construct cross to sess', 'Sess[0|Store[77|myself 77|iv 0 is Yes]]');
        Observer.Expect('after construct ti write seen by store', 'Store[77|myself 77|iv 44 is Yes]');
        Observer.Verify();
    end;
}
