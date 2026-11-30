// al-runner issue 9267: a Decimal at the limit of the type. MAX18 is 79228162514264337500000000000, the largest Decimal
// of 18 significant digits, the value BC holds for the literal 79228162514264337593543950335.0.
// Served: the overflow error of the measured shapes and the round-down of a literal and a sum at the limit.
// Kept: main's refusal of each result past the range that no cell measures, and main's value below the limit.
codeunit 61930 "DOV Decimal Limit Tests"
{
    Subtype = Test;

    var
        OverflowText: Label 'Value was either too large or too small for a Decimal.', Locked = true;
        RangeText: Label 'The value of Decimal parameter  is outside of the permitted range. The current value is: %1. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99.', Locked = true;

    local procedure Max18(): Decimal
    begin
        exit(79228162514264337500000000000.0);
    end;

    local procedure ExpectOverflow()
    begin
        if GetLastErrorText() <> OverflowText then
            Error('got [%1]', GetLastErrorText());
        if GetLastErrorCode() <> 'AL:Overflow' then
            Error('got code [%1]', GetLastErrorCode());
    end;

    local procedure ExpectRange(Shown: Text)
    begin
        if GetLastErrorText() <> StrSubstNo(RangeText, Shown) then
            Error('got [%1]', GetLastErrorText());
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('got code [%1]', GetLastErrorCode());
    end;

    local procedure ExpectMax18(D: Decimal)
    begin
        if D <> Max18() then
            Error('got %1', Format(D / 1000000000000000.0, 0, 9));
    end;

    [Test]
    procedure Overflow_SumOfTwoMax18()
    var
        D: Decimal;
        R: Decimal;
    begin
        D := Max18();
        asserterror R := D + D;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_DifferenceOfNegativeMax18AndMax18()
    var
        D: Decimal;
        E: Decimal;
        R: Decimal;
    begin
        D := -Max18();
        E := Max18();
        asserterror R := D - E;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_PlusAssignKeepsTarget()
    var
        D: Decimal;
    begin
        D := Max18();
        asserterror D += D;
        ExpectOverflow();
        ExpectMax18(D);
    end;

    [Test]
    procedure Overflow_AssignmentKeepsOtherTarget()
    var
        D: Decimal;
        R: Decimal;
    begin
        D := Max18();
        R := 1;
        asserterror R := D * 2;
        ExpectOverflow();
        if R <> 1 then
            Error('R changed');
    end;

    [Test]
    procedure Overflow_IntegerTimesMax18()
    var
        D: Decimal;
    begin
        D := Max18();
        asserterror D := 10 * D;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_Max18TimesBigInteger()
    var
        D: Decimal;
        B: BigInteger;
    begin
        D := Max18();
        B := 10;
        asserterror D := D * B;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_Max18DividedByHalf()
    var
        D: Decimal;
    begin
        D := Max18();
        asserterror D := D / 0.5;
        ExpectOverflow();
    end;

    // 1669 `div_negmax_half`.
    [Test]
    procedure Overflow_NegativeQuotient()
    var
        D: Decimal;
    begin
        D := -Max18();
        asserterror D := D / 0.5;
        ExpectOverflow();
    end;

    // The pinned cell (errors/PnBErrorsCollections.al:564-566): its literal holds MAX18 (json/JsonValueSetters.al:193),
    // flagged because every use of a literal at the limit runs through decimal-limit-rounds-down.
    [Test]
    procedure Overflow_LargestLiteralTimesTen()
    var
        D: Decimal;
    begin
        D := 79228162514264337593543950335.0;
        asserterror D := D * 10;
        ExpectOverflow();
    end;

    [Test]
    procedure RoundDown_LiteralAtLimit()
    var
        D: Decimal;
    begin
        D := 79228162514264337560000000000.0;
        ExpectMax18(D);
    end;

    [Test]
    procedure RoundDown_LargestLiteral()
    var
        D: Decimal;
    begin
        D := 79228162514264337593543950335.0;
        ExpectMax18(D);
    end;

    [Test]
    procedure RoundDown_SumUpToTheDotNetMaximum()
    var
        D: Decimal;
    begin
        D := Max18();
        D := D + 93543950335.0;
        ExpectMax18(D);
    end;

    [Test]
    procedure RoundDown_NegativeDifference()
    var
        D: Decimal;
    begin
        D := -Max18();
        D := D - 50000000000.0;
        if D <> -Max18() then
            Error('changed');
    end;

    // Bracketed at the .NET maximum: 1630 `plus_93543950335`, 1669 `add_max18_93543950336`, `div_max18_0999999999999999998`,
    // `mulx_di_pp`; `mul_big10_max`.
    [Test]
    procedure Overflow_SumJustPastTheDotNetMaximum()
    var
        D: Decimal;
    begin
        D := Max18();
        asserterror D := D + 93543950336.0;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_QuotientJustPastTheLimit()
    var
        D: Decimal;
    begin
        D := Max18();
        asserterror D := D / 0.999999999999999998;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_ProductJustPastTheDotNetMaximum()
    var
        D: Decimal;
    begin
        D := 138753349412021607000000000.0;
        asserterror D := D * 571;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_BigIntegerTimesMax18()
    var
        D: Decimal;
        B: BigInteger;
    begin
        D := Max18();
        B := 10;
        asserterror D := B * D;
        ExpectOverflow();
    end;

    // 1669 `add_negmax_negmax`, `sub_max_negmax`, `mul_negmax_dec10`, `mul_intneg10_max`.
    [Test]
    procedure Overflow_SumOfTwoNegativeMax18()
    var
        D: Decimal;
    begin
        D := -Max18();
        asserterror D := D + D;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_PositiveDifference()
    var
        D: Decimal;
        E: Decimal;
    begin
        D := Max18();
        E := -Max18();
        asserterror D := D - E;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_NegativeMax18TimesDecimal()
    var
        D: Decimal;
        E: Decimal;
    begin
        D := -Max18();
        E := 10;
        asserterror D := D * E;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_NegativeIntegerTimesMax18()
    var
        D: Decimal;
    begin
        D := Max18();
        asserterror D := -10 * D;
        ExpectOverflow();
    end;

    // Measured for every sign pair: a negative Decimal times a negative Integer (`mul_negmax_neg10`).
    [Test]
    procedure Overflow_NegativeMax18TimesNegativeInteger()
    var
        D: Decimal;
    begin
        D := -Max18();
        asserterror D := D * -10;
        ExpectOverflow();
    end;

    // A 29-digit literal whose 18-digit round-up fits: the ordinary rounding.
    [Test]
    procedure Main_RoundUpThatFits()
    var
        D: Decimal;
    begin
        D := 79228162514264337450000000000.0;
        ExpectMax18(D);
    end;

    [Test]
    procedure Main_SumBelowTheLimit()
    var
        D: Decimal;
    begin
        D := Max18();
        D := D + 49999999999.0;
        ExpectMax18(D);
    end;

    [Test]
    procedure Main_ProductBelowTheLimit()
    var
        D: Decimal;
    begin
        D := 7922816251426433750000000000.0;
        D := D * 10;
        ExpectMax18(D);
    end;

    [Test]
    procedure FieldRange_AssignMax18Raises()
    var
        Row: Record "DOV Row";
    begin
        asserterror Row.Amount := Max18();
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure FieldRange_AssignOnePastRaises()
    var
        Row: Record "DOV Row";
    begin
        asserterror Row.Amount := 1000000000000000.0;
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Main_FieldTakesTheLargestValueOfItsRange()
    var
        Row: Record "DOV Row";
    begin
        Row.Amount := 999999999999999.99;
        if Row.Amount <> 999999999999999.99 then
            Error('changed');
    end;

    // 1669 `temp_assign_1e15`.
    [Test]
    procedure FieldRange_TemporaryAssignRaises()
    var
        Row: Record "DOV Row" temporary;
    begin
        asserterror Row.Amount := Max18();
        ExpectRange('79,228,162,514,264,337,500,000,000,000');
    end;

    // 1669 `field_validate_1e15`.
    [Test]
    procedure FieldRange_ValidateRaises()
    var
        Row: Record "DOV Row";
    begin
        asserterror Row.Validate(Amount, Max18());
        ExpectRange('79,228,162,514,264,337,500,000,000,000');
    end;

    // Review round 1. Sum round-down is measured only for (Add,+,+) and (Sub,-,+), with MAX18 on the left and a whole
    // number on the right: each of these keeps main's value.
    [Test]
    procedure Main_SumOfTwoNegativesAtTheLimit()
    var
        D: Decimal;
    begin
        D := -Max18();
        D := D + -50000000000.0;
        if D = -Max18() then
            Error('rounded down');
    end;

    [Test]
    procedure Main_DifferenceOfANegativeAtTheLimit()
    var
        D: Decimal;
    begin
        D := Max18();
        D := D - -50000000000.0;
        if D = Max18() then
            Error('rounded down');
    end;

    [Test]
    procedure Main_SmallOperandOnTheLeftAtTheLimit()
    var
        D: Decimal;
        E: Decimal;
    begin
        D := 50000000000.0;
        E := Max18();
        D := D + E;
        if D = Max18() then
            Error('rounded down');
    end;

    [Test]
    procedure Main_FractionalOperandAtTheLimit()
    var
        D: Decimal;
    begin
        D := Max18();
        D := D + 93543950335.4;
        if D = Max18() then
            Error('rounded down');
    end;

    // 1669 `field_plusassign_9e14`: the computed value, and the field keeps its start.
    [Test]
    procedure FieldRange_CompoundAssignmentRaises()
    var
        Row: Record "DOV Row";
    begin
        Row.Amount := 900000000000000.0;
        asserterror Row.Amount += 900000000000000.0;
        ExpectRange('1,800,000,000,000,000');
        if Row.Amount <> 900000000000000.0 then
            Error('changed');
    end;

    // A `var` argument the callee sets past the range: BC raises inside the callee, served later in issue 9548; main's store.
    [Test]
    procedure Main_VarArgumentPastTheRange()
    var
        Row: Record "DOV Row";
    begin
        SetBig(Row.Amount);
        if Row.Amount <> 10000000000000000.0 then
            Error('changed');
    end;

    local procedure SetBig(var D: Decimal)
    begin
        D := 10000000000000000.0;
    end;

    // One bound per product triple: 8E28 lies above `mulx_id_pp` and `mulx_db_pp`, and the Decimal times positive Integer and
    // Decimal times Decimal (+, +) triples are bracketed (`mul_rounddown_neg_int14` / `mulx_di_np`, `mul_rounddown_dec14` /
    // `mulx_dd_pp`).
    [Test]
    procedure Overflow_IntegerTimesDecimalAboveItsCell()
    var
        D: Decimal;
    begin
        D := 8000000000000000000000000000.0;
        asserterror D := 10 * D;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_NegativeDecimalTimesIntegerBracketed()
    var
        D: Decimal;
    begin
        D := -8000000000000000000000000000.0;
        asserterror D := D * 10;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_DecimalTimesDecimalBracketed()
    var
        D: Decimal;
        E: Decimal;
    begin
        D := 8000000000000000000000000000.0;
        E := 10;
        asserterror D := D * E;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_DecimalTimesBigIntegerAboveItsCell()
    var
        D: Decimal;
        B: BigInteger;
    begin
        D := 8000000000000000000000000000.0;
        B := 10;
        asserterror D := D * B;
        ExpectOverflow();
    end;

    // Two literals: BC folds them at full precision before it keeps 18 digits; main gives the same, and keeps it.
    [Test]
    procedure Main_LiteralMinusLiteral()
    var
        D: Decimal;
    begin
        D := 79228162514264337593543950335.0 - 79228162514264337500000000000.0;
        if D <> 93543950335.0 then
            Error('got %1', D);
    end;

    // 1669 round-down: `add_max18_big93543950335`, `add_bigneg60000000000_negmax18`, `mul_rounddown_neg_int14`,
    // `div_rounddown_07`.
    [Test]
    procedure RoundDown_SumWithBigInteger()
    var
        D: Decimal;
        B: BigInteger;
    begin
        D := Max18();
        B := 93543950335L;
        D := D + B;
        ExpectMax18(D);
    end;

    [Test]
    procedure RoundDown_NegativeBigIntegerPlusNegativeMax18()
    var
        D: Decimal;
        B: BigInteger;
    begin
        D := -Max18();
        B := -60000000000L;
        D := B + D;
        if D <> -Max18() then
            Error('changed');
    end;

    [Test]
    procedure RoundDown_NegativeProductTimesFourteen()
    var
        D: Decimal;
    begin
        D := -5659154465304595540000000000.0;
        D := D * 14;
        if D <> -Max18() then
            Error('changed');
    end;

    [Test]
    procedure RoundDown_QuotientBySevenTenths()
    var
        D: Decimal;
    begin
        D := 55459713759985036300000000000.0;
        D := D / 0.7;
        ExpectMax18(D);
    end;

    // 1669 `div_int_tiny`, `div_durneg_tiny`.
    [Test]
    procedure Overflow_IntegerDividedByTinyDecimal()
    var
        D: Decimal;
        N: Integer;
    begin
        N := 2147483647;
        D := 0.00000000000000000001;
        asserterror D := N / D;
        ExpectOverflow();
    end;

    [Test]
    procedure Overflow_NegativeDurationDividedByTinyDecimal()
    var
        D: Decimal;
        B: BigInteger;
        Du: Duration;
    begin
        B := -9223372036854775807L;
        Du := B;
        D := 0.0000000001;
        asserterror D := Du / D;
        ExpectOverflow();
    end;

    // 1669 `fieldref_value_neg1e15`, `fieldref_validate_1e15`, `field_assign_neg995`.
    [Test]
    procedure FieldRange_FieldRefValueRaises()
    var
        RR: RecordRef;
        FR: FieldRef;
        D: Decimal;
    begin
        RR.Open(Database::"DOV Row");
        FR := RR.Field(2);
        D := -1000000000000000.0;
        asserterror FR.Value := D;
        ExpectRange('-1,000,000,000,000,000');
    end;

    [Test]
    procedure FieldRange_FieldRefValidateRaises()
    var
        RR: RecordRef;
        FR: FieldRef;
        D: Decimal;
    begin
        RR.Open(Database::"DOV Row");
        FR := RR.Field(2);
        D := 1000000000000000.0;
        asserterror FR.Validate(D);
        ExpectRange('1,000,000,000,000,000');
    end;

    [Test]
    procedure FieldRange_AssignNegative995Raises()
    var
        Row: Record "DOV Row";
    begin
        asserterror Row.Amount := -999999999999999.995;
        ExpectRange('-999,999,999,999,999.995');
    end;

    // Not measured, main's value or refusal: an Integer times a Decimal between the .NET maximum and `mulx_id_pp`, a
    // sum of two negatives just past the limit, a positive difference just past it, a negative quotient just past it, a
    // whole number over a negative tiny Decimal, a temporary `*=`, FieldRef.Validate of a negative value.
    [Test]
    procedure Refused_IntegerTimesDecimalBelowItsCell()
    var
        D: Decimal;
    begin
        D := 96267512168000410200000000.0;
        asserterror D := 823 * D;
        ExpectOverflow();
    end;

    [Test]
    procedure Refused_SumOfTwoNegativesJustPastTheLimit()
    var
        D: Decimal;
    begin
        D := -Max18();
        asserterror D := D + -93543950336.0;
        ExpectOverflow();
    end;

    [Test]
    procedure Refused_PositiveDifferenceJustPastTheLimit()
    var
        D: Decimal;
    begin
        D := Max18();
        asserterror D := D - -93543950336.0;
        ExpectOverflow();
    end;

    [Test]
    procedure Refused_NegativeQuotientJustPastTheLimit()
    var
        D: Decimal;
    begin
        D := -Max18();
        asserterror D := D / 0.999999999999999998;
        ExpectOverflow();
    end;

    [Test]
    procedure Refused_IntegerOverNegativeTinyDecimal()
    var
        D: Decimal;
        N: Integer;
    begin
        N := 2147483647;
        D := -0.00000000000000000001;
        asserterror D := N / D;
        ExpectOverflow();
    end;

    [Test]
    procedure Main_TemporaryMulAssignPastTheRange()
    var
        Row: Record "DOV Row" temporary;
    begin
        Row.Amount := 900000000000000.0;
        Row.Amount *= 2;
        if Row.Amount <> 1800000000000000.0 then
            Error('changed');
    end;

    [Test]
    procedure Main_FieldRefValidateNegativePastTheRange()
    var
        RR: RecordRef;
        FR: FieldRef;
        D: Decimal;
    begin
        RR.Open(Database::"DOV Row");
        FR := RR.Field(2);
        D := -1000000000000000.0;
        FR.Validate(D);
        if FR.Value <> D then
            Error('changed');
    end;

    // `div_max_int_half`: below the limit, main's value.
    [Test]
    procedure Main_Max18DividedByTwo()
    var
        D: Decimal;
    begin
        D := Max18();
        D := D / 2;
        if D <> 39614081257132168750000000000.0 then
            Error('changed');
    end;
}

table 61931 "DOV Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}
