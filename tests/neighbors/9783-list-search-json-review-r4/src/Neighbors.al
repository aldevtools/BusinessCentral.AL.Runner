// A child no cell of corpus PR 1742 measures, inside the searched object or array, keeps main's refusal also where the
// answer would not need to look at that child: the same container, another key set, a token of another kind.
codeunit 50500 "NLJ Review Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    // Control: runs on main and head, so the app is compared (every other test here is refused on both).
    [Test]
    procedure Control_ObjectReadFromHasKey_Runs()
    var
        O: JsonObject;
    begin
        O.ReadFrom('{"a":1}');
        Check(Format(O.Contains('a')), 'Yes');
    end;

    [Test]
    procedure Object_HoldsUnassignedToken_SameContainer_StillRefused()
    var
        L: List of [JsonObject];
        O: JsonObject;
        T: JsonToken;
    begin
        O.Add('k', T);
        L.Add(O);
        Check(Format(L.Contains(O)), 'Yes');
    end;

    [Test]
    procedure Object_NestedUnassignedToken_SameContainer_StillRefused()
    var
        L: List of [JsonObject];
        O: JsonObject;
        Inner: JsonObject;
        T: JsonToken;
    begin
        Inner.Add('k', T);
        O.Add('n', Inner);
        L.Add(O);
        Check(Format(L.IndexOf(O)), '1');
    end;

    [Test]
    procedure Array_HoldsUnassignedToken_SameContainer_StillRefused()
    var
        L: List of [JsonArray];
        A: JsonArray;
        T: JsonToken;
    begin
        A.Add(T);
        L.Add(A);
        Check(Format(L.Contains(A)), 'Yes');
    end;

    [Test]
    procedure Object_HoldsUnassignedToken_MoreKeysStored_StillRefused()
    var
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
        T: JsonToken;
    begin
        O.Add('k', T);
        O2.ReadFrom('{"a":1,"b":2}');
        L.Add(O2);
        Check(Format(L.Contains(O)), 'No');
    end;

    [Test]
    procedure Object_HoldsUnassignedToken_OtherKeyStored_StillRefused()
    var
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
        T: JsonToken;
    begin
        O.Add('k', T);
        O2.ReadFrom('{"a":1}');
        L.Add(O);
        Check(Format(L.IndexOf(O2)), '0');
    end;

    [Test]
    procedure Object_HoldsUnassignedToken_EmptyStored_StillRefused()
    var
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
        T: JsonToken;
    begin
        O.Add('k', T);
        O2.ReadFrom('{}');
        L.Add(O2);
        Check(Format(L.Contains(O)), 'No');
    end;

    [Test]
    procedure Token_ObjectHoldsUnassignedToken_AgainstArray_StillRefused()
    var
        L: List of [JsonToken];
        O: JsonObject;
        A: JsonArray;
        T: JsonToken;
    begin
        O.Add('k', T);
        L.Add(O.AsToken());
        A.ReadFrom('[1]');
        Check(Format(L.Contains(A.AsToken())), 'No');
    end;

    [Test]
    procedure Token_ArrayHoldsUnassignedToken_AgainstNull_StillRefused()
    var
        L: List of [JsonToken];
        A: JsonArray;
        N: JsonToken;
        T: JsonToken;
    begin
        A.Add(T);
        L.Add(A.AsToken());
        N.ReadFrom('null');
        Check(Format(L.Contains(N)), 'No');
    end;

    [Test]
    procedure Token_NumberAgainstArrayHoldingUnassignedToken_StillRefused()
    var
        L: List of [JsonToken];
        A: JsonArray;
        Num: JsonToken;
        T: JsonToken;
    begin
        A.Add(T);
        Num.ReadFrom('1');
        L.Add(Num);
        Check(Format(L.Contains(A.AsToken())), 'No');
    end;

    [Test]
    procedure Object_ExponentNumberChild_SameContainer_StillRefused()
    var
        L: List of [JsonObject];
        O: JsonObject;
    begin
        O.ReadFrom('{"a":1E+20}');
        L.Add(O);
        Check(Format(L.Contains(O)), 'Yes');
    end;

    [Test]
    procedure Object_ExponentNumberChild_OtherKeySet_StillRefused()
    var
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.ReadFrom('{"a":1E+20}');
        O2.ReadFrom('{"b":1}');
        L.Add(O);
        Check(Format(L.Contains(O2)), 'No');
    end;
}
