
// Neighbors of the interface cells of corpus PR 1805 (the ClearAll walk, assumption clear-all-walk): the shape of
// ClearSharedCodeunitTreeIfaceTestGlobal.al (a store that holds itself and, through an Interface global, a node that
// implements the interface and holds the store back; a SingleInstance session that holds the store), one fact changed per test.
interface "NI Get Set"
{
    procedure GetN(): Integer;
    procedure SetN(V: Integer);
}

codeunit 91001 "NI Node" implements "NI Get Set"
{
    var
        N: Integer;
        Back: Codeunit "NI Store";

    procedure Init(StoreIn: Codeunit "NI Store")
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
}

codeunit 91002 "NI Leaf" implements "NI Get Set"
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

codeunit 91003 "NI Text Node" implements "NI Get Set"
{
    var
        N: Integer;
        T: Text;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
        T := Format(V);
    end;
}

codeunit 91004 "NI SI Node" implements "NI Get Set"
{
    SingleInstance = true;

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

codeunit 91005 "NI Iface Node" implements "NI Get Set"
{
    var
        N: Integer;
        Inner: Interface "NI Get Set";

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure SetN(V: Integer)
    var
        L: Codeunit "NI Leaf";
    begin
        N := V;
        Inner := L;
    end;
}

codeunit 91006 "NI L4"
{
    var
        N: Integer;
        IV4: Interface "NI Get Set";

    procedure Put(I: Interface "NI Get Set")
    begin
        N := 4;
        IV4 := I;
        IV4.SetN(40);
    end;
}

codeunit 91007 "NI L3"
{
    var
        N: Integer;
        L4: Codeunit "NI L4";
        IV3: Interface "NI Get Set";

    procedure Put(Level: Integer; I: Interface "NI Get Set")
    begin
        N := 3;
        if Level = 3 then begin
            IV3 := I;
            IV3.SetN(30);
        end else
            L4.Put(I);
    end;
}

codeunit 91008 "NI L2"
{
    var
        N: Integer;
        L3: Codeunit "NI L3";

    procedure Put(Level: Integer; I: Interface "NI Get Set")
    begin
        N := 2;
        L3.Put(Level, I);
    end;
}

codeunit 91009 "NI L1"
{
    var
        N: Integer;
        L2: Codeunit "NI L2";

    procedure Put(Level: Integer; I: Interface "NI Get Set")
    begin
        N := 1;
        L2.Put(Level, I);
    end;
}

codeunit 91010 "NI Store"
{
    var
        N: Integer;
        Myself: Codeunit "NI Store";
        IV: Interface "NI Get Set";
        Deep: Codeunit "NI L1";

    procedure InitWith(ThisIn: Codeunit "NI Store"; I: Interface "NI Get Set")
    begin
        Myself := ThisIn;
        IV := I;
    end;

    procedure PutDeep(Level: Integer; I: Interface "NI Get Set")
    begin
        Deep.Put(Level, I);
    end;

    procedure GetIV(var I: Interface "NI Get Set")
    begin
        I := IV;
    end;

    procedure Dirty()
    begin
        N := 1;
        IV.SetN(10);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|iv %3]', N, Myself.GetN(), IV.GetN()));
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;
}

codeunit 91011 "NI Sess"
{
    SingleInstance = true;

    trigger OnRun()
    begin
        ClearAll();
    end;

    var
        Store: Codeunit "NI Store";
        Count: Integer;

    procedure Construct()
    var
        Node: Codeunit "NI Node";
    begin
        ClearAll();
        Node.Init(Store);
        Store.InitWith(Store, Node);
        Count := 6;
    end;

    procedure ConstructWith(I: Interface "NI Get Set")
    begin
        ClearAll();
        Store.InitWith(Store, I);
        Count := 6;
    end;

    procedure GetStore(var StoreOut: Codeunit "NI Store")
    begin
        StoreOut := Store;
    end;
}

codeunit 91012 "NI LStore"
{
    var
        N: Integer;
        Myself: Codeunit "NI LStore";
        L: List of [Interface "NI Get Set"];

    procedure Init(ThisIn: Codeunit "NI LStore")
    var
        Leaf: Codeunit "NI Leaf";
    begin
        Myself := ThisIn;
        Leaf.SetN(5);
        L.Add(Leaf);
        N := 1;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('LStore[%1|count %2]', N, L.Count()));
    end;
}

codeunit 91013 "NI LSess"
{
    SingleInstance = true;

    var
        Store: Codeunit "NI LStore";
        Count: Integer;

    procedure Construct()
    begin
        ClearAll();
        Store.Init(Store);
        Count := 6;
    end;

    procedure GetStore(var StoreOut: Codeunit "NI LStore")
    begin
        StoreOut := Store;
    end;
}

codeunit 91014 "NI Plain Owner"
{
    var
        S: Codeunit "NI Store";

    procedure Take(StoreIn: Codeunit "NI Store")
    begin
        S := StoreIn;
    end;

    procedure Clear()
    begin
        ClearAll();
    end;
}

codeunit 91101 "NI T 91101"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure Base_TestClearAll()
    var
        Observer: Codeunit "Probe Observer";

    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91102 "NI T 91102"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure TextNode_InIV()
    var
        Observer: Codeunit "Probe Observer";
        X: Codeunit "NI Text Node";
    begin
        Sess.ConstructWith(X);
        Sess.GetStore(S);
        S.Dirty();
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91103 "NI T 91103"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure SingleInstanceNode_InIV()
    var
        Observer: Codeunit "Probe Observer";
        X: Codeunit "NI SI Node";
    begin
        Sess.ConstructWith(X);
        Sess.GetStore(S);
        S.Dirty();
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 10]');
        Observer.Verify();
    end;
}

codeunit 91104 "NI T 91104"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure NodeWithIfaceGlobal_InIV()
    var
        Observer: Codeunit "Probe Observer";
        X: Codeunit "NI Iface Node";
    begin
        Sess.ConstructWith(X);
        Sess.GetStore(S);
        S.Dirty();
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91105 "NI T 91105"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure Depth4_IfaceAtL3()
    var
        Observer: Codeunit "Probe Observer";
        D: Codeunit "NI Leaf";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        S.PutDeep(3, D);
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91106 "NI T 91106"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure Depth5_IfaceAtL4()
    var
        Observer: Codeunit "Probe Observer";
        D: Codeunit "NI Leaf";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        S.PutDeep(4, D);
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91107 "NI T 91107"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";
        LI: List of [Interface "NI Get Set"];

    [Test]
    procedure OwnerListOfIface()
    var
        Observer: Codeunit "Probe Observer";
        Leaf: Codeunit "NI Leaf";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        LI.Add(Leaf);
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91108 "NI T 91108"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";
        DI: Dictionary of [Integer, Interface "NI Get Set"];

    [Test]
    procedure OwnerDictOfIface()
    var
        Observer: Codeunit "Probe Observer";
        Leaf: Codeunit "NI Leaf";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        DI.Add(1, Leaf);
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91109 "NI T 91109"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";
        VI: Variant;

    [Test]
    procedure OwnerVariantHoldsIface()
    var
        Observer: Codeunit "Probe Observer";
        Leaf: Codeunit "NI Leaf";
        I: Interface "NI Get Set";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        I := Leaf;
        VI := I;
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91110 "NI T 91110"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";
        TU: Interface "NI Get Set";

    [Test]
    procedure OwnerIfaceUnsharedNotLeaf()
    var
        Observer: Codeunit "Probe Observer";
        Free: Codeunit "NI Node";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        TU := Free;
        TU.SetN(9);
        Clear(Free); // TU is then the only holder of the instance
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91111 "NI T 91111"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";

    local procedure ClearViaHelper()
    begin
        ClearAll();
    end;

    [Test]
    procedure HelperWithTestLocalOnNode()
    var
        Observer: Codeunit "Probe Observer";
        IL: Interface "NI Get Set";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        S.GetIV(IL);
        ClearViaHelper();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91112 "NI T 91112"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure CodeunitRunOfSession()
    var
        Observer: Codeunit "Probe Observer";

    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        Codeunit.Run(Codeunit::"NI Sess");
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91113 "NI T 91113"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure PlainOwner()
    var
        Observer: Codeunit "Probe Observer";
        P: Codeunit "NI Plain Owner";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        P.Take(S);
        P.Clear();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91114 "NI T 91114"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";


    [Test]
    procedure NoSession()
    var
        Observer: Codeunit "Probe Observer";
        Node: Codeunit "NI Node";
        Mine: Codeunit "NI Store";
    begin
        Node.Init(Mine);
        Mine.InitWith(Mine, Node);
        S := Mine;
        Clear(Mine);
        S.Dirty();
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91115 "NI T 91115"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI Sess";
        S: Codeunit "NI Store";
        T1: Interface "NI Get Set";
        T2: Interface "NI Get Set";

    [Test]
    procedure TwoIfaceGlobalsShareOutside()
    var
        Observer: Codeunit "Probe Observer";
        Leaf: Codeunit "NI Leaf";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        S.Dirty();
        T1 := Leaf;
        T2 := Leaf;
        T1.SetN(9);
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'Store[0|myself 0|iv 0]');
        Observer.Verify();
    end;
}

codeunit 91116 "NI T 91116"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "NI LSess";
        S: Codeunit "NI LStore";

    [Test]
    procedure NodeListOfIface()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Sess.Construct();
        Sess.GetStore(S);
        ClearAll();
        Observer.Observe('store', S.State());
        Observer.Expect('store', 'LStore[0|count 0]');
        Observer.Verify();
    end;
}
