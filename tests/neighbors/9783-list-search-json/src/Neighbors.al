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
        V.ReadFrom('1E+2');
        L.Add(V);
        Check(Format(L.IndexOf(V)), '1');
    end;

    [Test]
    procedure Value_CallStackTexts_StillRefused()
    var
        L: List of [JsonValue];
        V: JsonValue;
        V2: JsonValue;
    begin
        V.SetValue(StackOfFirst());
        L.Add(V);
        V2.SetValue(StackOfSecond());
        Check(Format(L.IndexOf(V2)), '0');
    end;

    local procedure StackOfFirst(): Text
    begin
        if Codeunit.Run(Codeunit::"NLJ Failing One") then;
        exit(GetLastErrorCallStack());
    end;

    local procedure StackOfSecond(): Text
    begin
        if Codeunit.Run(Codeunit::"NLJ Failing Two") then;
        exit(GetLastErrorCallStack());
    end;
}

codeunit 50484 "NLJ Failing One"
{
    trigger OnRun()
    begin
        Error('one');
    end;
}

codeunit 50485 "NLJ Failing Two"
{
    trigger OnRun()
    begin
        Error('two');
    end;
}
