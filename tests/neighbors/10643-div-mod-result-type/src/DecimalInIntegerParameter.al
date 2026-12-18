// A Decimal, or a Variant that holds one, in an Integer parameter of a builtin converts at the parameter by its value: a whole
// value converts, a fraction or a value past Int32 raises ConversionCast, no rounding (review of pull request 10661, round 3).
// The expression form never decides: the value does.
codeunit 73000 "NB10643 Decimal In Integer"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure ExpectOverflow(Shown: Text)
    begin
        if GetLastErrorCode() <> 'ConversionCast' then
            Error('expected ConversionCast, got %1: %2', GetLastErrorCode(), GetLastErrorText());
        Expect('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value ' + Shown + ' to System.Int32.', GetLastErrorText());
    end;

    // ---- a Decimal variable or literal
    [Test]
    procedure Arg_Format_Length_Whole()
    var
        D: Decimal;
    begin
        D := 3.0;
        Expect('  5', Format(5, D));
    end;

    [Test]
    procedure Arg_Format_Length_Fraction()
    var
        D: Decimal;
    begin
        D := 3.5;
        asserterror Format(5, D);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Arg_Format_Length_LiteralFraction()
    begin
        asserterror Format(5, 3.5);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Arg_Format_Length_PastInt32()
    var
        D: Decimal;
    begin
        D := 3000000000.0;
        asserterror Format(5, D);
        ExpectOverflow('3000000000.0');
    end;

    [Test]
    procedure Arg_Format_Number_Fraction()
    var
        D: Decimal;
    begin
        D := 3.5;
        asserterror Format(1234.5, 0, D);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Arg_CopyStr_Position_Whole()
    var
        D: Decimal;
    begin
        D := 3.0;
        Expect('cdef', CopyStr('abcdef', D));
    end;

    [Test]
    procedure Arg_CopyStr_Position_Fraction()
    var
        D: Decimal;
    begin
        D := 3.5;
        asserterror CopyStr('abcdef', D);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Arg_PadStr_Fraction()
    var
        D: Decimal;
    begin
        D := 3.5;
        asserterror PadStr('ab', D, '*');
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Arg_List_Get_Fraction()
    var
        L: List of [Integer];
        D: Decimal;
    begin
        L.Add(10);
        L.Add(20);
        L.Add(30);
        D := 2.5;
        asserterror L.Get(D);
        ExpectOverflow('2.5');
    end;

    // ---- the expression form is not the condition: the value decides
    [Test]
    procedure Form_ConditionalTakenFraction()
    var
        D: Decimal;
    begin
        D := 6;
        asserterror Format(5, true ? 3.5 : D div 2);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Form_ConditionalElseQuotient()
    var
        D: Decimal;
    begin
        D := 6;
        Expect('  5', Format(5, false ? 3.5 : D div 2));
    end;

    [Test]
    procedure Form_Slash_Fraction()
    var
        D: Decimal;
    begin
        D := 7;
        asserterror Format(5, D / 2);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Form_QuotientPlusHalf_Fraction()
    var
        D: Decimal;
    begin
        D := 7;
        asserterror Format(5, D div 2 + 0.5);
        ExpectOverflow('3.5');
    end;

    // ---- a Variant that holds the value
    [Test]
    procedure Variant_Decimal_Whole()
    var
        V: Variant;
    begin
        V := 3.0;
        Expect('  5', Format(5, V));
    end;

    [Test]
    procedure Variant_Decimal_Fraction()
    var
        V: Variant;
    begin
        V := 3.5;
        asserterror Format(5, V);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Variant_Quotient_Whole()
    var
        D: Decimal;
        V: Variant;
    begin
        D := 6;
        V := D div 2;
        Expect('  5', Format(5, V));
    end;

    [Test]
    procedure Variant_Integer()
    var
        V: Variant;
        N: Integer;
    begin
        N := 3;
        V := N;
        Expect('  5', Format(5, V));
    end;

    [Test]
    procedure Variant_Decimal_PastInt32()
    var
        V: Variant;
    begin
        V := 3000000000.0;
        asserterror Format(5, V);
        ExpectOverflow('3000000000.0');
    end;

    [Test]
    procedure Variant_CopyStr_Position_Whole()
    var
        V: Variant;
    begin
        V := 3.0;
        Expect('cdef', CopyStr('abcdef', V));
    end;

    [Test]
    procedure Variant_CopyStr_Position_Fraction()
    var
        V: Variant;
    begin
        V := 3.5;
        asserterror CopyStr('abcdef', V);
        ExpectOverflow('3.5');
    end;

    [Test]
    procedure Variant_PadStr_Length_Whole()
    var
        V: Variant;
    begin
        V := 3.0;
        Expect('ab*', PadStr('ab', V, '*'));
    end;

    // ---- kept as main has it: a Variant that holds an Integer in CopyStr
    [Test]
    procedure Variant_Integer_InCopyStr()
    var
        V: Variant;
        N: Integer;
    begin
        N := 3;
        V := N;
        Expect('cdef', CopyStr('abcdef', V));
    end;

    // ---- kept as main has it: a Variant that holds a BigInteger in Format; no mark, as main read it
    [Test]
    procedure Variant_BigInteger_InFormat()
    var
        V: Variant;
        B: BigInteger;
    begin
        B := 3;
        V := B;
        Expect('  5', Format(5, V));
    end;

    // ---- kept as main has it: Enum.FromInteger with a Variant that holds a Decimal reads it itself (clean pin)
    [Test]
    procedure Variant_Decimal_InEnumFromInteger()
    var
        V: Variant;
        K: Enum "NB10643 Kind";
    begin
        V := 1.0;
        K := Enum::"NB10643 Kind".FromInteger(V);
        Expect('1', Format(K.AsInteger()));
    end;

    // ---- Format of the quotient with no length: the value state of the pinned shape
    [Test]
    procedure FormatQuotient_InsideInt32()
    var
        D: Decimal;
    begin
        D := 6;
        Expect('3', Format(D div 2));
    end;

    [Test]
    procedure FormatQuotient_PastInt32()
    var
        D: Decimal;
    begin
        D := 6000000000.0;
        Expect('3,000,000,000', Format(D div 2));
    end;

    [Test]
    procedure FormatQuotient_DivHalf_PastInt32()
    var
        D: Decimal;
    begin
        D := 2000000000.0;
        Expect('4,000,000,000', Format(D div 0.5));
    end;
}

// Its own codeunit: main refuses RecordRef.Field with a Decimal, and a run marks every test after a refused one.
codeunit 73001 "NB10643 Decimal RecRef Field"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Arg_RecRef_Field_Fraction()
    var
        R: RecordRef;
        D: Decimal;
    begin
        D := 2.5;
        R.Open(Database::"NB10643 Amount");
        asserterror R.Field(D);
        Expect('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 2.5 to System.Int32.', GetLastErrorText());
    end;

}
