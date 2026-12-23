// The shapes next to the lengths of a Date, DateTime, 0D and 0DT that al-runner issue 10552 asks for: each
// served shape is a length or a caller of a pinned corpus case. The kept shapes have no measuring case and stay refused; they
// have their own codeunit, because a test after a refused one is flagged. The first three tests run on `main` too.

codeunit 78620 "Neighbors Date Width Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure AsVariant(V: Variant): Variant
    begin
        exit(V);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1] want [%2]', Got, Want);
    end;

    [Test]
    procedure DateTimeInFortyFormat9()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), 40, 9), '                    2024-01-15T13:45:01Z');
    end;

    [Test]
    procedure DateTimeInNineFormat9Cut()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), 9, 9), '2024-01-1');
    end;

    [Test]
    procedure DefinedTimeInNine()
    begin
        GlobalLanguage(1033);
        Check(Format(134501T, 9), ' 1:45:01 ');
    end;

    [Test]
    procedure LiteralDateInNine()
    begin
        GlobalLanguage(1033);
        Check(Format(20240115D, 9), ' 01/15/24');
    end;

    [Test]
    procedure LiteralDateInNineFormat0()
    begin
        GlobalLanguage(1033);
        Check(Format(20240115D, 9, 0), ' 01/15/24');
    end;

    [Test]
    procedure VariantDateInNine()
    begin
        GlobalLanguage(1033);
        Check(Format(AsVariant(DMY2Date(15, 1, 2024)), 9), ' 01/15/24');
    end;

    [Test]
    procedure DateMinusTwentyKeeps()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), -20), '01/15/24');
    end;

    [Test]
    procedure ClosingDateInTwenty()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), 20), '           C01/15/24');
    end;

    [Test]
    procedure ClosingDateMinusTwentyFormat9()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), -20, 9), '2024-01-15');
    end;

    [Test]
    procedure DateInTwentyFormat9()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), 20, 9), '          2024-01-15');
    end;

    [Test]
    procedure DateInTwentyFormat3()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), 20, 3), '            24/01/15');
    end;

    [Test]
    procedure DateTimeMinusNineCuts()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), -9), '01/15/24 ');
    end;

    [Test]
    procedure DateTimeInTwenty()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), 20), '   01/15/24 01:45 PM');
    end;

    [Test]
    procedure DateTimeMinusTwentyKeeps()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), -20), '01/15/24 01:45 PM');
    end;

    [Test]
    procedure DateTimeInTwentyFiveFormat1()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), 25, 1), '     01/15/24 01:45:01 PM');
    end;

    [Test]
    procedure DateTimeMinusNineFormat1()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), -9, 1), '01/15/24 ');
    end;

    [Test]
    procedure UndefinedDateInTwenty()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, 20), '                    ');
    end;

    [Test]
    procedure UndefinedDateMinusTwenty()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, -20), '');
    end;

    [Test]
    procedure UndefinedDateTimeInTwentyFormat9()
    begin
        GlobalLanguage(1033);
        Check(Format(0DT, 20, 9), '                    ');
    end;

    [Test]
    procedure ClosingDayStringInTen()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), 10, '<Closing><Day>'), '       C15');
    end;

    [Test]
    procedure ClosingDayStringMinusTen()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), -10, '<Closing><Day>'), 'C15');
    end;

    [Test]
    procedure NineStringUndefinedDateInTwelve()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, 12, '<Standard Format,9>'), '            ');
    end;

    [Test]
    procedure NineStringUndefinedDateMinusTwelve()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, -12, '<Standard Format,9>'), '');
    end;

    [Test]
    procedure NineStringUndefinedDateTimeInThree()
    begin
        GlobalLanguage(1033);
        Check(Format(0DT, 3, '<Standard Format,9>'), '   ');
    end;

    [Test]
    procedure NineStringUndefinedDateTimeMinusTwelve()
    begin
        GlobalLanguage(1033);
        Check(Format(0DT, -12, '<Standard Format,9>'), '');
    end;

    [Test]
    procedure NineStringDateInThirty()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), 30, '<Standard Format,9>'), '                    2024-01-15');
    end;

    [Test]
    procedure NineStringDateMinusThree()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), -3, '<Standard Format,9>'), '202');
    end;

    [Test]
    procedure NineStringClosingDateInTwelve()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), 12, '<Standard Format,9>'), '  2024-01-15');
    end;

    [Test]
    procedure NineStringClosingDateMinusThirty()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), -30, '<Standard Format,9>'), '2024-01-15');
    end;

    [Test]
    procedure NineStringDateInTwelve()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), 12, '<Standard Format,9>'), '  2024-01-15');
    end;

    [Test]
    procedure RecordFieldDateInNine()
    var
        Row: Record "Neighbors Date Width Row";
    begin
        GlobalLanguage(1033);
        Row."Start Date" := DMY2Date(15, 1, 2024);
        Check(Format(Row."Start Date", 9), ' 01/15/24');
    end;
}

codeunit 78622 "Neighbors Date Width Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Elapsed(): Duration
    var
        D: Duration;
    begin
        D := 3723000;
        exit(D);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1] want [%2]', Got, Want);
    end;

    [Test]
    procedure ClosingDayStringInNineKept()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), 9, '<Closing><Day>'), '      C15');
    end;

    [Test]
    procedure DateMinusTwentyFormat1Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), -20, 1), '01/15/24');
    end;

    [Test]
    procedure DateMinusTwentyFormat2Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), -20, 2), '011524D');
    end;

    [Test]
    procedure DateMinusTwentyFormat4Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), -30, 4), 'January 15, 2024');
    end;

    [Test]
    procedure ClosingDateInTwentyFormat1Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), 20, 1), '           C01/15/24');
    end;

    [Test]
    procedure DateTimeInThirtyFormat2Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), 30, 2), 'x');
    end;

    [Test]
    procedure DateTimeMinusThirtyFormat1Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), -30, 1), '01/15/24 01:45:01 PM');
    end;

    [Test]
    procedure DateTimeMinusNineFormat9Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(CreateDateTime(DMY2Date(15, 1, 2024), 134501T), -9, 9), 'x');
    end;

    [Test]
    procedure UndefinedDateInNineFormat1Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, 9, 1), '         ');
    end;

    [Test]
    procedure UndefinedDateMinusTenFormat1Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, -10, 1), '');
    end;

    [Test]
    procedure UndefinedDateInTenFormat3Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, 10, 3), '          ');
    end;

    [Test]
    procedure UndefinedDateTimeInTenFormat1Kept()
    begin
        GlobalLanguage(1033);
        Check(Format(0DT, 10, 1), '          ');
    end;

    [Test]
    procedure UndefinedTimeInNineKept()
    begin
        GlobalLanguage(1033);
        Check(Format(0T, 9), '         ');
    end;

    [Test]
    procedure DurationInNineKept()
    begin
        GlobalLanguage(1033);
        Check(Format(Elapsed(), 9), 'x');
    end;

    [Test]
    procedure NineStringClosingDateInFiveKept()
    begin
        GlobalLanguage(1033);
        Check(Format(ClosingDate(DMY2Date(15, 1, 2024)), 5, '<Standard Format,9>'), '2024-');
    end;

    [Test]
    procedure NineStringUndefinedDateInTwoKept()
    begin
        GlobalLanguage(1033);
        Check(Format(0D, 2, '<Standard Format,9>'), '  ');
    end;

    [Test]
    procedure DateStandardFormatStringInNineKept()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(15, 1, 2024), 9, '<Standard Format,0>'), ' 01/15/24');
    end;
}

table 78621 "Neighbors Date Width Row"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Start Date"; Date) { }
    }
}
