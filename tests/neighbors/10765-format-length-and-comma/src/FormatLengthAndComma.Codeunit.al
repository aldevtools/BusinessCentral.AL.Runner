codeunit 50100 "NBR Format Length Served"
{
    Subtype = Test;

    [Test]
    procedure Date_Compact_AsLong()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 8, '<Year4><Month,2><Day,2>') <> '20260307' then
            Error('got [%1]', Format(V, 8, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure Date_Compact_CutTo5()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 5, '<Year4><Month,2><Day,2>') <> '20260' then
            Error('got [%1]', Format(V, 5, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure Date_Compact_NegativeCutTo5()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, -5, '<Year4><Month,2><Day,2>') <> '20260' then
            Error('got [%1]', Format(V, -5, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure Date_Compact_PaddedTo12()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 12, '<Year4><Month,2><Day,2>') <> '    20260307' then
            Error('got [%1]', Format(V, 12, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure Date_Compact_NegativeLonger()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, -12, '<Year4><Month,2><Day,2>') <> '20260307' then
            Error('got [%1]', Format(V, -12, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure ClosingDate_Compact_AsLong()
    var
        V: Date;
    begin
        V := ClosingDate(DMY2Date(7, 3, 2026));
        if Format(V, 8, '<Year4><Month,2><Day,2>') <> '20260307' then
            Error('got [%1]', Format(V, 8, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure UndefinedDate_Compact()
    var
        V: Date;
    begin
        V := 0D;
        if Format(V, 8, '<Year4><Month,2><Day,2>') <> '        ' then
            Error('got [%1]', Format(V, 8, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure UndefinedDate_Compact_Negative()
    var
        V: Date;
    begin
        V := 0D;
        if Format(V, -8, '<Year4><Month,2><Day,2>') <> '' then
            Error('got [%1]', Format(V, -8, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure Date_Dots_Cut()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 8, '<Day,2>.<Month,2>.<Year4>') <> '07.03.20' then
            Error('got [%1]', Format(V, 8, '<Day,2>.<Month,2>.<Year4>'));
    end;

    [Test]
    procedure Date_Iso_PaddedTo30()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 30, '<Year4>-<Month,2>-<Day,2>') <> '                    2026-03-07' then
            Error('got [%1]', Format(V, 30, '<Year4>-<Month,2>-<Day,2>'));
    end;

    [Test]
    procedure Time_Compact_NegativeCut()
    var
        V: Time;
    begin
        V := 090509T;
        if Format(V, -4, '<Hours24,2><Minutes,2><Seconds,2>') <> ' 905' then
            Error('got [%1]', Format(V, -4, '<Hours24,2><Minutes,2><Seconds,2>'));
    end;

    [Test]
    procedure UndefinedTime_Compact_Cut()
    var
        V: Time;
    begin
        V := 0T;
        if Format(V, 3, '<Hours24,2><Minutes,2><Seconds,2>') <> ' 00' then
            Error('got [%1]', Format(V, 3, '<Hours24,2><Minutes,2><Seconds,2>'));
    end;

    [Test]
    procedure Time_HoursMinutes_NegativeAsLong()
    var
        V: Time;
    begin
        V := 090509T;
        if Format(V, -5, '<Hours24,2>:<Minutes,2>') <> ' 9:05' then
            Error('got [%1]', Format(V, -5, '<Hours24,2>:<Minutes,2>'));
    end;

    [Test]
    procedure DateTime_Compact_CutToDate()
    var
        V: DateTime;
    begin
        V := CreateDateTime(DMY2Date(7, 3, 2026), 090509T);
        if Format(V, 8, '<Year4><Month,2><Day,2><Hours24,2><Minutes,2><Seconds,2>') <> '20260307' then
            Error('got [%1]', Format(V, 8, '<Year4><Month,2><Day,2><Hours24,2><Minutes,2><Seconds,2>'));
    end;

    [Test]
    procedure UndefinedDateTime_Compact()
    var
        V: DateTime;
    begin
        V := 0DT;
        if Format(V, 14, '<Year4><Month,2><Day,2><Hours24,2><Minutes,2><Seconds,2>') <> '              ' then
            Error('got [%1]', Format(V, 14, '<Year4><Month,2><Day,2><Hours24,2><Minutes,2><Seconds,2>'));
    end;

    [Test]
    procedure DateTime_Separated_CutToDate()
    var
        V: DateTime;
    begin
        V := CreateDateTime(DMY2Date(7, 3, 2026), 090509T);
        if Format(V, 10, '<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>') <> '2026-03-07' then
            Error('got [%1]', Format(V, 10, '<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>'));
    end;

    [Test]
    procedure Date_DayMonthYear4_AsLong()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 8, '<Day,2><Month,2><Year4>') <> '07032026' then
            Error('got [%1]', Format(V, 8, '<Day,2><Month,2><Year4>'));
    end;

    [Test]
    procedure DateTime_DayMonthYear4_AsLong()
    var
        V: DateTime;
    begin
        V := CreateDateTime(DMY2Date(7, 3, 2026), 090509T);
        if Format(V, 8, '<Day,2><Month,2><Year4>') <> '07032026' then
            Error('got [%1]', Format(V, 8, '<Day,2><Month,2><Year4>'));
    end;

    [Test]
    procedure Date_Slashes_Padded()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 13, '<Day,2>/<Month,2>/<Year4>') <> '   07/03/2026' then
            Error('got [%1]', Format(V, 13, '<Day,2>/<Month,2>/<Year4>'));
    end;

    [Test]
    procedure Time_Hours24Minutes_Negative()
    var
        V: Time;
    begin
        V := 090509T;
        if Format(V, -4, '<Hours24,2><Minutes,2>') <> ' 905' then
            Error('got [%1]', Format(V, -4, '<Hours24,2><Minutes,2>'));
    end;
}

codeunit 50101 "NBR Format Comma Served"
{
    Subtype = Test;

    [Test]
    procedure Decimal_PrecisionDot_English()
    var
        V: Decimal;
    begin
        V := 12.5;
        GlobalLanguage(1033);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>') <> '12.50' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_PrecisionSemicolon_Negative()
    var
        V: Decimal;
    begin
        V := -1234.5678;
        GlobalLanguage(1033);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,;>') <> '-1234;568' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,;>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_PrecisionComma_German()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1031);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,,>') <> '1234,568' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,,>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_PrecisionWithoutComma_French()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1036);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals>') <> '1234.568' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_PrecisionTwoCommas()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1033);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.><Comma,,>') <> '1234,568' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.><Comma,,>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_CommaWithoutCharacter()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1033);
        asserterror Error(Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma>'));
        if GetLastErrorCode() <> 'InvalidFormatString' then
            Error('got code [%1]', GetLastErrorCode());
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Integer_PrecisionDot()
    var
        V: Integer;
    begin
        V := 1234;
        GlobalLanguage(1033);
        asserterror Error(Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>'));
        if GetLastErrorCode() <> 'InvalidFormatString' then
            Error('got code [%1]', GetLastErrorCode());
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Date_IsoComma_German()
    var
        V: Date;
    begin
        V := DMY2Date(5, 3, 2024);
        GlobalLanguage(1031);
        if Format(V, 0, '<Year4>-<Month,2>-<Day,2><Comma,,>') <> '2024-03-05' then
            Error('got [%1]', Format(V, 0, '<Year4>-<Month,2>-<Day,2><Comma,,>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Date_CommaBetween()
    var
        V: Date;
    begin
        V := DMY2Date(5, 3, 2024);
        GlobalLanguage(1033);
        if Format(V, 0, '<Day,2><Comma,,><Month,2>') <> '0503' then
            Error('got [%1]', Format(V, 0, '<Day,2><Comma,,><Month,2>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure DateTime_IsoDotZ()
    var
        V: DateTime;
    begin
        V := CreateDateTime(DMY2Date(5, 3, 2024), 143059.123T);
        GlobalLanguage(1033);
        if Format(V, 0, '<Year4>-<Month,2>-<Day,2>T<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2><Second dec.><Comma,.>Z') <> '2024-03-05T14:30:59.123Z' then
            Error('got [%1]', Format(V, 0, '<Year4>-<Month,2>-<Day,2>T<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2><Second dec.><Comma,.>Z'));
        GlobalLanguage(1033);
    end;
}

codeunit 50102 "NBR Format Unchanged"
{
    Subtype = Test;

    [Test]
    procedure Pinned_Date_Iso_AsLong()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 10, '<Year4>-<Month,2>-<Day,2>') <> '2026-03-07' then
            Error('got [%1]', Format(V, 10, '<Year4>-<Month,2>-<Day,2>'));
    end;

    [Test]
    procedure Pinned_Time_Compact_PositiveCut()
    var
        V: Time;
    begin
        V := 090509T;
        if Format(V, 4, '<Hours24,2><Minutes,2><Seconds,2>') <> ' 905' then
            Error('got [%1]', Format(V, 4, '<Hours24,2><Minutes,2><Seconds,2>'));
    end;

    [Test]
    procedure Pinned_Date_Iso_Cut()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 8, '<Year4>-<Month,2>-<Day,2>') <> '2026-03-' then
            Error('got [%1]', Format(V, 8, '<Year4>-<Month,2>-<Day,2>'));
    end;
}

// Shapes no pinned line measures: refused on main and here.
codeunit 50103 "NBR Format Refused"
{
    Subtype = Test;

    [Test]
    procedure Date_DayMonthYear4_UnmeasuredLength()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 10, '<Day,2><Month,2><Year4>') <> '?' then
            Error('got [%1]', Format(V, 10, '<Day,2><Month,2><Year4>'));
    end;

    [Test]
    procedure Date_UnmeasuredString()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, 3, '<Year4>') <> '?' then
            Error('got [%1]', Format(V, 3, '<Year4>'));
    end;

    [Test]
    procedure ClosingDate_Compact_Cut()
    var
        V: Date;
    begin
        V := ClosingDate(DMY2Date(7, 3, 2026));
        if Format(V, 3, '<Year4><Month,2><Day,2>') <> '?' then
            Error('got [%1]', Format(V, 3, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure ClosingDate_Compact_NegativeLonger()
    var
        V: Date;
    begin
        V := ClosingDate(DMY2Date(7, 3, 2026));
        if Format(V, -10, '<Year4><Month,2><Day,2>') <> '?' then
            Error('got [%1]', Format(V, -10, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure UndefinedDate_Dots()
    var
        V: Date;
    begin
        V := 0D;
        if Format(V, 8, '<Day,2>.<Month,2>.<Year4>') <> '?' then
            Error('got [%1]', Format(V, 8, '<Day,2>.<Month,2>.<Year4>'));
    end;

    [Test]
    procedure UndefinedTime_Compact_NegativeCut()
    var
        V: Time;
    begin
        V := 0T;
        if Format(V, -3, '<Hours24,2><Minutes,2><Seconds,2>') <> '?' then
            Error('got [%1]', Format(V, -3, '<Hours24,2><Minutes,2><Seconds,2>'));
    end;

    [Test]
    procedure DateTime_DateString()
    var
        V: DateTime;
    begin
        V := CreateDateTime(DMY2Date(7, 3, 2026), 090509T);
        if Format(V, 8, '<Year4><Month,2><Day,2>') <> '?' then
            Error('got [%1]', Format(V, 8, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure UndefinedDateTime_Separated()
    var
        V: DateTime;
    begin
        V := 0DT;
        if Format(V, 3, '<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>') <> '?' then
            Error('got [%1]', Format(V, 3, '<Year4>-<Month,2>-<Day,2> <Hours24,2>:<Minutes,2>'));
    end;

    [Test]
    procedure Date_Year4_Negative()
    var
        V: Date;
    begin
        V := DMY2Date(7, 3, 2026);
        if Format(V, -3, '<Year4>') <> '?' then
            Error('got [%1]', Format(V, -3, '<Year4>'));
    end;

    [Test]
    procedure Decimal_Precision_Comma_Swedish()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1053);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>') <> '?' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_Precision_RoundsToNegativeZero()
    var
        V: Decimal;
    begin
        V := -0.0004;
        GlobalLanguage(1033);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>') <> '?' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_Precision_OtherCharacter()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1033);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,_>') <> '?' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,_>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure ClosingDate_IsoComma()
    var
        V: Date;
    begin
        V := ClosingDate(DMY2Date(5, 3, 2024));
        GlobalLanguage(1033);
        if Format(V, 0, '<Year4>-<Month,2>-<Day,2><Comma,.>') <> '?' then
            Error('got [%1]', Format(V, 0, '<Year4>-<Month,2>-<Day,2><Comma,.>'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_Precision_TextAfterComma_German()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1031);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>X') <> '?' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>X'));
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Decimal_Precision_CommaBeforeDecimals()
    var
        V: Decimal;
    begin
        V := 1234.5678;
        GlobalLanguage(1033);
        if Format(V, 0, '<Precision,2:3><Sign><Integer><Comma,,><Decimals>') <> '?' then
            Error('got [%1]', Format(V, 0, '<Precision,2:3><Sign><Integer><Comma,,><Decimals>'));
        GlobalLanguage(1033);
    end;
}
