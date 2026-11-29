// JSON ReadFrom(Text) shapes outside strict JSON, the typed getters and IndexOf. Served_* are the shapes the corpus pins
// (they pass on head); Neighbor_* change one fact each and keep main's result (most stay refused; a few report main's answer
// as the failure text, which must be the same on both binaries).
codeunit 50690 "Json Tolerant Neighbors"
{
    Subtype = Test;

    local procedure Lf(): Text
    var
        C: Char;
    begin
        C := 10;
        exit(Format(C));
    end;

    local procedure Cr(): Text
    var
        C: Char;
    begin
        C := 13;
        exit(Format(C));
    end;

    local procedure Obj(Src: Text): Text
    var
        O: JsonObject;
        Out: Text;
        Ret: Boolean;
    begin
        Ret := O.ReadFrom(Src);
        O.WriteTo(Out);
        exit(Format(Ret) + ' ' + Out);
    end;

    local procedure Arr(Src: Text): Text
    var
        A: JsonArray;
        Out: Text;
        Ret: Boolean;
    begin
        Ret := A.ReadFrom(Src);
        A.WriteTo(Out);
        exit(Format(Ret) + ' ' + Out);
    end;

    local procedure Tok(Src: Text): Text
    var
        T: JsonToken;
        Out: Text;
        Ret: Boolean;
    begin
        Ret := T.ReadFrom(Src);
        T.WriteTo(Out);
        exit(Format(Ret) + ' ' + Out);
    end;

    local procedure Val(Json: Text): JsonValue
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.ReadFrom('[' + Json + ']');
        A.Get(0, T);
        exit(T.AsValue());
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('want %1, got %2', Want, Got);
    end;

    local procedure Report(Got: Text)
    begin
        Error('main answer: %1', Got);
    end;

    // ---- repeated keys
    [Test]
    procedure Served_RepeatedLastKey()
    begin
        Expect(Obj('{"a":1,"a":2}'), 'Yes {"a":2}');
    end;

    [Test]
    procedure Neighbor_RepeatedKeyNotLast()
    begin
        Report(Obj('{"a":1,"b":2,"a":3}'));
    end;

    [Test]
    procedure Neighbor_RepeatedKeyNested()
    begin
        Report(Obj('{"x":{"a":1,"a":2}}'));
    end;

    [Test]
    procedure Neighbor_RepeatedKeyToken()
    begin
        Report(Tok('{"a":1,"a":2}'));
    end;

    // ---- line comments
    [Test]
    procedure Served_CommentAfterMember()
    begin
        Expect(Obj('{"a":1 // c' + Lf() + '}'), 'Yes {"a":1}');
    end;

    [Test]
    procedure Served_CommentAfterComma()
    begin
        Expect(Arr('[1, // c' + Lf() + '2]'), 'Yes [1,2]');
    end;

    [Test]
    procedure Neighbor_CommentAfterColon()
    begin
        Report(Obj('{"a":// c' + Lf() + '1}'));
    end;

    [Test]
    procedure Neighbor_CommentEndedByCr()
    begin
        Report(Obj('{"a":1 // c' + Cr() + Lf() + '}'));
    end;

    [Test]
    procedure Neighbor_TwoComments()
    begin
        Report(Obj('{"a":1 // c' + Lf() + '// d' + Lf() + '}'));
    end;

    [Test]
    procedure Neighbor_CommentInToken()
    begin
        Report(Tok('{"a":1 // c' + Lf() + '}'));
    end;

    [Test]
    procedure Neighbor_CommentBeforeLaterKey()
    begin
        Report(Obj('{"a":1, // c' + Lf() + '"b":2}'));
    end;

    // ---- empty elements
    [Test]
    procedure Served_EmptyElement()
    begin
        Expect(Arr('[1,,2]'), 'Yes [1,undefined,2]');
    end;

    [Test]
    procedure Neighbor_EmptyElementNested()
    begin
        Report(Arr('[[1,,2]]'));
    end;

    [Test]
    procedure Neighbor_EmptyElementToken()
    begin
        Report(Tok('[1,,2]'));
    end;

    [Test]
    procedure Neighbor_UndefinedFormat()
    var
        V: JsonValue;
    begin
        V.SetValueToUndefined();
        Report(Format(V));
    end;

    [Test]
    procedure Served_UndefinedWriteTo()
    var
        V: JsonValue;
        Out: Text;
    begin
        V.SetValueToUndefined();
        V.WriteTo(Out);
        Expect(Out, 'undefined');
    end;

    // ---- Infinity
    [Test]
    procedure Served_InfinityElement()
    begin
        Expect(Arr('[Infinity]'), 'Yes ["Infinity"]');
    end;

    [Test]
    procedure Served_NumberBeyondDouble()
    begin
        Expect(Arr('[1e400]'), 'Yes ["Infinity"]');
    end;

    [Test]
    procedure Neighbor_NumberBeyondDoubleInObject()
    begin
        Report(Obj('{"a":1e400}'));
    end;

    [Test]
    procedure Neighbor_NegativeNumberBeyondDouble()
    begin
        Report(Arr('[-1e400]'));
    end;

    [Test]
    procedure Neighbor_InfinityToken()
    begin
        Report(Tok('Infinity'));
    end;

    [Test]
    procedure Neighbor_NegativeInfinityToken()
    begin
        Report(Tok('-Infinity'));
    end;

    [Test]
    procedure Neighbor_InfinityAsDecimal()
    begin
        Report(Format(Val('Infinity').AsDecimal()));
    end;

    [Test]
    procedure Neighbor_InfinityFormatValue()
    begin
        Report(Format(Val('Infinity')));
    end;

    [Test]
    procedure Neighbor_InfinityFormatArray()
    var
        A: JsonArray;
    begin
        A.ReadFrom('[Infinity]');
        Report(Format(A));
    end;

    [Test]
    procedure Neighbor_InfinityIndexOf()
    var
        A: JsonArray;
    begin
        A.ReadFrom('[Infinity]');
        Report(Format(A.IndexOf('Infinity')));
    end;

    // ---- number forms
    [Test]
    procedure Served_NegativeLeadingZeroFraction()
    begin
        Expect(Arr('[-01.5]'), 'Yes [-1.5]');
    end;

    [Test]
    procedure Served_PositiveLeadingZeroFraction()
    begin
        Expect(Arr('[01.5]'), 'No []');
    end;

    [Test]
    procedure Neighbor_NegativeLeadingZeroExponent()
    begin
        Report(Arr('[-01e2]'));
    end;

    [Test]
    procedure Neighbor_LeadingZeroFractionExponent()
    begin
        Report(Arr('[01.5e2]'));
    end;

    [Test]
    procedure Neighbor_LeadingZeroUpperExponent()
    begin
        Report(Arr('[01E2]'));
    end;

    [Test]
    procedure Served_LeadingDot()
    begin
        Expect(Arr('[.5]'), 'Yes [0.5]');
    end;

    [Test]
    procedure Neighbor_NegativeLeadingDot()
    begin
        Report(Arr('[-.5]'));
    end;

    [Test]
    procedure Neighbor_LeadingDotMember()
    begin
        Report(Obj('{"a":.5}'));
    end;

    [Test]
    procedure Served_Hex()
    begin
        Expect(Arr('[0x10]'), 'Yes [16]');
    end;

    [Test]
    procedure Neighbor_HexMember()
    begin
        Report(Obj('{"a":0x10}'));
    end;

    [Test]
    procedure Served_UndefinedWordToken()
    begin
        Expect(Tok('undefined'), 'Yes undefined');
    end;

    [Test]
    procedure Neighbor_UndefinedWordElement()
    begin
        Report(Arr('[undefined]'));
    end;

    // ---- getters
    [Test]
    procedure Served_AsBooleanFortyTwo()
    begin
        Expect(Format(Val('42').AsBoolean()), 'Yes');
    end;

    [Test]
    procedure Neighbor_AsBooleanNegative()
    begin
        Report(Format(Val('-1').AsBoolean()));
    end;

    [Test]
    procedure Neighbor_AsBooleanDecimal()
    begin
        Report(Format(Val('1.50').AsBoolean()));
    end;

    [Test]
    procedure Served_AsBigIntegerOnePointFive()
    begin
        Expect(Format(Val('1.5').AsBigInteger()), '2');
    end;

    [Test]
    procedure Neighbor_AsBigIntegerTwoPointFive()
    begin
        Report(Format(Val('2.5').AsBigInteger()));
    end;

    [Test]
    procedure Neighbor_AsBigIntegerOnePointThree()
    begin
        Report(Format(Val('1.3').AsBigInteger()));
    end;

    [Test]
    procedure Neighbor_AsBigIntegerNegative()
    begin
        Report(Format(Val('-1.5').AsBigInteger()));
    end;

    [Test]
    procedure Served_AsIntegerAboveRange()
    var
        I: Integer;
    begin
        asserterror I := Val('9223372036854775807').AsInteger();
        Expect(GetLastErrorText(), 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonValue to System.Int32.');
    end;

    [Test]
    procedure Neighbor_AsIntegerBelowRange()
    begin
        Report(Format(Val('-9223372036854775808').AsInteger()));
    end;

    [Test]
    procedure Neighbor_AsIntegerBeyondBigInteger()
    begin
        Report(Format(Val('12345678901234567890').AsInteger()));
    end;

    [Test]
    procedure Served_AsDecimalHuge()
    var
        D: Decimal;
    begin
        asserterror D := Val('123456789012345678901234567890').AsDecimal();
        Expect(GetLastErrorText(), 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonValue to Microsoft.Dynamics.Nav.Runtime.Decimal18.');
    end;

    [Test]
    procedure Served_AsDecimalTrue()
    begin
        Expect(Format(Val('true').AsDecimal()), '1');
    end;

    [Test]
    procedure Neighbor_AsDecimalFalse()
    begin
        Report(Format(Val('false').AsDecimal()));
    end;

    [Test]
    procedure Served_AsDateFalse()
    var
        D: Date;
    begin
        asserterror D := Val('false').AsDate();
        Expect(GetLastErrorText(), 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonValue to Microsoft.Dynamics.Nav.Runtime.NavDate.');
    end;

    [Test]
    procedure Neighbor_AsDateTrue()
    begin
        Report(Format(Val('true').AsDate()));
    end;

    [Test]
    procedure Neighbor_AsTextLongDouble()
    begin
        Report(Val('0.30000000000000004').AsText());
    end;

    [Test]
    procedure Neighbor_AsIntegerLongDouble()
    begin
        Report(Format(Val('0.30000000000000004').AsInteger()));
    end;

    [Test]
    procedure Neighbor_AsDecimalSetFromAl()
    var
        V: JsonValue;
        D: Decimal;
    begin
        D := 0.1234567890123456;
        V.SetValue(D);
        Report(Format(V.AsDecimal(), 0, 9));
    end;

    [Test]
    procedure Neighbor_FormatTokenWholeDouble()
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.ReadFrom('[1.0]');
        A.Get(0, T);
        Report(Format(T));
    end;

    [Test]
    procedure Served_FormatTokenFraction()
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.ReadFrom('[-01.5]');
        A.Get(0, T);
        Expect(Format(T), '-1.5');
    end;

    // ---- IndexOf
    [Test]
    procedure Served_IndexOfTextTokenAfterNumber()
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.Add(1);
        A.Add('two');
        A.Get(1, T);
        Expect(Format(A.IndexOf(T)), '1');
    end;

    [Test]
    procedure Neighbor_IndexOfTokenAfterEqualValue()
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.Add(5);
        A.Add(5);
        A.Get(1, T);
        Report(Format(A.IndexOf(T)));
    end;

    [Test]
    procedure Neighbor_IndexOfTextTokenAfterText()
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.Add('a');
        A.Add('b');
        A.Get(1, T);
        Report(Format(A.IndexOf(T)));
    end;

    [Test]
    procedure Served_IndexOfUnassignedToken()
    var
        A: JsonArray;
        T: JsonToken;
    begin
        A.Add(1);
        Expect(Format(A.IndexOf(T)), '-1');
    end;

    [Test]
    procedure Neighbor_IndexOfUnassignedTokenWithNull()
    var
        A: JsonArray;
        T: JsonToken;
        V: JsonValue;
    begin
        V.SetValueToNull();
        A.Add(V);
        Report(Format(A.IndexOf(T)));
    end;

    [Test]
    procedure Neighbor_IndexOfAcrossTypes()
    var
        A: JsonArray;
    begin
        A.ReadFrom('[10,20,30,"x"]');
        Report(Format(A.IndexOf(10)));
    end;
}
