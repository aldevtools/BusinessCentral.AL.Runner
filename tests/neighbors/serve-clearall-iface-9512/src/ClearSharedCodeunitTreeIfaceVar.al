// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); the interfaces and the nodes "CSI V2" to "CSI SV" (83280 to 83284) of
//   ClearSharedCodeunitTreeIface.al; objects 83291 to 83296
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9512), observed first, then asserted.
// Facts: the tree of ClearSharedCodeunitTreeIface.al with the interface nodes held through INTERFACE variables (globals of the nodes):
//   Front.IV2 (Interface "CSI Get Set") -> V2 at level 2; Mid.IV3 (Interface "CSI Twice") -> V3 (two interfaces) at level 3;
//   Low.IV4 -> V4 at level 4; VS held by Mid through a codeunit variable and by Low through an interface variable (Low.ISV);
//   the session's own global ISV -> SV. Each interface variable except Low.ISV is the only holder of its instance (assigned from a local).
//   Every holder reads its target through a TryFunction ('unset' if the call fails) and with "is" (Interface is "CSI Get Set").
//   Cells as in ClearSharedCodeunitTreeIface.al. Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - ClearAll does NOT unassign an interface variable: after ClearAll in the test method, in a helper and inside the session, every
//     interface variable of the tree still points at its instance ("is" Yes, calls do not raise) and the instance reads reset (0).
//   - VS stays one instance across its codeunit holder and its interface holder: writes cross both ways.
//   - The session's own interface global ISV: after a test-codeunit ClearAll it keeps its target with its value (66); after the
//     session's own ClearAll it still points at an instance ("is" Yes) that reads 0.
//   - A local Interface variable of the test method taken from Front.IV2 before the ClearAll still points at V2 and a write through it
//     shows through Front.IV2.
//   Test order: NextTestReads reads the tree ClearAllAtEnd left; they must run in declaration order in one codeunit run.
//   Not measured: see ClearSharedCodeunitTreeIface.al.
// BC versions: 27, 28, 29

codeunit 83291 "CSI B Low"
{
    var
        N: Integer;
        IV4: Interface "CSI Get Set";
        ISV: Interface "CSI Get Set";

    procedure Init(VSIn: Codeunit "CSI VS")
    var
        V4: Codeunit "CSI V4";
    begin
        IV4 := V4;
        ISV := VSIn;
    end;

    procedure Dirty()
    begin
        N := 4;
        IV4.SetN(40);
    end;

    [TryFunction]
    local procedure TryIV4(var R: Integer)
    begin
        R := IV4.GetN();
    end;

    [TryFunction]
    local procedure TryISV(var R: Integer)
    begin
        R := ISV.GetN();
    end;

    [TryFunction]
    local procedure TrySetISV(V: Integer)
    begin
        ISV.SetN(V);
    end;

    procedure ISVText(): Text
    var
        R: Integer;
    begin
        if TryISV(R) then
            exit(Format(R));
        exit('unset');
    end;

    procedure SetISV(V: Integer): Text
    begin
        if TrySetISV(V) then
            exit('written');
        exit('unset');
    end;

    procedure State(): Text
    var
        R: Integer;
        IV4Text: Text;
    begin
        IV4Text := 'unset';
        if TryIV4(R) then
            IV4Text := Format(R);
        exit(StrSubstNo('Low[%1|iv4 %2 is %3|isv %4 is %5]', N, IV4Text, IV4 is "CSI Get Set", ISVText(), ISV is "CSI Get Set"));
    end;
}

codeunit 83292 "CSI B Mid"
{
    var
        N: Integer;
        Low: Codeunit "CSI B Low";
        IV3: Interface "CSI Twice";
        VS: Codeunit "CSI VS";

    procedure Init()
    var
        V3: Codeunit "CSI V3";
    begin
        IV3 := V3;
        Low.Init(VS);
    end;

    procedure Dirty()
    begin
        N := 3;
        IV3.SetHalf(30);
        VS.SetN(35);
        Low.Dirty();
    end;

    [TryFunction]
    local procedure TryIV3(var R: Integer)
    begin
        R := IV3.GetTwice();
    end;

    procedure SetVS(V: Integer)
    begin
        VS.SetN(V);
    end;

    procedure VSN(): Integer
    begin
        exit(VS.GetN());
    end;

    procedure VSViaLow(): Text
    begin
        exit(Low.ISVText());
    end;

    procedure SetVSViaLow(V: Integer): Text
    begin
        exit(Low.SetISV(V));
    end;

    procedure State(): Text
    var
        R: Integer;
        IV3Text: Text;
    begin
        IV3Text := 'unset';
        if TryIV3(R) then
            IV3Text := Format(R);
        exit(StrSubstNo('Mid[%1|iv3 twice %2 is %3|vs %4|%5]', N, IV3Text, IV3 is "CSI Get Set", VS.GetN(), Low.State()));
    end;
}

codeunit 83293 "CSI B Front"
{
    var
        N: Integer;
        Back: Codeunit "CSI B Store";
        Sess: Codeunit "CSI B Sess";
        Mid: Codeunit "CSI B Mid";
        IV2: Interface "CSI Get Set";

    procedure Init(StoreIn: Codeunit "CSI B Store")
    var
        V2: Codeunit "CSI V2";
    begin
        Back := StoreIn;
        IV2 := V2;
        Mid.Init();
    end;

    procedure Dirty()
    begin
        N := 2;
        IV2.SetN(20);
        Mid.Dirty();
        Sess.DirtyOwn();
    end;

    [TryFunction]
    local procedure TryIV2(var R: Integer)
    begin
        R := IV2.GetN();
    end;

    procedure IV2Err(): Text
    var
        R: Integer;
    begin
        ClearLastError();
        if TryIV2(R) then
            exit('no error');
        exit(GetLastErrorText());
    end;

    procedure GetIV2(var I: Interface "CSI Get Set")
    begin
        I := IV2;
    end;

    procedure SetVSViaMid(V: Integer)
    begin
        Mid.SetVS(V);
    end;

    procedure VSViaLow(): Text
    begin
        exit(Mid.VSViaLow());
    end;

    procedure SetVSViaLow(V: Integer): Text
    begin
        exit(Mid.SetVSViaLow(V));
    end;

    procedure VSViaMid(): Integer
    begin
        exit(Mid.VSN());
    end;

    procedure State(): Text
    var
        R: Integer;
        IV2Text: Text;
    begin
        IV2Text := 'unset';
        if TryIV2(R) then
            IV2Text := Format(R);
        exit(StrSubstNo('Front[%1|back %2|iv2 %3 is %4|sess %5|%6]', N, Back.GetN(), IV2Text, IV2 is "CSI Get Set", Sess.GetCount(), Mid.State()));
    end;
}

codeunit 83294 "CSI B Store"
{
    var
        N: Integer;
        Myself: Codeunit "CSI B Store";
        Front: Codeunit "CSI B Front";

    procedure Init(ThisIn: Codeunit "CSI B Store")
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

    procedure IV2Err(): Text
    begin
        exit(Front.IV2Err());
    end;

    procedure GetIV2(var I: Interface "CSI Get Set")
    begin
        Front.GetIV2(I);
    end;

    procedure SetVSViaMid(V: Integer)
    begin
        Front.SetVSViaMid(V);
    end;

    procedure VSViaLow(): Text
    begin
        exit(Front.VSViaLow());
    end;

    procedure SetVSViaLow(V: Integer): Text
    begin
        exit(Front.SetVSViaLow(V));
    end;

    procedure VSViaMid(): Integer
    begin
        exit(Front.VSViaMid());
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|%3]', N, Myself.GetN(), Front.State()));
    end;
}

codeunit 83295 "CSI B Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSI B Store";
        ISV: Interface "CSI Get Set";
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
    var
        SV: Codeunit "CSI SV";
    begin
        Clear(Store);
        Store.Init(Store);
        ISV := SV;
        Count := 6;
    end;

    procedure DirtyOwn()
    begin
        ISV.SetN(66);
    end;

    [TryFunction]
    local procedure TryISV(var R: Integer)
    begin
        R := ISV.GetN();
    end;

    procedure GetCount(): Integer
    begin
        exit(Count);
    end;

    procedure GetStore(var StoreOut: Codeunit "CSI B Store")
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
    var
        R: Integer;
        ISVText: Text;
    begin
        ISVText := 'unset';
        if TryISV(R) then
            ISVText := Format(R);
        exit(StrSubstNo('Sess[%1|isv %2 is %3|%4]', Count, ISVText, ISV is "CSI Get Set", Store.State()));
    end;
}

codeunit 83296 "CSI B Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSI B Sess";
        S: Codeunit "CSI B Store";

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
        Observer.Observe(Prefix + ' iv2 call error', S.IV2Err());
    end;

    // A write through the test's variable shows through the session's handle, and back; the shared node VS (a codeunit variable
    // in Mid, an interface variable in Low) written through each holder and read through the other.
    local procedure Cross(var Observer: Codeunit "Probe Observer"; Prefix: Text)
    begin
        S.SetN(77);
        Observer.Observe(Prefix + ' cross to sess', Format(Sess.StoreN()));
        Sess.SetStoreN(78);
        Observer.Observe(Prefix + ' cross to test', Format(S.GetN()));
        S.SetVSViaMid(55);
        Observer.Observe(Prefix + ' shared vs mid to low', S.VSViaLow());
        Observer.Observe(Prefix + ' shared vs low write', S.SetVSViaLow(56));
        Observer.Observe(Prefix + ' shared vs low to mid', Format(S.VSViaMid()));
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
        Observer.Expect('dirty store', 'Store[1|myself 1|Front[2|back 1|iv2 20 is Yes|sess 6|Mid[3|iv3 twice 60 is Yes|vs 35|Low[4|iv4 40 is Yes|isv 35 is Yes]]]]');
        Observer.Expect('dirty sess', 'Sess[6|isv 66 is Yes|Store[1|myself 1|Front[2|back 1|iv2 20 is Yes|sess 6|Mid[3|iv3 twice 60 is Yes|vs 35|Low[4|iv4 40 is Yes|isv 35 is Yes]]]]]');
        Observer.Expect('dirty iv2 call error', 'no error');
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
        S.GetIV2(IL);
        ClearAll();
        ReadAll(Observer, 'after clearall');
        Observer.Observe('local iface to v2 is', Format(IL is "CSI Get Set"));
        Observer.Observe('local iface to v2 n', Format(IL.GetN()));
        IL.SetN(23);
        Observer.Observe('local iface write seen by tree', S.State());
        Cross(Observer, 'after clearall');
        Observer.Expect('after clearall store', 'Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 6|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]');
        Observer.Expect('after clearall sess', 'Sess[6|isv 66 is Yes|Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 6|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]]');
        Observer.Expect('after clearall iv2 call error', 'no error');
        Observer.Expect('local iface to v2 is', 'Yes');
        Observer.Expect('local iface to v2 n', '0');
        Observer.Expect('local iface write seen by tree', 'Store[0|myself 0|Front[0|back 0|iv2 23 is Yes|sess 6|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]');
        Observer.Expect('after clearall cross to sess', '77');
        Observer.Expect('after clearall cross to test', '78');
        Observer.Expect('after clearall shared vs mid to low', '55');
        Observer.Expect('after clearall shared vs low write', 'written');
        Observer.Expect('after clearall shared vs low to mid', '56');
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
        Observer.Expect('after helper store', 'Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 6|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]');
        Observer.Expect('after helper sess', 'Sess[6|isv 66 is Yes|Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 6|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]]');
        Observer.Expect('after helper iv2 call error', 'no error');
        Observer.Expect('after helper cross to sess', '77');
        Observer.Expect('after helper cross to test', '78');
        Observer.Expect('after helper shared vs mid to low', '55');
        Observer.Expect('after helper shared vs low write', 'written');
        Observer.Expect('after helper shared vs low to mid', '56');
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
        Observer.Expect('construct pre store', 'Store[1|myself 1|Front[2|back 1|iv2 20 is Yes|sess 6|Mid[3|iv3 twice 60 is Yes|vs 35|Low[4|iv4 40 is Yes|isv 35 is Yes]]]]');
        Observer.Expect('construct pre sess', 'Sess[6|isv 66 is Yes|Store[1|myself 1|Front[2|back 1|iv2 20 is Yes|sess 6|Mid[3|iv3 twice 60 is Yes|vs 35|Low[4|iv4 40 is Yes|isv 35 is Yes]]]]]');
        Observer.Expect('construct post store', 'Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 0|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]');
        Observer.Expect('construct post sess', 'Sess[0|isv 0 is Yes|Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 0|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]]');
        Observer.Expect('after construct store', 'Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 0|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]');
        Observer.Expect('after construct sess', 'Sess[0|isv 0 is Yes|Store[0|myself 0|Front[0|back 0|iv2 0 is Yes|sess 0|Mid[0|iv3 twice 0 is Yes|vs 0|Low[0|iv4 0 is Yes|isv 0 is Yes]]]]]');
        Observer.Expect('after construct iv2 call error', 'no error');
        Observer.Expect('after construct cross to sess', '77');
        Observer.Expect('after construct cross to test', '78');
        Observer.Expect('after construct shared vs mid to low', '55');
        Observer.Expect('after construct shared vs low write', 'written');
        Observer.Expect('after construct shared vs low to mid', '56');
        Observer.Verify();
    end;
}
