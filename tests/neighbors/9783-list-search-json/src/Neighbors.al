// One fact flipped per test from a cell of corpus PR 1742. A pair the probe did not measure keeps main's refusal; a
// search through another reader of the list (Dictionary.Values) reaches the same comparison.
codeunit 50483 "NLJ Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Object_DecimalValues_Unmeasured()
    var
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 1.5);
        L.Add(O);
        O2.Add('a', 1.5);
        Check(Format(L.IndexOf(O2)), '1');
    end;

    [Test]
    procedure Object_BooleanValues_Unmeasured()
    var
        L: List of [JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', true);
        L.Add(O);
        O2.Add('a', true);
        Check(Format(L.Contains(O2)), 'Yes');
    end;

    [Test]
    procedure Array_StoredLongerThanSearched_Unmeasured()
    var
        L: List of [JsonArray];
        A: JsonArray;
        A2: JsonArray;
    begin
        A.Add(1);
        A.Add(2);
        L.Add(A);
        A2.Add(1);
        Check(Format(L.IndexOf(A2)), '0');
    end;

    // Review of PR 9804 round 3: the cells measure an object token stored against an array token searched, not this order.
    [Test]
    procedure Token_ArrayStoredObjectSearched_Unmeasured()
    var
        L: List of [JsonToken];
        A: JsonArray;
        O: JsonObject;
    begin
        A.Add(1);
        L.Add(A.AsToken());
        O.Add('a', 1);
        Check(Format(L.IndexOf(O.AsToken())), '0');
    end;

    // Review of PR 9804 round 3: the shorter array holds an object; the cells hold integer numbers or nothing.
    [Test]
    procedure Array_ShorterHoldsObject_Unmeasured()
    var
        L: List of [JsonArray];
        A: JsonArray;
        A2: JsonArray;
        O: JsonObject;
    begin
        O.Add('a', 1);
        A.Add(O);
        L.Add(A);
        A2.Add(O);
        A2.Add(O);
        Check(Format(L.IndexOf(A2)), '0');
    end;

    // Review of PR 9804 round 3: a number read from text against null; the cell (:653) has an added number.
    [Test]
    procedure Value_ReadNumberAgainstNull_Unmeasured()
    var
        L: List of [JsonValue];
        V: JsonValue;
        V2: JsonValue;
    begin
        V.ReadFrom('1');
        L.Add(V);
        V2.SetValueToNull();
        Check(Format(L.IndexOf(V2)), '0');
    end;

    [Test]
    procedure Token_OfDecimal_Unmeasured()
    var
        L: List of [JsonToken];
        V: JsonValue;
        V2: JsonValue;
    begin
        V.SetValue(1.5);
        L.Add(V.AsToken());
        V2.SetValue(1.5);
        Check(Format(L.IndexOf(V2.AsToken())), '1');
    end;

    [Test]
    procedure Value_TextStoredAgainstInteger_Unmeasured()
    var
        L: List of [JsonValue];
        V: JsonValue;
        V2: JsonValue;
    begin
        V.SetValue('1');
        L.Add(V);
        V2.SetValue(1);
        Check(Format(L.IndexOf(V2)), '0');
    end;

    [Test]
    procedure Object_TextValues_ThroughDictionaryValues()
    var
        D: Dictionary of [Integer, JsonObject];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 'x');
        D.Add(1, O);
        O2.Add('a', 'x');
        Check(Format(D.Values().Contains(O2)), 'Yes');
    end;

    [Test]
    procedure DictionaryKey_JsonObject_StillRefused()
    var
        D: Dictionary of [JsonObject, Integer];
        O: JsonObject;
        O2: JsonObject;
    begin
        O.Add('a', 'x');
        D.Add(O, 1);
        O2.Add('a', 'x');
        Check(Format(D.ContainsKey(O2)), 'Yes');
    end;

    // Review of train 9884 (Copilot comments 2-4): the text lists these shapes as refused; BC's answer is not measured.
    [Test]
    procedure Token_NeverAssigned_StillRefused()
    var
        L: List of [JsonToken];
        T: JsonToken;
    begin
        L.Add(T);
        Check(Format(L.Contains(T)), 'Yes');
    end;

    // Review of PR 9804 round 2: a method on a never-assigned token gives it a null; no cell measures that token.
    [Test]
    procedure Token_NeverAssignedTouchedBeforeAdd_StillRefused()
    var
        L: List of [JsonToken];
        T: JsonToken;
    begin
        if T.IsValue() then;
        L.Add(T);
        Check(Format(L.Contains(T)), 'Yes');
    end;

    [Test]
    procedure Token_NeverAssignedTouchedAfterAdd_StillRefused()
    var
        L: List of [JsonToken];
        T: JsonToken;
    begin
        L.Add(T);
        if T.IsObject() then;
        Check(Format(L.Contains(T)), 'Yes');
    end;

    [Test]
    procedure Token_NeverAssignedTouchedAgainstNullToken_StillRefused()
    var
        L: List of [JsonToken];
        N: JsonToken;
        T: JsonToken;
    begin
        N.ReadFrom('null');
        L.Add(N);
        if T.IsValue() then;
        Check(Format(L.IndexOf(T)), '1');
    end;

    // Review of PR 9804 round 3: AsValue of a never-assigned token hands out the token's handle, null and mark included.
    [Test]
    procedure Value_AsValueOfUnassignedToken_SameHandle_StillRefused()
    var
        L: List of [JsonValue];
        T: JsonToken;
        V: JsonValue;
    begin
        V := T.AsValue();
        L.Add(V);
        Check(Format(L.Contains(V)), 'Yes');
    end;

    [Test]
    procedure Value_AsValueOfUnassignedToken_AgainstReadNull_StillRefused()
    var
        L: List of [JsonValue];
        N: JsonValue;
        T: JsonToken;
    begin
        N.ReadFrom('null');
        L.Add(N);
        Check(Format(L.IndexOf(T.AsValue())), '1');
    end;

    [Test]
    procedure Value_AsValueOfUnassignedToken_TwoCalls_StillRefused()
    var
        L: List of [JsonValue];
        T: JsonToken;
    begin
        L.Add(T.AsValue());
        Check(Format(L.Contains(T.AsValue())), 'Yes');
    end;

    // Review of PR 9804 round 4: a copy (Clone, Add into an object or array) of a never-assigned token keeps its mark.
    [Test]
    procedure Token_CloneOfUnassignedToken_TwoClones_StillRefused()
    var
        L: List of [JsonToken];
        T: JsonToken;
    begin
        L.Add(T.Clone());
        Check(Format(L.Contains(T.Clone())), 'Yes');
    end;

    [Test]
    procedure Token_CloneOfUnassignedToken_AgainstReadNull_StillRefused()
    var
        L: List of [JsonToken];
        N: JsonToken;
        T: JsonToken;
    begin
        N.ReadFrom('null');
        L.Add(N);
        Check(Format(L.IndexOf(T.Clone())), '1');
    end;

    [Test]
    procedure Value_AsValueOfCloneOfUnassignedToken_StillRefused()
    var
        L: List of [JsonValue];
        N: JsonValue;
        T: JsonToken;
    begin
        N.ReadFrom('null');
        L.Add(N);
        Check(Format(L.IndexOf(T.Clone().AsValue())), '1');
    end;

    [Test]
    procedure Object_HoldsUnassignedToken_AgainstReadNull_StillRefused()
    var
        L: List of [JsonObject];
        O1: JsonObject;
        O2: JsonObject;
        T: JsonToken;
    begin
        O1.Add('k', T);
        O2.ReadFrom('{"k":null}');
        L.Add(O2);
        Check(Format(L.Contains(O1)), 'Yes');
    end;

    [Test]
    procedure Array_HoldsUnassignedToken_AgainstReadNull_StillRefused()
    var
        L: List of [JsonArray];
        A1: JsonArray;
        A2: JsonArray;
        T: JsonToken;
    begin
        A1.Add(T);
        A2.ReadFrom('[null]');
        L.Add(A2);
        Check(Format(L.Contains(A1)), 'Yes');
    end;

    [Test]
    procedure Value_UndefinedSameHandle_StillRefused()
    var
        L: List of [JsonValue];
        V: JsonValue;
    begin
        V.SetValueToUndefined();
        L.Add(V);
        Check(Format(L.IndexOf(V)), '1');
    end;

    [Test]
    procedure Value_InfiniteSameHandle_StillRefused()
    var
        L: List of [JsonValue];
        V: JsonValue;
    begin
        V.ReadFrom('1e400');
        L.Add(V);
        Check(Format(L.IndexOf(V)), '1');
    end;

    [Test]
    procedure Value_ExponentNumberSameHandle_StillRefused()
    var
        L: List of [JsonValue];
        V: JsonValue;
    begin
        V.ReadFrom('1E+20');
        L.Add(V);
        Check(Format(L.IndexOf(V)), '1');
    end;
}
