// One fact flipped per test from a row of corpus PR 1842 (formatstr/comma_point.rs CELLS). Each flipped fact is one the
// entry reads: the length, the language, the string, the type, the value class. Head keeps main's answer
// for the rest: a refusal where main refuses, main's value where main answers. "NFC Served" holds the rows head serves.
table 50481 "NFC Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Amount; Decimal) { DecimalPlaces = 2 : 2; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 50482 "NFC Neighbors"
{
    Subtype = Test;

    var
        P23Dot: Label '<Precision,2:3><Sign><Integer><Decimals><Comma,.>', Locked = true;
        Iso: Label '<Year4>-<Month,2>-<Day,2>T<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2><Second dec.>', Locked = true;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Decimal_MeasuredRow_Length10_Unmeasured()
    var
        D: Decimal;
    begin
        D := 1234.5678;
        Check(Format(D, 10, P23Dot), '  1234.568');
    end;

    [Test]
    procedure Decimal_MeasuredRow_Language1053_Unmeasured()
    var
        D: Decimal;
        Lang: Integer;
        Got: Text;
    begin
        D := 1234.5678;
        Lang := GlobalLanguage();
        GlobalLanguage(1053);
        Got := Format(D, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,x>');
        GlobalLanguage(Lang);
        Check(Got, '1234x568');
    end;

    [Test]
    procedure Decimal_EnOnlyRow_Language1031_Unmeasured()
    var
        D: Decimal;
        Lang: Integer;
        Got: Text;
    begin
        D := 1234.5678;
        Lang := GlobalLanguage();
        GlobalLanguage(1031);
        Got := Format(D, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>X');
        GlobalLanguage(Lang);
        Check(Got, '1234.568X');
    end;

    [Test]
    procedure Decimal_PrecisionWithoutComma_Language1033_Unmeasured()
    var
        D: Decimal;
    begin
        D := 1234.5678;
        Check(Format(D, 0, '<Precision,2:3><Sign><Integer><Decimals>'), '1234.568');
    end;

    [Test]
    procedure Decimal_IntegerThousandWithCommaComma_Unmeasured()
    var
        D: Decimal;
    begin
        D := 1234.5678;
        Check(Format(D, 0, '<Precision,2:3><Sign><Integer Thousand><Decimals><Comma,,>'), '1,234,568');
    end;

    [Test]
    procedure Decimal_PrecisionPair24_Unmeasured()
    var
        D: Decimal;
    begin
        D := 1234.5678;
        Check(Format(D, 0, '<Precision,2:4><Sign><Integer><Decimals><Comma,.>'), '1234.5678');
    end;

    [Test]
    procedure Decimal_CommaCommaBeforeDecimals_Unmeasured()
    var
        D: Decimal;
    begin
        D := 1234.5678;
        // An element that does not end the string changes nothing (corpus:"LT FCM Tests"/Format_CommaBeforeDecimals_Decimal).
        Check(Format(D, 0, '<Precision,2:3><Sign><Integer><Comma,,><Decimals>'), '1234.568');
    end;

    [Test]
    procedure Decimal_NegativeRoundsToZero_Unmeasured()
    var
        D: Decimal;
    begin
        D := -0.0004;
        Check(Format(D, 0, P23Dot), '-0.00');
    end;

    [Test]
    procedure Decimal_PinnedRow_KeepsMain()
    var
        D: Decimal;
    begin
        D := 1234.5678;
        Check(Format(D, 0, '<Sign><Integer><Decimals><Comma,,>'), '1234,5678');
    end;

    [Test]
    procedure Text_MeasuredRowOnOtherType_Unmeasured()
    var
        T: Text;
    begin
        T := '1234.5678';
        Check(Format(T, 0, P23Dot), '1234.5678');
    end;

    [Test]
    procedure ClosingDate_MeasuredRow_Unmeasured()
    begin
        Check(Format(ClosingDate(20240305D), 0, '<Year4>-<Month,2>-<Day,2><Comma,.>'), 'C2024-03-05');
    end;

    [Test]
    procedure DateTime_CommaCommaThenZ_Unmeasured()
    begin
        Check(Format(CreateDateTime(20240305D, 143059.123T), 0, Iso + '<Comma,,>Z'), '2024-03-05T14:30:59,123Z');
    end;

    [Test]
    procedure Time_CommaCommaThenZ_Unmeasured()
    begin
        Check(Format(143059.123T, 0, '<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2><Second dec.><Comma,,>Z'), '14:30:59,123Z');
    end;

    [Test]
    procedure Duration_BareComma_Unmeasured()
    var
        Dur: Duration;
        Got: Text;
    begin
        Dur := 1000;
        asserterror Got := Format(Dur, 0, '<Comma>');
    end;
}

// The rows of corpus PR 1842 that head serves, in a codeunit of their own so that no refused test runs before them.
codeunit 50483 "NFC Served"
{
    Subtype = Test;

    var
        P23Dot: Label '<Precision,2:3><Sign><Integer><Decimals><Comma,.>', Locked = true;
        Iso: Label '<Year4>-<Month,2>-<Day,2>T<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2><Second dec.>', Locked = true;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Decimal_FieldWithDecimalPlaces_PrecisionString_LikeVariable()
    var
        Row: Record "NFC Row";
    begin
        Row.Amount := 1234.5678;
        Check(Format(Row.Amount, 0, P23Dot), '1234.568');
    end;

    [Test]
    procedure DateTime_MeasuredRow_Language1031_Served()
    var
        Lang: Integer;
        Got: Text;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1031);
        Got := Format(CreateDateTime(20240305D, 143059.123T), 0, Iso + '<Comma,.>Z');
        GlobalLanguage(Lang);
        Check(Got, '2024-03-05T14:30:59.123Z');
    end;

    [Test]
    procedure Integer_MeasuredRow_InvalidFormat()
    var
        I: Integer;
        Got: Text;
    begin
        I := 1234;
        asserterror Got := Format(I, 0, P23Dot);
        Check(GetLastErrorCode(), 'InvalidFormatString');
    end;
}
