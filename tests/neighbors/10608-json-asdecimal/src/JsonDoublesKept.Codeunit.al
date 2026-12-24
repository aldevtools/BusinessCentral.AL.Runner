// The readers next to AsDecimal that keep main's answer. A codeunit of its own: a test after one that
// main refuses would carry a flag there.
codeunit 50101 "NB Json Doubles Kept"
{
    Subtype = Test;

    local procedure Read(Json: Text) V: JsonValue
    begin
        V.ReadFrom(Json);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure FifteenDigits()
    begin
        Same('-123456789.123456', Format(Read('-123456789.123456').AsDecimal(), 0, 9));
        Same('100', Format(Read('1e2').AsDecimal(), 0, 9));
        Same('0', Format(Read('0.0').AsDecimal(), 0, 9));
    end;

    [Test]
    procedure AsTextAndWriteTo()
    var
        V: JsonValue;
        T: Text;
    begin
        V := Read('753.9427061066546');
        Same('753.9427061066546', V.AsText());
        V.WriteTo(T);
        Same('753.9427061066546', T);
        Read('1.0').WriteTo(T);
        Same('1.0', T);
    end;

    [Test]
    procedure DecimalSetFromAl()
    var
        V: JsonValue;
        O: JsonObject;
    begin
        V := Read('753.9427061066546');
        V.SetValue(753.9427061066546);
        Same('753.9427061066546', Format(V.AsDecimal(), 0, 9));
        O.Add('d', 753.9427061066546);
        Same('753.9427061066546', Format(O.GetDecimal('d'), 0, 9));
    end;

    [Test]
    procedure TextAndWholeNumber()
    begin
        Same('0.12345678901234567', Format(Read('"0.12345678901234567"').AsDecimal(), 0, 9));
        if Read('123456789012345678').AsDecimal() <> 123456789012345678L then
            Error('whole number');
    end;

    [Test]
    procedure WholeNumberGetters()
    begin
        Same('2', Format(Read('2.5').AsInteger()));
        Same('1000', Format(Read('1e3').AsInteger(), 0, 9));
        Same('1000', Format(Read('1e3').AsBigInteger(), 0, 9));
        Same('1000', Format(Read('1e3').AsOption(), 0, 9));
    end;

    [Test]
    procedure BooleanOfADouble()
    begin
        if Read('1.5').AsBoolean() then;
    end;

    [Test]
    procedure DateGettersOfADouble()
    var
        D: Date;
        DT: DateTime;
        T: Time;
    begin
        asserterror D := Read('1.5').AsDate();
        Same('Conversion', GetLastErrorCode());
        asserterror DT := Read('1.5').AsDateTime();
        Same('Conversion', GetLastErrorCode());
        asserterror T := Read('1.5').AsTime();
        Same('Conversion', GetLastErrorCode());
    end;

    [Test]
    procedure IndexOfDecimal()
    var
        A: JsonArray;
    begin
        A.ReadFrom('[1.5,753.9427061066546]');
        Same('1', Format(A.IndexOf(753.9427061066546)));
        Same('-1', Format(A.IndexOf(753.942706106654)));
        Same('-1', Format(A.IndexOf(1)));
    end;

    [Test]
    procedure IndexOfTokenBehindADouble()
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.ReadFrom('[1.5,"x"]');
        A.Get(1, T);
        Same('1', Format(A.IndexOf(T)));
    end;

    [Test]
    procedure ListSearch()
    var
        L: List of [JsonObject];
        O: JsonObject;
        P: JsonObject;
    begin
        O.ReadFrom('{"a":1}');
        P.ReadFrom('{"a":1.5}');
        L.Add(O);
        if L.Contains(P) then
            Error('found');
    end;

    [Test]
    procedure ListSearchOfADouble()
    var
        L: List of [JsonObject];
        O: JsonObject;
        P: JsonObject;
    begin
        O.ReadFrom('{"a":1.5}');
        P.ReadFrom('{"a":1.5}');
        L.Add(O);
        if not L.Contains(P) then
            Error('not found');
    end;

    [Test]
    procedure FormatOfAToken()
    var
        T: JsonToken;
    begin
        T.ReadFrom('-753.9427061066546');
        Same('-753.9427061066546', Format(T));
    end;

    [Test]
    procedure FormatOfAValue()
    begin
        Same('753.9427061066546', Format(Read('753.9427061066546')));
    end;

    [Test]
    procedure Yaml()
    var
        O: JsonObject;
        T: Text;
    begin
        O.ReadFrom('{"d":753.9427061066546}');
        O.WriteToYaml(T);
        if StrPos(T, 'd: 753.9427061066546') <> 1 then
            Error(T);
    end;

    [Test]
    procedure SelectTokenFilter()
    var
        O: JsonObject;
        T: JsonToken;
    begin
        O.ReadFrom('{"a":[{"n":1.5},{"n":2}]}');
        O.SelectToken('$.a[?(@.n==2)]', T);
        Same('{"n":2}', Format(T));
    end;

    [Test]
    procedure WriteWithSecretsNextToADouble()
    var
        O: JsonObject;
        Secrets: Dictionary of [Text, SecretText];
        Out: SecretText;
        Secret: SecretText;
    begin
        O.ReadFrom('{"d":753.9427061066546,"k":"x"}');
        Secret := SecretStrSubstNo('s');
        Secrets.Add('$.d', Secret);
        if O.WriteWithSecretsTo(Secrets, Out) then
            Error('written');
    end;
}
