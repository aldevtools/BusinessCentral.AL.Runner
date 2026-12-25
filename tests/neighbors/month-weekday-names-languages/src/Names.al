// Every shape the change adds, one test each, and the routes a Date takes to Format.
codeunit 59410 "MWN Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Format4_1030()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'januar 5, 2026');
    end;

    [Test]
    procedure Format4_1035()
    begin
        GlobalLanguage(1035);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'tammikuuta 5, 2026');
    end;

    [Test]
    procedure Format7_1035()
    begin
        GlobalLanguage(1035);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), 'tammik. 5, 2026');
    end;

    [Test]
    procedure Format4_1044()
    begin
        GlobalLanguage(1044);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'januar 5, 2026');
    end;

    [Test]
    procedure Format4_1053()
    begin
        GlobalLanguage(1053);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'januari 5, 2026');
    end;

    [Test]
    procedure Format4_2055()
    begin
        GlobalLanguage(2055);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'Januar 5, 2026');
    end;

    [Test]
    procedure Format7_2055()
    begin
        GlobalLanguage(2055);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), 'Jan. 5, 2026');
    end;

    [Test]
    procedure Format4_2060()
    begin
        GlobalLanguage(2060);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'janvier 5, 2026');
    end;

    [Test]
    procedure Format7_2060()
    begin
        GlobalLanguage(2060);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), 'janv. 5, 2026');
    end;

    [Test]
    procedure Format4_3079()
    begin
        GlobalLanguage(3079);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'Jänner 5, 2026');
    end;

    [Test]
    procedure Format7_3079()
    begin
        GlobalLanguage(3079);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), 'Jän. 5, 2026');
    end;

    [Test]
    procedure Format4_4108()
    begin
        GlobalLanguage(4108);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'janvier 5, 2026');
    end;

    [Test]
    procedure Format7_4108()
    begin
        GlobalLanguage(4108);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), 'janv. 5, 2026');
    end;

    [Test]
    procedure MonthText_1030()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text>'), 'januar');
    end;

    [Test]
    procedure WeekdayText_1030()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text>'), 'søndag');
    end;

    [Test]
    procedure WeekdayTextWidth3_1030()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text,3>'), 'søn');
    end;

    [Test]
    procedure ClosingMonthText_1030()
    begin
        GlobalLanguage(1030);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Closing><Month Text>'), 'Umarts');
    end;

    [Test]
    procedure WeekdayText_1031()
    begin
        GlobalLanguage(1031);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text>'), 'Sonntag');
    end;

    [Test]
    procedure WeekdayTextWidth3_1031()
    begin
        GlobalLanguage(1031);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text,3>'), 'Son');
    end;

    [Test]
    procedure ClosingMonthText_1031()
    begin
        GlobalLanguage(1031);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Closing><Month Text>'), 'UMärz');
    end;

    [Test]
    procedure MonthText_1036()
    begin
        GlobalLanguage(1036);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text>'), 'janvier');
    end;

    [Test]
    procedure WeekdayText_1036()
    begin
        GlobalLanguage(1036);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text>'), 'dimanche');
    end;

    [Test]
    procedure WeekdayTextWidth3_1036()
    begin
        GlobalLanguage(1036);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text,3>'), 'dim');
    end;

    [Test]
    procedure ClosingMonthText_1036()
    begin
        GlobalLanguage(1036);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Closing><Month Text>'), 'Cmars');
    end;

    [Test]
    procedure MonthText_1044()
    begin
        GlobalLanguage(1044);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text>'), 'januar');
    end;

    [Test]
    procedure WeekdayText_1044()
    begin
        GlobalLanguage(1044);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text>'), 'søndag');
    end;

    [Test]
    procedure WeekdayTextWidth3_1044()
    begin
        GlobalLanguage(1044);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text,3>'), 'søn');
    end;

    [Test]
    procedure ClosingMonthText_1044()
    begin
        GlobalLanguage(1044);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Closing><Month Text>'), 'Umars');
    end;

    [Test]
    procedure MonthText_1053()
    begin
        GlobalLanguage(1053);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text>'), 'januari');
    end;

    [Test]
    procedure WeekdayText_1053()
    begin
        GlobalLanguage(1053);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text>'), 'söndag');
    end;

    [Test]
    procedure WeekdayTextWidth3_1053()
    begin
        GlobalLanguage(1053);
        Check(Format(DMY2Date(17, 3, 2024), 0, '<Weekday Text,3>'), 'sön');
    end;

    [Test]
    procedure ClosingMonthText_1053()
    begin
        GlobalLanguage(1053);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Closing><Month Text>'), 'Smars');
    end;

    [Test]
    procedure MonthTextWidth4_1053()
    begin
        GlobalLanguage(1053);
        Check(Format(DMY2Date(2, 9, 2024), 0, '<Month Text,4>'), 'sept');
    end;

    [Test]
    procedure MonthTextWidth20_OtherMonth()
    begin
        GlobalLanguage(1053);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text,20>'), 'januari             ');
    end;

    [Test]
    procedure ClosingMonthText_OtherMonth()
    begin
        GlobalLanguage(1030);
        Check(Format(ClosingDate(DMY2Date(5, 1, 2026)), 0, '<Closing><Month Text>'), 'Ujanuar');
    end;

    [Test]
    procedure StandardFormatString4()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Standard Format,4>'), 'januar 5, 2026');
    end;

    [Test]
    procedure Route_Variant()
    var
        V: Variant;
    begin
        V := DMY2Date(5, 1, 2026);
        GlobalLanguage(1030);
        Check(Format(V, 0, '<Month Text>'), 'januar');
    end;

    [Test]
    procedure Route_Field()
    var
        R: Record "MWN Row";
    begin
        R.Day := DMY2Date(5, 1, 2026);
        GlobalLanguage(1030);
        Check(Format(R.Day, 0, '<Month Text>'), 'januar');
    end;

    [Test]
    procedure Route_FieldRef()
    var
        R: Record "MWN Row";
        Ref: RecordRef;
    begin
        R.Day := DMY2Date(5, 1, 2026);
        Ref.GetTable(R);
        GlobalLanguage(1030);
        Check(Format(Ref.Field(2).Value, 0, '<Month Text>'), 'januar');
    end;

    [Test]
    procedure Route_LanguageSetInACall()
    var
        H: Codeunit "MWN Report Log";
    begin
        H.SetLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'januar 5, 2026');
    end;

    [Test]
    procedure Route_AfterAReport()
    var
        H: Codeunit "MWN Report Log";
    begin
        H.RunIn(1036, DMY2Date(15, 3, 2024), '<Month Text>');
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), 'januar 5, 2026');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('[%1] instead of [%2]', Actual, Expected);
    end;
}

// The shapes main serves; they keep the result.
codeunit 59411 "MWN Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GermanMonthText()
    begin
        GlobalLanguage(1031);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text>'), 'Januar');
    end;

    [Test]
    procedure GermanMonthTextWidth5()
    begin
        GlobalLanguage(1031);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text,5>'), 'Janua');
    end;

    [Test]
    procedure GermanMonday_ClosingDate()
    begin
        GlobalLanguage(1031);
        Check(Format(ClosingDate(DMY2Date(2, 9, 2024)), 0, '<Weekday Text>'), 'Montag');
    end;

    [Test]
    procedure GermanMonth_DateTime()
    begin
        GlobalLanguage(1031);
        Check(Format(CreateDateTime(DMY2Date(5, 1, 2026), 120000T), 0, '<Month Text>'), 'Januar');
    end;

    [Test]
    procedure GermanFormat4_Length()
    begin
        GlobalLanguage(1031);
        Check(Format(DMY2Date(5, 1, 2026), 20, 4), '      Januar 5, 2026');
    end;

    [Test]
    procedure DanishDecember()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 12, 2026), 0, 4), 'december 5, 2026');
    end;

    [Test]
    procedure DanishMarch()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(15, 3, 2024), 0, '<Month Text,3>'), 'mar');
    end;

    [Test]
    procedure DutchFormat7()
    begin
        GlobalLanguage(1043);
        Check(Format(DMY2Date(15, 3, 2024), 0, 7), 'mrt 15, 2024');
    end;

    [Test]
    procedure SpanishFormat7()
    begin
        GlobalLanguage(3082);
        Check(Format(DMY2Date(15, 3, 2024), 0, 7), 'mar 15, 2024');
    end;

    [Test]
    procedure UndefinedDate()
    begin
        GlobalLanguage(1030);
        Check(Format(0D, 0, '<Weekday Text>'), '');
    end;

    [Test]
    procedure EnglishMonthText()
    begin
        GlobalLanguage(1033);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text,20>'), 'January             ');
    end;

    [Test]
    procedure Report_DanishMarch()
    var
        H: Codeunit "MWN Report Log";
    begin
        Check(H.RunIn(1030, DMY2Date(15, 3, 2024), '<Month Text>'), 'marts');
    end;

    [Test]
    procedure Report_FrenchTuesday()
    var
        H: Codeunit "MWN Report Log";
    begin
        Check(H.RunIn(1036, DMY2Date(6, 8, 2024), '<Weekday Text,2>'), 'ma');
    end;

    [Test]
    procedure Report_GermanJanuary()
    var
        H: Codeunit "MWN Report Log";
    begin
        Check(H.RunIn(1031, DMY2Date(5, 1, 2026), '<Month Text>'), 'Januar');
    end;

    [Test]
    procedure Report_DutchDecember()
    var
        H: Codeunit "MWN Report Log";
    begin
        Check(H.RunIn(2067, DMY2Date(25, 12, 2024), '<Month Text> <Weekday Text>'), 'december woensdag');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('[%1] instead of [%2]', Actual, Expected);
    end;
}

// The shapes no corpus test measures; main and the change refuse them.
codeunit 59412 "MWN Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Format7_1030()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), '');
    end;

    [Test]
    procedure Format7_1044()
    begin
        GlobalLanguage(1044);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), '');
    end;

    [Test]
    procedure Format7_1053()
    begin
        GlobalLanguage(1053);
        Check(Format(DMY2Date(5, 1, 2026), 0, 7), '');
    end;

    [Test]
    procedure Format4_Italian()
    begin
        GlobalLanguage(1040);
        Check(Format(DMY2Date(5, 1, 2026), 0, 4), '');
    end;

    [Test]
    procedure MonthText_Dutch()
    begin
        GlobalLanguage(1043);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text>'), '');
    end;

    [Test]
    procedure MonthText_Finnish()
    begin
        GlobalLanguage(1035);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text>'), '');
    end;

    [Test]
    procedure MonthText_Width5()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text,5>'), '');
    end;

    [Test]
    procedure MonthText_Width0()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text,0>'), '');
    end;

    [Test]
    procedure MonthText_Width21()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 0, '<Month Text,21>'), '');
    end;

    [Test]
    procedure Format4_Length20()
    begin
        GlobalLanguage(1030);
        Check(Format(DMY2Date(5, 1, 2026), 20, 4), '');
    end;

    [Test]
    procedure MonthText_DateTime()
    begin
        GlobalLanguage(1030);
        Check(Format(CreateDateTime(DMY2Date(5, 1, 2026), 120000T), 0, '<Month Text>'), '');
    end;

    [Test]
    procedure GermanWednesday_DateTime()
    begin
        GlobalLanguage(1031);
        Check(Format(CreateDateTime(DMY2Date(13, 3, 2024), 120000T), 0, '<Weekday Text>'), '');
    end;

    [Test]
    procedure GermanWednesday_ClosingDate()
    begin
        GlobalLanguage(1031);
        Check(Format(ClosingDate(DMY2Date(13, 3, 2024)), 0, '<Weekday Text>'), '');
    end;

    [Test]
    procedure MonthText_ClosingDate()
    begin
        GlobalLanguage(1030);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Month Text>'), '');
    end;

    [Test]
    procedure Closing_Alone()
    begin
        GlobalLanguage(1030);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Closing>'), '');
    end;

    [Test]
    procedure ClosingMonthText_Blank()
    begin
        GlobalLanguage(1030);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, '<Closing> <Month Text>'), '');
    end;

    [Test]
    procedure Format4_ClosingDate()
    begin
        GlobalLanguage(1030);
        Check(Format(ClosingDate(DMY2Date(15, 3, 2024)), 0, 4), '');
    end;

    [Test]
    procedure Report_DanishJanuary()
    var
        H: Codeunit "MWN Report Log";
    begin
        Check(H.RunIn(1030, DMY2Date(5, 1, 2026), '<Month Text>'), '');
    end;

    [Test]
    procedure Report_DanishJanuary4()
    var
        H: Codeunit "MWN Report Log";
    begin
        Check(H.RunIn(1030, DMY2Date(5, 1, 2026), '<Standard Format,4>'), '');
    end;

    [Test]
    procedure Report_GermanSunday()
    var
        H: Codeunit "MWN Report Log";
    begin
        Check(H.RunIn(1031, DMY2Date(17, 3, 2024), '<Weekday Text>'), '');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('[%1] instead of [%2]', Actual, Expected);
    end;
}
