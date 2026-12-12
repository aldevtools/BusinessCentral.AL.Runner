// Pairs main refuses (not run); the head runs them under assumption div-mod-result-type. A codeunit of their own, so a refused
// step does not mark the tests of the other codeunit.
codeunit 72996 "NB10643 Div Refused On Main"
{
    Subtype = Test;

    local procedure Kind(V: Variant): Text
    begin
        if V.IsDecimal() then exit('Decimal,' + Format(V));
        if V.IsInteger() then exit('Integer,' + Format(V));
        if V.IsBigInteger() then exit('BigInteger,' + Format(V));
        exit('Other');
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Div_DurVar_DecVar_Variant()
    var
        a: Duration;
        b: Decimal;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_IntVar_DurVar_Variant()
    var
        a: Integer;
        b: Duration;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Mod_IntVar_DurVar_Variant()
    var
        a: Integer;
        b: Duration;
        V: Variant;
    begin
        a := 7; b := 2; V := a mod b;
        Expect('BigInteger,1', Kind(V));
    end;

    [Test]
    procedure Mod_DurVar_DecVar_Variant()
    var
        a: Duration;
        b: Decimal;
        V: Variant;
    begin
        a := 7; b := 2; V := a mod b;
        Expect('Decimal,1', Kind(V));
    end;

    [Test]
    procedure Mod_DurVar_ByteVar_Variant()
    var
        a: Duration;
        b: Byte;
        V: Variant;
    begin
        a := 7; b := 2; V := a mod b;
        Expect('BigInteger,1', Kind(V));
    end;

    [Test]
    procedure Div_EnumVar_CharVar_Variant()
    var
        a: Enum "NB10643 Kind";
        b: Char;
        V: Variant;
    begin
        a := "NB10643 Kind"::B; b := 1; V := a div b;
        Expect('Integer,1', Kind(V));
    end;

    // Round 2, HIGH 1: a Variant that holds the quotient (a Decimal now) as the Format length. BC's conversion of it is not
    // measured, so the head refuses it; main took the length from the Integer the quotient was.
    [Test]
    procedure DivSink_Format_Length_Variant()
    var
        D: Decimal;
        V: Variant;
    begin
        D := 6;
        V := D div 2;
        Expect('  5', Format(5, V));
    end;
}
