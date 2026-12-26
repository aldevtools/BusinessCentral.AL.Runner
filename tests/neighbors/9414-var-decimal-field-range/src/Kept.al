// Shapes beside the field writes. Every one keeps main's result.
table 50110 "FW Other Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Count; Integer) { }
        field(4; Big; BigInteger) { }
        field(5; Span; Duration) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50111 "FW Kept Tests"
{
    Subtype = Test;

    var
        GlobalDecimal: Decimal;

    local procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure SetInteger(var X: Integer; V: Integer)
    begin
        X := V;
    end;

    local procedure SetBig(var X: BigInteger; V: BigInteger)
    begin
        X := V;
    end;

    local procedure SetVariant(var X: Variant; V: Decimal)
    begin
        X := V;
    end;

    local procedure WriteTheField(var X: Decimal; var Row: Record "FW Other Row")
    begin
        Row.Amount := 4;
        X := X + 1;
    end;

    local procedure ByValue(X: Decimal; V: Decimal): Boolean
    begin
        X := V;
        exit(X = 10000000000000000.0);
    end;

    [Test]
    procedure Json_AsDecimalOfATextThatRoundsPastTheRange()
    var
        Value: JsonValue;
        D: Decimal;
    begin
        Value.SetValue('999999999999999.9996');
        D := Value.AsDecimal();
    end;

    [Test]
    procedure Local_VarArgument()
    var
        D: Decimal;
    begin
        SetTo(D, 10000000000000000.0);
        if D <> 10000000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure Global_VarArgument()
    begin
        SetTo(GlobalDecimal, -10000000000000000.0);
        if GlobalDecimal <> -10000000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure ArrayElement_VarArgument()
    var
        D: array[3] of Decimal;
    begin
        SetTo(D[2], 10000000000000000.0);
        if D[2] <> 10000000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure Field_ByValueArgument()
    var
        Row: Record "FW Other Row";
    begin
        Row.Amount := 1;
        if not ByValue(Row.Amount, 10000000000000000.0) or (Row.Amount <> 1) then
            Error('changed');
    end;

    [Test]
    procedure Field_InRange_BothLimits()
    var
        Row: Record "FW Other Row";
    begin
        SetTo(Row.Amount, 999999999999999.99);
        SetTo(Row.Amount, -999999999999999.99);
        if Row.Amount <> -999999999999999.99 then
            Error('changed');
    end;

    [Test]
    procedure IntegerAndBigIntegerField_VarArgument()
    var
        Row: Record "FW Other Row";
    begin
        SetInteger(Row.Count, 2147483647);
        SetBig(Row.Big, 9223372036854775807L);
        if (Row.Count <> 2147483647) or (Row.Big <> 9223372036854775807L) then
            Error('changed');
    end;

    [Test]
    procedure Variant_VarArgument()
    var
        A: Variant;
        D: Decimal;
    begin
        SetVariant(A, 10000000000000000.0);
        D := A;
        if D <> 10000000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure List_Get_IntoLocal()
    var
        L: List of [Decimal];
        D: Decimal;
    begin
        L.Add(10000000000000000.0);
        if not L.Get(1, D) or (D <> 10000000000000000.0) then
            Error('changed');
    end;

    [Test]
    procedure RecordParameter_WritesTheBoundField()
    var
        Row: Record "FW Other Row";
    begin
        Row.Amount := 1;
        WriteTheField(Row.Amount, Row);
        Error('%1', Row.Amount);
    end;

    [Test]
    procedure Local_Evaluate_InRange()
    var
        D: Decimal;
    begin
        if not Evaluate(D, '999999999999999.99', 9) then
            Error('false');
    end;

    [Test]
    procedure Local_Evaluate_MoreThan18Digits()
    var
        D: Decimal;
    begin
        Error('%1', Evaluate(D, '1000000000000000000000', 9));
    end;

    [Test]
    procedure Local_Evaluate_DigitGroups()
    var
        D: Decimal;
    begin
        Error('%1', Evaluate(D, '10,000,000,000,000,000'));
    end;

    [Test]
    procedure Format_FormatString()
    var
        D: Decimal;
    begin
        D := 999999999999999.991;
        Error(Format(D, 0, '<Sign><Integer><Decimals>'));
    end;

    local procedure FormatUnder(Language: Integer)
    var
        D: Decimal;
        T: Text;
    begin
        D := 10000000000000000.0;
        GlobalLanguage(Language);
        asserterror T := Format(D);
        T := GetLastErrorText();
        GlobalLanguage(1033);
        if not T.StartsWith('The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000.') then
            Error('%1', T);
    end;

    [Test]
    procedure Format_ArabicEnglishText_KeepsAPass()
    begin
        // Measured: BC has no Arabic text, the error is the English one.
        FormatUnder(1025);
    end;

    [Test]
    procedure Format_UnmeasuredLanguage_KeepsAPass()
    begin
        // A language nobody measured keeps main's English text.
        FormatUnder(1106);
    end;

    [Test]
    procedure Format_UnmeasuredLanguage_PastTheRange()
    var
        D: Decimal;
        T: Text;
    begin
        // A language nobody measured keeps the English text.
        D := 10000000000000000.0;
        GlobalLanguage(1106);
        asserterror T := Format(D);
        T := GetLastErrorText();
        GlobalLanguage(1033);
        Error('%1', CopyStr(T, 1, 30));
    end;

    [Test]
    procedure Json_AsDecimal_PastTheRange()
    var
        T: JsonToken;
        D: Decimal;
    begin
        T.ReadFrom('999999999999999.991');
        D := T.AsValue().AsDecimal();
        Error('%1', D > 999999999999999.99);
    end;

    local procedure ListSetOld(var X: Decimal; L: List of [Decimal])
    begin
        L.Set(1, 0, X);
    end;

    local procedure DictionarySetOld(var X: Decimal; D: Dictionary of [Integer, Decimal])
    begin
        D.Set(1, 0, X);
    end;

    // The old value of List.Set and Dictionary.Set has no cell: main stores it.
    [Test]
    procedure ListSet_OldValue()
    var
        Row: Record "FW Other Row";
        L: List of [Decimal];
    begin
        L.Add(10000000000000000.0);
        L.Set(1, 0, Row.Amount);
        if Row.Amount <> 10000000000000000.0 then
            Error('direct');
        Clear(Row);
        L.Set(1, 10000000000000000.0);
        ListSetOld(Row.Amount, L);
        if Row.Amount <> 10000000000000000.0 then
            Error('var');
    end;

    [Test]
    procedure DictionarySet_OldValue()
    var
        Row: Record "FW Other Row";
        D: Dictionary of [Integer, Decimal];
    begin
        D.Add(1, 10000000000000000.0);
        D.Set(1, 0, Row.Amount);
        if Row.Amount <> 10000000000000000.0 then
            Error('direct');
        Clear(Row);
        D.Set(1, 10000000000000000.0);
        DictionarySetOld(Row.Amount, D);
        if Row.Amount <> 10000000000000000.0 then
            Error('var');
    end;

    [Test]
    procedure ModifyAll_NoRow_Temporary()
    var
        TempRow: Record "FW Other Row" temporary;
    begin
        TempRow.ModifyAll(Amount, 10000000000000000.0);
    end;

    [Test]
    procedure ModifyAll_NoRow_RunTrigger()
    var
        Row: Record "FW Other Row";
    begin
        Row.SetRange(Id, 7);
        Row.ModifyAll(Amount, 10000000000000000.0, true);
    end;

    [Test]
    procedure Format9_JustPastTheRange_ArabicEnglishText()
    var
        D: Decimal;
        T: Text;
    begin
        // The pinned cell of this value and format is under 1033 only.
        D := 999999999999999.995;
        GlobalLanguage(1025);
        asserterror T := Format(D, 0, 9);
        T := GetLastErrorText();
        GlobalLanguage(1033);
        if not T.StartsWith('The value of Decimal parameter  is outside of the permitted range. The current value is: 999,999,999,999,999.995.') then
            Error('%1', T);
    end;

    [Test]
    procedure StrSubstNo_PastTheRange()
    var
        D: Decimal;
    begin
        D := 999999999999999.991;
        Error(StrSubstNo('%1', D));
    end;

    [Test]
    procedure Json_AsDecimalOfATextJustPastTheRange()
    var
        Value: JsonValue;
        D: Decimal;
    begin
        Value.SetValue('999999999999999.991');
        D := Value.AsDecimal();
    end;
}
