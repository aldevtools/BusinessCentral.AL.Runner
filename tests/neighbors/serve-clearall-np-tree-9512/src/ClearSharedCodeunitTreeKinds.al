// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); "CSB Rec" (table 83218) of ClearSharedCodeunitSaleTree.al; self-contained objects 83220 to 83223
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9657), observed first, then asserted.
// Facts: ClearAll of a test codeunit global whose store holds itself, with ONE extra fact compared with the Integer-only probe
//   (ClearSharedCodeunitSelfHold*.al): the globals of the store and of its node are of the kinds Record (filter set), Variant, JsonObject,
//   JsonArray, Dictionary of [Integer, Dictionary of [Text, Text]], array[3] of RecordRef (one open) and Label, besides an Integer.
//   Tree: store -> node (the node holds the store back).
//   Every tree has a store that holds itself (Myself) and is held back by every node, and a SingleInstance session codeunit that
//   holds the store ("Sess.Start" runs Clear(Store); Store.Init(Store); the test takes the store with GetStore(var S)).
//   Cells (the same four in each tree): ClearAllAtEnd + NextTestReads (the test ends with ClearAll() on its globals S and Sess; the
//   next test reads), ClearAllSameTest (ClearAll() then read in the same test), SessionClearAll_OverDirtyTree (ClearAll() inside the
//   SingleInstance session codeunit, over a dirty tree, read before it, right after it and from the test). "cross" = a write through
//   the test's variable shows through the session's handle and back.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three, in all four cells:
//   - Store and node are reset in place: Integer 0, the Record's fields and filter empty, the Variant empty, JsonObject, JsonArray and the
//     nested Dictionary count 0, the Label keeps its text. The RecordRef
//     element is CLOSED by the ClearAll: before it the cell reads open (table 83218, filter 'Code: K*' set on the element), after it GetFilters
//     raises (the cell reads closed) and Number() returns 0, in the store and in the node, after the end-of-test ClearAll, the same-test one
//     and the one inside the session. (Number() alone cannot tell open from closed, as it does not raise; the cell calls GetFilters.)
//   - Myself and the back link still point at the same instances: a write through the test's variable shows through the session's
//     handle and the back. This also holds after the ClearAll inside the session (that ClearAll resets the session's own Integer).
//   Test order: NextTestReads reads the tree that the test before it (ClearAllAtEnd) left: ClearAllAtEnd must run
//   first, in declaration order, in the same codeunit run. It cannot be self-contained, because the fact is "the NEXT test reads". The
//   other cells call Setup() themselves and stand alone.
//   Not measured: the kinds, owners and depths listed under "Not measured" in ClearSharedCodeunitSaleTree.al (a runner must refuse those);
//   in this file also every kind this tree does not hold.
// BC versions: 27, 28, 29

codeunit 83220 "CSB K Node"
{
    var
        Rec: Record "CSB Rec";
        V: Variant;
        J: JsonObject;
        A: JsonArray;
        Nested: Dictionary of [Integer, Dictionary of [Text, Text]];
        Refs: array[3] of RecordRef;
        Lbl: Label 'kept label';
        N: Integer;
        RefFilters: Text;
        Back: Codeunit "CSB K Store";

    procedure Init(StoreIn: Codeunit "CSB K Store")
    begin
        Back := StoreIn;
    end;

    procedure DirtyKinds()
    var
        Inner: Dictionary of [Text, Text];
    begin
        N := 2;
        Rec.Code := 'K1';
        Rec.SetFilter(Code, 'K*');
        V := 'vv';
        if not J.Contains('k') then
            J.Add('k', 1);
        if A.Count() = 0 then
            A.Add(1);
        Inner.Set('a', 'b');
        Nested.Set(1, Inner);
        Refs[1].Close();
        Refs[1].Open(Database::"CSB Rec");
        Refs[1].Field(Rec.FieldNo(Code)).SetFilter('K*');
    end;

    [TryFunction]
    local procedure TryRefFilters()
    begin
        RefFilters := Refs[1].GetFilters();
    end;

    // GetFilters raises on a closed RecordRef ("The record is not open."); Number() does not (it returns 0), so Number() alone cannot tell.
    local procedure RefOpen(): Text
    begin
        RefFilters := '';
        if TryRefFilters() then
            exit(StrSubstNo('open %1 [%2]', Refs[1].Number(), RefFilters));
        exit(StrSubstNo('closed %1', Refs[1].Number()));
    end;

    procedure KindsState(): Text
    begin
        exit(StrSubstNo('K[%1|%2|%3|%4|%5|%6|%7|%8|%9]', N, Rec.Code, Rec.GetFilter(Code), Format(V), J.Keys().Count(), A.Count(), Nested.Count(), RefOpen(), Lbl));
    end;

    procedure Dirty()
    begin
        DirtyKinds();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Node[%1|back %2]', KindsState(), Back.GetN()));
    end;
}

codeunit 83221 "CSB K Store"
{
    var
        Rec: Record "CSB Rec";
        V: Variant;
        J: JsonObject;
        A: JsonArray;
        Nested: Dictionary of [Integer, Dictionary of [Text, Text]];
        Refs: array[3] of RecordRef;
        Lbl: Label 'kept label';
        N: Integer;
        RefFilters: Text;
        Myself: Codeunit "CSB K Store";
        Node: Codeunit "CSB K Node";

    procedure Init(ThisIn: Codeunit "CSB K Store")
    begin
        Myself := ThisIn;
        Node.Init(ThisIn);
    end;

    procedure SetN(V2: Integer)
    begin
        N := V2;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure DirtyKinds()
    var
        Inner: Dictionary of [Text, Text];
    begin
        N := 1;
        Rec.Code := 'K1';
        Rec.SetFilter(Code, 'K*');
        V := 'vv';
        if not J.Contains('k') then
            J.Add('k', 1);
        if A.Count() = 0 then
            A.Add(1);
        Inner.Set('a', 'b');
        Nested.Set(1, Inner);
        Refs[1].Close();
        Refs[1].Open(Database::"CSB Rec");
        Refs[1].Field(Rec.FieldNo(Code)).SetFilter('K*');
    end;

    [TryFunction]
    local procedure TryRefFilters()
    begin
        RefFilters := Refs[1].GetFilters();
    end;

    // GetFilters raises on a closed RecordRef ("The record is not open."); Number() does not (it returns 0), so Number() alone cannot tell.
    local procedure RefOpen(): Text
    begin
        RefFilters := '';
        if TryRefFilters() then
            exit(StrSubstNo('open %1 [%2]', Refs[1].Number(), RefFilters));
        exit(StrSubstNo('closed %1', Refs[1].Number()));
    end;

    procedure KindsState(): Text
    begin
        exit(StrSubstNo('K[%1|%2|%3|%4|%5|%6|%7|%8|%9]', N, Rec.Code, Rec.GetFilter(Code), Format(V), J.Keys().Count(), A.Count(), Nested.Count(), RefOpen(), Lbl));
    end;

    procedure Dirty()
    begin
        DirtyKinds();
        Node.Dirty();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('Store[%1|myself %2|%3]', KindsState(), Myself.GetN(), Node.State()));
    end;
}

codeunit 83222 "CSB K Sess"
{
    SingleInstance = true;

    var
        Store: Codeunit "CSB K Store";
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

    procedure GetStore(var StoreOut: Codeunit "CSB K Store")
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

codeunit 83223 "CSB K Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Sess: Codeunit "CSB K Sess";
        S: Codeunit "CSB K Store";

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
        Observer.Expect('dirty store', 'Store[K[1|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|myself 1|Node[K[2|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|back 1]]');
        Observer.Expect('dirty sess', 'Sess[6|Store[K[1|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|myself 1|Node[K[2|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|back 1]]]');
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
        Observer.Expect('next test store', 'Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]');
        Observer.Expect('next test sess', 'Sess[6|Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]]');
        Observer.Expect('next test cross to sess', '77');
        Observer.Expect('next test cross to test', '78');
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
        Observer.Expect('construct pre store', 'Store[K[1|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|myself 1|Node[K[2|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|back 1]]');
        Observer.Expect('construct pre sess', 'Sess[6|Store[K[1|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|myself 1|Node[K[2|K1|K*|vv|1|1|1|open 83218 [Code: K*]|kept label]|back 1]]]');
        Observer.Expect('construct post store', 'Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]');
        Observer.Expect('construct post sess', 'Sess[0|Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]]');
        Observer.Expect('after construct store', 'Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]');
        Observer.Expect('after construct sess', 'Sess[0|Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]]');
        Observer.Expect('after construct cross to sess', '77');
        Observer.Expect('after construct cross to test', '78');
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
        Observer.Expect('after clearall store', 'Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]');
        Observer.Expect('after clearall sess', 'Sess[6|Store[K[0||||0|0|0|closed 0|kept label]|myself 0|Node[K[0||||0|0|0|closed 0|kept label]|back 0]]]');
        Observer.Expect('after clearall cross to sess', '77');
        Observer.Expect('after clearall cross to test', '78');
        Observer.Verify();
    end;
}

