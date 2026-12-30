table 59810 "DFFS Qty"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Integer) { }
        field(2; D02; Decimal) { DecimalPlaces = 0 : 2; }
        field(3; D25; Decimal) { DecimalPlaces = 2 : 5; }
        field(4; D05; Decimal) { DecimalPlaces = 0 : 5; }
        field(5; D22; Decimal) { DecimalPlaces = 2 : 2; }
        field(6; AF1; Decimal) { AutoFormatType = 1; }
        field(7; AF2; Decimal) { AutoFormatType = 2; }
        field(8; Plain; Decimal) { }
        field(9; AFX; Decimal)
        {
            AutoFormatType = 10;
            AutoFormatExpression = '<Precision,3:3><Standard Format,0>';
        }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 59810 "DFFS Tests"
{
    Subtype = Test;

    var
        Sds: Label '<Sign><Integer><Decimals,3><Comma,.>', Locked = true;
        Sid: Label '<Sign><Integer><Decimals>', Locked = true;

    [Test]
    procedure Repro02RoundsToItsTwoPlaces()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D02 := 1234.5678;
        Check('1234.57', Format(Qty.D02, 0, Sds));
    end;

    [Test]
    procedure Repro25FourDecimals()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D25 := 1234.5678;
        Check('1234***', Format(Qty.D25, 0, Sds));
    end;

    [Test]
    procedure Repro05FourDecimals()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D05 := 1234.5678;
        Check('1234***', Format(Qty.D05, 0, Sds));
    end;

    [Test]
    procedure Repro02NegativeHalfIsPadded()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D02 := -0.5;
        Check('-0.50', Format(Qty.D02, 0, Sds));
    end;

    [Test]
    procedure Repro05WholeNumberGetsTwoZeros()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D05 := 12;
        Check('12.00', Format(Qty.D05, 0, Sds));
    end;

    [Test]
    procedure Repro02SmallValue()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D02 := 0.001;
        Check('0.00', Format(Qty.D02, 0, Sds));
    end;

    [Test]
    procedure Repro25ThreeDecimals()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D25 := 0.001;
        Check('0***', Format(Qty.D25, 0, Sds));
    end;

    [Test]
    procedure ReproVariable()
    var
        Qty: Decimal;
    begin
        Qty := 1234.5678;
        Check('1234***', Format(Qty, 0, Sds));
    end;

    [Test]
    procedure UnitAmountSignIntegerDecimals()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 12;
        Check('12.00', Format(Qty.AF2, 0, Sid));
    end;

    [Test]
    procedure UnitAmountRoundsToFivePlaces()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 99999.999999;
        Check('100000.00', Format(Qty.AF2, 0, Sid));
    end;

    [Test]
    procedure UnitAmountFormatNumberKeepsEveryDigit()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 1234.5678;
        Check('1,234.5678', Format(Qty.AF2, 0, 0));
    end;

    [Test]
    procedure UnitAmountListedString()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 5;
        Check('.00', Format(Qty.AF2, 0, '<Decimals>'));
    end;

    [Test]
    procedure AmountSignIntegerDecimals()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF1 := 1234.5678;
        // The 27 series answer (the amount is not rounded there, as the UnitAmount tests below); from 28 on it is 1234.57.
        Check('1234***', Format(Qty.AF1, 0, Sds));
    end;

    [Test]
    procedure ExpressionFieldCommaString()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AFX := -0.5;
        Check('0.500', Format(Qty.AFX, 0, '<Integer><Comma,.><Decimals>'));
    end;

    [Test]
    procedure ExpressionFieldString()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AFX := -0.5;
        Check('-0.500', Format(Qty.AFX, 0, Sid));
    end;

    [Test]
    procedure CommaMinPlaces()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D25 := -0.5;
        Check('-0,50', Format(Qty.D25, 0, '<Sign><Integer><Decimals><Comma,,>'));
    end;

    [Test]
    procedure CommaNegativeZero()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D02 := -0.001;
        Check('-0', Format(Qty.D02, 0, '<Sign><Integer><Decimals><Comma,.>'));
    end;

    [Test]
    procedure SeparatorMinPlaces()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D22 := -0.5;
        Check('0.50', Format(Qty.D22, 0, '<1000Character,.><Integer Thousand><Decimals>'));
    end;

    [Test]
    procedure SeparatorOnVariable()
    var
        Qty: Decimal;
    begin
        Qty := 1234.5678;
        Check('1,234.5678', Format(Qty, 0, '<1000Character,.><Integer Thousand><Decimals>'));
    end;

    [Test]
    procedure SeparatorUnitAmount()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 12;
        Check('12.00', Format(Qty.AF2, 0, '<1000Character,.><Integer Thousand><Decimals>'));
    end;

    [Test]
    procedure SeparatorOtherCombination()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D22 := 1234.5;
        Check('', Format(Qty.D22, 0, '<1000Character,.><Integer Thousand>'));
    end;

    [Test]
    procedure FieldRefPlainString()
    var
        Qty: Record "DFFS Qty";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Qty.D02 := 0.005;
        RecRef.GetTable(Qty);
        FRef := RecRef.Field(2);
        Check('0.005', Format(FRef, 0, Sid));
    end;

    [Test]
    procedure FieldRefPrecisionString()
    var
        Qty: Record "DFFS Qty";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Qty.D02 := 12;
        RecRef.GetTable(Qty);
        FRef := RecRef.Field(2);
        Check('12.00', Format(FRef, 0, '<Precision,2:2><Integer><Decimals>'));
    end;

    [Test]
    procedure FieldRefIntegerField()
    var
        Qty: Record "DFFS Qty";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Qty.PK := 12;
        RecRef.GetTable(Qty);
        FRef := RecRef.Field(1);
        Check('12', Format(FRef, 0, '<Integer>'));
    end;

    [Test]
    procedure StandardThreeMinPlaces()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D25 := 12;
        Check('12.00 ', Format(Qty.D25, 0, '<Standard Format,3>'));
    end;

    [Test]
    procedure StandardFourNegativeZero()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D22 := -0.001;
        Check('0.00-', Format(Qty.D22, 0, '<Standard Format,4>'));
    end;

    [Test]
    procedure StandardZeroNegativeZero()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D02 := -0.001;
        Check('-0', Format(Qty.D02, 0, '<Standard Format,0>'));
    end;

    [Test]
    procedure StandardOneCommaMinPlaces()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D25 := 1234.5678;
        Check('1234.5678', Format(Qty.D25, 0, '<Standard Format,1><Comma,.>'));
    end;

    [Test]
    procedure StandardZeroBetweenText()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D25 := 12;
        Check('x12.00y', Format(Qty.D25, 0, 'x<Standard Format,0>y'));
    end;

    [Test]
    procedure StandardTwoLone()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D02 := 1234.5678;
        Check('1234.57', Format(Qty.D02, 0, '<Standard Format,2>'));
    end;

    [Test]
    procedure LengthAppliesToMinPlacesText()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D22 := 999.995;
        Check('1000.0', Format(Qty.D22, 6, '<Sign><Integer><Decimals><Comma,.>'));
    end;

    [Test]
    procedure LengthPadsStars()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D05 := 0.001;
        Check('                0***', Format(Qty.D05, 20, Sds));
    end;

    [Test]
    procedure LiteralText()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D25 := 12;
        Check('Qty 12.00 pcs', Format(Qty.D25, 0, 'Qty <Sign><Integer><Decimals> pcs'));
    end;

    [Test]
    procedure FieldRefKeepsEveryDigit()
    var
        Qty: Record "DFFS Qty";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Qty.D02 := 1234.5678;
        RecRef.GetTable(Qty);
        FRef := RecRef.Field(2);
        Check('1234***', Format(FRef, 0, Sds));
    end;

    [Test]
    procedure FieldRefValueKeepsEveryDigit()
    var
        Qty: Record "DFFS Qty";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Qty.D02 := 1234.5678;
        RecRef.GetTable(Qty);
        FRef := RecRef.Field(2);
        Check('1234***', Format(FRef.Value, 0, Sds));
    end;

    [Test]
    procedure FieldWithoutPlaces()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.Plain := 12;
        Check('12', Format(Qty.Plain, 0, Sid));
    end;

    [Test]
    procedure TextCodeStillErrors()
    var
        Qty: Record "DFFS Qty";
        Result: Text;
    begin
        Qty.D25 := 12;
        asserterror Result := Format(Qty.D25, 0, '<Text,12>');
    end;

    [Test]
    procedure PrecisionStringUnchanged()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.D02 := 1234.5678;
        Check('1234.568', Format(Qty.D02, 0, '<Precision,3:3><Sign><Integer><Decimals>'));
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('Expected [%1], got [%2]', Expected, Actual);
    end;
}
