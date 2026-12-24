// AsDecimal of a number read from JSON text: the shapes whose answer this change moves.
codeunit 50100 "NB Json Doubles"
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

    [TryFunction]
    local procedure TryDecimal(V: JsonValue; var D: Decimal)
    begin
        D := V.AsDecimal();
    end;

    // --- served: numbers the corpus reads from a Text

    [Test]
    procedure NumbersTheCorpusReads()
    begin
        Same('0.3', Format(Read('0.30000000000000004').AsDecimal()));
        Same('0.123456789011111', Format(Read('0.12345678901111111').AsDecimal()));
    end;

    [Test]
    procedure ErrorAboveTheDecimalRange()
    var
        D: Decimal;
    begin
        if TryDecimal(Read('1e40'), D) then
            Error('no error');
        Same('Conversion', GetLastErrorCode());
    end;

    // --- served: every other number and route

    [Test]
    procedure CloseToATie()
    begin
        Same('753.942706106654', Format(Read('753.9427061066546').AsDecimal()));
        Same('731.987386484239', Format(Read('731.9873864842385').AsDecimal()));
        Same('902794.765586599', Format(Read('902794.7655865985').AsDecimal(), 0, 9));
    end;

    [Test]
    procedure RoundedUpBelowOne()
    begin
        Same('0.123456789012346', Format(Read('0.1234567890123459').AsDecimal()));
        Same('0.678901234567891', Format(Read('0.6789012345678909').AsDecimal()));
        Same('1', Format(Read('0.9999999999999999').AsDecimal()));
    end;

    [Test]
    procedure NumbersTheCorpusReadsByOtherRoutes()
    var
        A: JsonArray;
        O: JsonObject;
        Stream: InStream;
    begin
        A.ReadFrom('[0.30000000000000004,0.12345678901111111]');
        Same('0.3', Format(A.GetDecimal(0)));
        Same('0.123456789011111', Format(A.GetDecimal(1)));
        NavApp.GetResource('number.json', Stream);
        O.ReadFrom(Stream);
        Same('0.3', Format(O.GetDecimal('corpus')));
        Same('0.3', Format(NavApp.GetResourceAsJson('number.json').GetDecimal('corpus')));
    end;

    [Test]
    procedure AboveOne()
    begin
        Same('123.456789012346', Format(Read('123.45678901234567').AsDecimal()));
        Same('12345678901234.6', Format(Read('12345678901234.567').AsDecimal(), 0, 9));
    end;

    [Test]
    procedure Negative()
    begin
        Same('-0.123456789012346', Format(Read('-0.12345678901234567').AsDecimal()));
    end;

    [Test]
    procedure BelowATenth()
    begin
        Same('0.000123456789012346', Format(Read('0.00012345678901234567').AsDecimal()));
    end;

    [Test]
    procedure ExponentForms()
    begin
        Same('0.00001', Format(Read('1e-5').AsDecimal()));
        Same('0.000000000000000001', Format(Read('5e-19').AsDecimal()));
        Same('0.000000000000000003', Format(Read('2.5e-18').AsDecimal()));
        Same('0', Format(Read('-0.0').AsDecimal()));
    end;

    [Test]
    procedure FifteenDigitsMainWritesAsExponent()
    begin
        if Read('99999999999999900.0').AsDecimal() <> 99999999999999900.0 then
            Error('other number');
    end;

    [Test]
    procedure TinyNumberIsNotZero()
    begin
        if Read('4e-19').AsDecimal() <= 0 then
            Error('zero');
    end;

    [Test]
    procedure NegativeErrorAboveTheDecimalRange()
    var
        D: Decimal;
    begin
        if TryDecimal(Read('-7.93e28'), D) then
            Error('no error');
        Same('Conversion', GetLastErrorCode());
    end;

    [Test]
    procedure ObjectAndArrayGetters()
    var
        A: JsonArray;
        O: JsonObject;
    begin
        O.ReadFrom('{"a":[753.9427061066546],"d":753.9427061066546}');
        Same('753.942706106654', Format(O.GetDecimal('d')));
        A := O.GetArray('a');
        Same('753.942706106654', Format(A.GetDecimal(0)));
    end;

    [Test]
    procedure CopiedIntoAnotherObject()
    var
        O: JsonObject;
    begin
        O.Add('d', Read('753.9427061066546'));
        Same('753.942706106654', Format(O.GetDecimal('d')));
        Same('{"d":753.9427061066546}', Format(O));
    end;

    [Test]
    procedure ResourceAsJson()
    begin
        Same('753.942706106654', Format(NavApp.GetResourceAsJson('number.json').GetDecimal('d')));
    end;
}
