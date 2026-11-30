// The cells of corpus PR 1742 (collections/ListSearchJson.al), one test per probe test, with the values BC gave. Head
// serves them through the assumption entry list-search-json; main refused every JSON list search with an element.

codeunit 50480 "NLJ Probe Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GotInt: Integer;
        GotBool: Boolean;

    local procedure Show(Ok: Boolean; Value: Text): Text
    var
        Result: Text;
    begin
        if Ok then
            exit(Value);
        Result := 'ERR ' + GetLastErrorText() + ' | ' + GetLastErrorCode();
        ClearLastError();
        exit(Result);
    end;

    [TryFunction]
    local procedure TryIndexOf(var L: List of [JsonObject]; O: JsonObject)
    begin
        GotInt := L.IndexOf(O);
    end;

    [TryFunction]
    local procedure TryLastIndexOf(var L: List of [JsonObject]; O: JsonObject)
    begin
        GotInt := L.LastIndexOf(O);
    end;

    [TryFunction]
    local procedure TryContains(var L: List of [JsonObject]; O: JsonObject)
    begin
        GotBool := L.Contains(O);
    end;

    [TryFunction]
    local procedure TryRemove(var L: List of [JsonObject]; O: JsonObject)
    begin
        GotBool := L.Remove(O);
    end;

    local procedure IndexOf(var L: List of [JsonObject]; O: JsonObject): Text
    begin
        exit(Show(TryIndexOf(L, O), Format(GotInt)));
    end;

    local procedure LastIndexOf(var L: List of [JsonObject]; O: JsonObject): Text
    begin
        exit(Show(TryLastIndexOf(L, O), Format(GotInt)));
    end;

    local procedure Contains(var L: List of [JsonObject]; O: JsonObject): Text
    begin
        exit(Show(TryContains(L, O), Format(GotBool)));
    end;

    local procedure Remove(var L: List of [JsonObject]; O: JsonObject): Text
    begin
        exit(Show(TryRemove(L, O), Format(GotBool)));
    end;

    local procedure Text(O: JsonObject): Text
    var
        Result: Text;
    begin
        O.WriteTo(Result);
        exit(Result);
    end;

    local procedure Search(var Observer: Codeunit "NLJ Observer"; var L: List of [JsonObject]; O: JsonObject)
    begin
        Observer.Observe('IndexOf', IndexOf(L, O));
        Observer.Observe('Contains', Contains(L, O));
        Observer.Observe('LastIndexOf', LastIndexOf(L, O));
        Observer.Observe('Remove', Remove(L, O));
        Observer.Observe('Count after Remove', Format(L.Count()));
    end;

    // C1: the same object (one handle) that was added.
    [Test]
    procedure JsonObject_SameHandle_Found()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        Search(Observer, L, O);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C2: the reported loop. Each round clears O, adds two keys and adds O to the list only when IndexOf returns 0.
    [Test]
    procedure JsonObject_AddIfMissingLoop_Count()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        Round: Integer;
        Idx: Integer;
    begin
        for Round := 1 to 3 do begin
            Clear(O);
            if Round = 3 then
                O.Add('a', 'y')
            else
                O.Add('a', 'x');
            O.Add('b', '1');
            Idx := L.IndexOf(O);
            Observer.Observe('round ' + Format(Round) + ' IndexOf', Format(Idx));
            if Idx = 0 then
                L.Add(O);
            Observer.Observe('round ' + Format(Round) + ' Count', Format(L.Count()));
        end;
        Observer.Observe('item 1', Text(L.Get(1)));
        Observer.Observe('item last', Text(L.Get(L.Count())));
        Observer.Expect('round 1 IndexOf', '0');
        Observer.Expect('round 1 Count', '1');
        Observer.Expect('round 2 IndexOf', '1');
        Observer.Expect('round 2 Count', '1');
        Observer.Expect('round 3 IndexOf', '0');
        Observer.Expect('round 3 Count', '2');
        Observer.Expect('item 1', '{"a":"x","b":"1"}');
        Observer.Expect('item last', '{"a":"y","b":"1"}');
        Observer.Verify();
    end;

    // C3: a separate object with the same content.
    [Test]
    procedure JsonObject_EqualContentOtherObject_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        O2.Add('a', 1);
        Search(Observer, L, O2);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C4: an assignment copy of the added object.
    [Test]
    procedure JsonObject_AssignedCopy_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        O2 := O;
        Search(Observer, L, O2);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C5: a Clone of the added object.
    [Test]
    procedure JsonObject_Clone_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        O2 := O.Clone().AsObject();
        Search(Observer, L, O2);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C6: the object gets another key after Add.
    [Test]
    procedure JsonObject_ChangedAfterAdd_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        O.Add('z', 2);
        Observer.Observe('item has z', Format(L.Get(1).Contains('z')));
        Observer.Observe('item', Text(L.Get(1)));
        Search(Observer, L, O);
        Observer.Expect('item has z', 'Yes');
        Observer.Expect('item', '{"a":1,"z":2}');
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C7: Clear of the variable after Add.
    [Test]
    procedure JsonObject_ClearedAfterAdd_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        Clear(O);
        Observer.Observe('item has a', Format(L.Get(1).Contains('a')));
        Observer.Observe('item', Text(L.Get(1)));
        Observer.Observe('O', Text(O));
        Search(Observer, L, O);
        Observer.Expect('item has a', 'Yes');
        Observer.Expect('item', '{"a":1}');
        Observer.Expect('O', '{}');
        Observer.Expect('IndexOf', '0');
        Observer.Expect('Contains', 'No');
        Observer.Expect('LastIndexOf', '0');
        Observer.Expect('Remove', 'No');
        Observer.Expect('Count after Remove', '1');
        Observer.Verify();
    end;

    // C8: two objects that were never filled.
    [Test]
    procedure JsonObject_TwoEmpty_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        L.Add(O);
        Search(Observer, L, O2);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C8 twin: the same object that was never filled.
    [Test]
    procedure JsonObject_EmptySameHandle_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
    begin
        L.Add(O);
        Search(Observer, L, O);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C9: the same keys and values, added in another order.
    [Test]
    procedure JsonObject_KeysOtherOrder_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 1);
        O.Add('b', 2);
        L.Add(O);
        O2.Add('b', 2);
        O2.Add('a', 1);
        Search(Observer, L, O2);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C9 twin: the same keys and values in the same order.
    [Test]
    procedure JsonObject_KeysSameOrder_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 1);
        O.Add('b', 2);
        L.Add(O);
        O2.Add('a', 1);
        O2.Add('b', 2);
        Search(Observer, L, O2);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // C10: the same object added twice.
    [Test]
    procedure JsonObject_AddedTwice_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        L.Add(O);
        Observer.Observe('IndexOf', IndexOf(L, O));
        Observer.Observe('LastIndexOf', LastIndexOf(L, O));
        Observer.Observe('Remove', Remove(L, O));
        Observer.Observe('Count after Remove', Format(L.Count()));
        Observer.Observe('IndexOf after Remove', IndexOf(L, O));
        Observer.Expect('IndexOf', '1');
        Observer.Expect('LastIndexOf', '2');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '1');
        Observer.Expect('IndexOf after Remove', '1');
        Observer.Verify();
    end;

    // C11: the object read back from a JsonArray and through its JsonToken.
    [Test]
    procedure JsonObject_ReadBackFromArrayAndToken_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        A: JsonArray;
        T: JsonToken;
        T2: JsonToken;
    begin
        O.Add('a', 1);
        L.Add(O);
        A.Add(O);
        A.Get(0, T);
        Observer.Observe('from array IndexOf', IndexOf(L, T.AsObject()));
        Observer.Observe('from array Contains', Contains(L, T.AsObject()));
        T2 := O.AsToken();
        Observer.Observe('from token IndexOf', IndexOf(L, T2.AsObject()));
        Observer.Observe('from token Contains', Contains(L, T2.AsObject()));
        Observer.Observe('Count', Format(L.Count()));
        Observer.Expect('from array IndexOf', '1');
        Observer.Expect('from array Contains', 'Yes');
        Observer.Expect('from token IndexOf', '1');
        Observer.Expect('from token Contains', 'Yes');
        Observer.Expect('Count', '1');
        Observer.Verify();
    end;

    // C11 twin: the item read back from the list itself (Get).
    [Test]
    procedure JsonObject_ReadBackFromList_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 1);
        L.Add(O);
        O2 := L.Get(1);
        Search(Observer, L, O2);
        Observer.Expect('IndexOf', '1');
        Observer.Expect('Contains', 'Yes');
        Observer.Expect('LastIndexOf', '1');
        Observer.Expect('Remove', 'Yes');
        Observer.Expect('Count after Remove', '0');
        Observer.Verify();
    end;

    // One search per pair: the list holds the first object, IndexOf searches the second (content close to, but not equal to, the first;
    // or equal nested content).
    local procedure Pair(A: JsonObject; B: JsonObject): Text
    var
        L: List of [JsonObject];
    begin
        L.Add(A);
        exit(IndexOf(L, B));
    end;

    local procedure Obj(Json: Text): JsonObject
    var
        O: JsonObject;
    begin
        O.ReadFrom(Json);
        exit(O);
    end;

    // content that differs in a value, a type, a key, a key case, or by an extra key.
    [Test]
    procedure JsonObject_ContentDiffers_IndexOf()
    var
        Observer: Codeunit "NLJ Observer";
        A: JsonObject;
        B: JsonObject;
        V: JsonValue;
    begin
        Observer.Observe('1 vs 2', Pair(Obj('{"a":1}'), Obj('{"a":2}')));
        Observer.Observe('1 vs "1"', Pair(Obj('{"a":1}'), Obj('{"a":"1"}')));
        Observer.Observe('1 vs 1.0', Pair(Obj('{"a":1}'), Obj('{"a":1.0}')));
        Observer.Observe('true vs "true"', Pair(Obj('{"a":true}'), Obj('{"a":"true"}')));
        Observer.Observe('"x" vs "X"', Pair(Obj('{"a":"x"}'), Obj('{"a":"X"}')));
        Observer.Observe('key a vs A', Pair(Obj('{"a":1}'), Obj('{"A":1}')));
        Observer.Observe('subset in list', Pair(Obj('{"a":1}'), Obj('{"a":1,"b":2}')));
        Observer.Observe('superset in list', Pair(Obj('{"a":1,"b":2}'), Obj('{"a":1}')));
        Observer.Observe('null vs null', Pair(Obj('{"a":null}'), Obj('{"a":null}')));
        Observer.Observe('null vs missing', Pair(Obj('{"a":null}'), Obj('{}')));
        Observer.Observe('nested equal', Pair(Obj('{"n":{"x":1,"y":[1,2]}}'), Obj('{"n":{"y":[1,2],"x":1}}')));
        Observer.Observe('nested array order', Pair(Obj('{"n":[1,2]}'), Obj('{"n":[2,1]}')));
        Observer.Observe('read vs built', Pair(Obj('{"a":1,"b":"x"}'), BuiltAB()));
        A.Add('a', 1);
        V.SetValue(1.0);
        B.Add('a', V);
        Observer.Observe('Add 1 vs Add 1.0', Pair(A, B));
        Clear(A);
        Clear(B);
        A.Add('a', 'x');
        B.Add('a', 'x ');
        Observer.Observe('"x" vs "x "', Pair(A, B));
        Observer.Expect('1 vs 2', '0');
        Observer.Expect('1 vs "1"', '0');
        Observer.Expect('1 vs 1.0', '0');
        Observer.Expect('true vs "true"', '0');
        Observer.Expect('"x" vs "X"', '0');
        Observer.Expect('key a vs A', '0');
        Observer.Expect('subset in list', '0');
        Observer.Expect('superset in list', '0');
        Observer.Expect('null vs null', '1');
        Observer.Expect('null vs missing', '0');
        Observer.Expect('nested equal', '1');
        Observer.Expect('nested array order', '0');
        Observer.Expect('read vs built', '1');
        Observer.Expect('Add 1 vs Add 1.0', '0');
        Observer.Expect('"x" vs "x "', '0');
        Observer.Verify();
    end;

    local procedure BuiltAB(): JsonObject
    var
        O: JsonObject;
    begin
        O.Add('a', 1);
        O.Add('b', 'x');
        exit(O);
    end;
}

codeunit 50481 "NLJ Probe Type Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // the same JsonArray and a separate JsonArray with the same content.
    [Test]
    procedure JsonArray_SameAndEqual_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonArray];
        A: JsonArray;
        A2: JsonArray;
    begin
        A.Add(1);
        L.Add(A);
        A2.Add(1);
        Observer.Observe('same IndexOf', Format(L.IndexOf(A)));
        Observer.Observe('same Contains', Format(L.Contains(A)));
        Observer.Observe('same LastIndexOf', Format(L.LastIndexOf(A)));
        Observer.Observe('equal IndexOf', Format(L.IndexOf(A2)));
        Observer.Observe('equal Contains', Format(L.Contains(A2)));
        Observer.Observe('equal LastIndexOf', Format(L.LastIndexOf(A2)));
        Observer.Observe('equal Remove', Format(L.Remove(A2)));
        Observer.Observe('Count after equal Remove', Format(L.Count()));
        Observer.Observe('same Remove', Format(L.Remove(A)));
        Observer.Observe('Count after same Remove', Format(L.Count()));
        Observer.Expect('same IndexOf', '1');
        Observer.Expect('same Contains', 'Yes');
        Observer.Expect('same LastIndexOf', '1');
        Observer.Expect('equal IndexOf', '1');
        Observer.Expect('equal Contains', 'Yes');
        Observer.Expect('equal LastIndexOf', '1');
        Observer.Expect('equal Remove', 'Yes');
        Observer.Expect('Count after equal Remove', '0');
        Observer.Expect('same Remove', 'No');
        Observer.Expect('Count after same Remove', '0');
        Observer.Verify();
    end;

    // the same JsonValue and a separate JsonValue with the same value.
    [Test]
    procedure JsonValue_SameAndEqual_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonValue];
        V: JsonValue;
        V2: JsonValue;
    begin
        V.SetValue(1);
        L.Add(V);
        V2.SetValue(1);
        Observer.Observe('same IndexOf', Format(L.IndexOf(V)));
        Observer.Observe('same Contains', Format(L.Contains(V)));
        Observer.Observe('same LastIndexOf', Format(L.LastIndexOf(V)));
        Observer.Observe('equal IndexOf', Format(L.IndexOf(V2)));
        Observer.Observe('equal Contains', Format(L.Contains(V2)));
        Observer.Observe('equal LastIndexOf', Format(L.LastIndexOf(V2)));
        Observer.Observe('equal Remove', Format(L.Remove(V2)));
        Observer.Observe('Count after equal Remove', Format(L.Count()));
        Observer.Observe('same Remove', Format(L.Remove(V)));
        Observer.Observe('Count after same Remove', Format(L.Count()));
        Observer.Expect('same IndexOf', '1');
        Observer.Expect('same Contains', 'Yes');
        Observer.Expect('same LastIndexOf', '1');
        Observer.Expect('equal IndexOf', '1');
        Observer.Expect('equal Contains', 'Yes');
        Observer.Expect('equal LastIndexOf', '1');
        Observer.Expect('equal Remove', 'Yes');
        Observer.Expect('Count after equal Remove', '0');
        Observer.Expect('same Remove', 'No');
        Observer.Expect('Count after same Remove', '0');
        Observer.Verify();
    end;

    // the same JsonToken and a separate JsonToken of an object with the same content.
    [Test]
    procedure JsonToken_SameAndEqual_Search()
    var
        Observer: Codeunit "NLJ Observer";
        L: List of [JsonToken];
        O: JsonObject;
        O2: JsonObject;
        T: JsonToken;
        T2: JsonToken;
    begin
        O.Add('a', 1);
        T := O.AsToken();
        L.Add(T);
        O2.Add('a', 1);
        T2 := O2.AsToken();
        Observer.Observe('same IndexOf', Format(L.IndexOf(T)));
        Observer.Observe('same Contains', Format(L.Contains(T)));
        Observer.Observe('same LastIndexOf', Format(L.LastIndexOf(T)));
        Observer.Observe('object token IndexOf', Format(L.IndexOf(O.AsToken())));
        Observer.Observe('equal IndexOf', Format(L.IndexOf(T2)));
        Observer.Observe('equal Contains', Format(L.Contains(T2)));
        Observer.Observe('equal LastIndexOf', Format(L.LastIndexOf(T2)));
        Observer.Observe('equal Remove', Format(L.Remove(T2)));
        Observer.Observe('Count after equal Remove', Format(L.Count()));
        Observer.Observe('same Remove', Format(L.Remove(T)));
        Observer.Observe('Count after same Remove', Format(L.Count()));
        Observer.Expect('same IndexOf', '1');
        Observer.Expect('same Contains', 'Yes');
        Observer.Expect('same LastIndexOf', '1');
        Observer.Expect('object token IndexOf', '1');
        Observer.Expect('equal IndexOf', '1');
        Observer.Expect('equal Contains', 'Yes');
        Observer.Expect('equal LastIndexOf', '1');
        Observer.Expect('equal Remove', 'Yes');
        Observer.Expect('Count after equal Remove', '0');
        Observer.Expect('same Remove', 'No');
        Observer.Expect('Count after same Remove', '0');
        Observer.Verify();
    end;
    // content close to, but not equal to, the item: JsonArray element order, JsonValue type and number form.
    [Test]
    procedure JsonArrayValue_ContentDiffers_IndexOf()
    var
        Observer: Codeunit "NLJ Observer";
        LA: List of [JsonArray];
        LV: List of [JsonValue];
        A: JsonArray;
        A2: JsonArray;
        V: JsonValue;
        V2: JsonValue;
    begin
        A.Add(1);
        A.Add(2);
        LA.Add(A);
        A2.Add(2);
        A2.Add(1);
        Observer.Observe('array [1,2] vs [2,1]', Format(LA.IndexOf(A2)));
        V.SetValue(1);
        LV.Add(V);
        V2.SetValue('1');
        Observer.Observe('value 1 vs "1"', Format(LV.IndexOf(V2)));
        V2.SetValue(1.0);
        Observer.Observe('value 1 vs 1.0', Format(LV.IndexOf(V2)));
        V2.SetValue(2);
        Observer.Observe('value 1 vs 2', Format(LV.IndexOf(V2)));
        V2.SetValueToNull();
        Observer.Observe('value 1 vs null', Format(LV.IndexOf(V2)));
        Observer.Expect('array [1,2] vs [2,1]', '0');
        Observer.Expect('value 1 vs "1"', '0');
        Observer.Expect('value 1 vs 1.0', '0');
        Observer.Expect('value 1 vs 2', '0');
        Observer.Expect('value 1 vs null', '0');
        Observer.Verify();
    end;
}
