// Shapes next to the texts a DateTime or Date control reads (assumption `testpage-typed-date-text`, corpus PR 2681). Each test
// expects what BC 28.5 answers there, except two that expect main's answer because the change must not
// reach them although BC does something else: Unchanged_FirstDayWithATime and VariantHoldingText_Time_Unchanged.
table 70340 "NB DT Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Dt; DateTime) { }
        field(3; Dat; Date) { }
        field(4; Validated; Integer) { }
        field(5; "Dt Val"; DateTime)
        {
            trigger OnValidate()
            begin
                Validated += 1;
            end;
        }
    }

    keys
    {
        key(PK; "No.") { }
    }
}

page 70341 "NB DT Card"
{
    PageType = Card;
    SourceTable = "NB DT Row";

    layout
    {
        area(Content)
        {
            field(DtVarCtl; DtVar) { }
            field(DateVarCtl; DateVar) { }
            field(ClosingCtl; ClosingVar) { ClosingDates = true; }
            field(TimeVarCtl; TimeVar) { }
            field(DurationVarCtl; DurationVar) { }
            field(StoredCtl; Format(DtVar, 0, 9)) { }
            field(DtCtl; Rec.Dt) { }
            field(DatCtl; Rec.Dat) { }
            field(DtValCtl; Rec."Dt Val") { }
            field(ValidatedCtl; Rec.Validated) { }
        }
    }

    var
        DtVar: DateTime;
        DateVar: Date;
        ClosingVar: Date;
        TimeVar: Time;
        DurationVar: Duration;
}

page 70342 "NB DT List"
{
    PageType = List;
    SourceTable = "NB DT Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(DtCtl; Rec.Dt) { }
                field(DatCtl; Rec.Dat) { }
            }
        }
    }
}

page 70343 "NB DT Dialog"
{
    PageType = StandardDialog;

    layout
    {
        area(Content)
        {
            field(DtVarCtl; DtVar) { }
            field(DateVarCtl; DateVar) { }
            field(ClosingCtl; ClosingVar) { ClosingDates = true; }
            field(TimeVarCtl; TimeVar) { }
            field(DurationVarCtl; DurationVar) { }
            field(StoredCtl; Format(DtVar, 0, 9)) { }
        }
    }

    var
        DtVar: DateTime;
        DateVar: Date;
        ClosingVar: Date;
        TimeVar: Time;
        DurationVar: Duration;
}

report 70344 "NB DT Request"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(DtVarCtl; DtVar) { }
                field(DateVarCtl; DateVar) { }
            }
        }
    }

    var
        DtVar: DateTime;
        DateVar: Date;
}

codeunit 70345 "NB DT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        TypedText: Text;
        ExpectedText: Text;

    [Test]
    procedure Read_TwoDigitYear27()
    begin
        CardReads('02/04/27 05:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Read_TwoDigitYear49()
    begin
        CardReads('02/04/49 05:06 PM', '2/4/2049 5:06 PM');
    end;

    [Test]
    procedure Read_TwoDigitYear50()
    begin
        CardReads('02/04/50 05:06 PM', '2/4/1950 5:06 PM');
    end;

    [Test]
    procedure Read_OneDigitYear()
    begin
        CardReads('02/04/7 05:06 PM', '2/4/2007 5:06 PM');
    end;

    [Test]
    procedure Read_FourDigitYearBelow1000()
    begin
        CardReads('02/04/0027 05:06 PM', '2/4/0027 5:06 PM');
    end;

    [Test]
    procedure Read_NoTime()
    begin
        CardReads('02/04/2027', '2/4/2027 12:00 AM');
    end;

    [Test]
    procedure Read_24Hour()
    begin
        CardReads('02/04/2027 17:06', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Read_FourDigitsTime()
    begin
        CardReads('02/04/27 1706', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Read_NoBlankBeforePm()
    begin
        CardReads('02/04/2027 5:06pm', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Read_Dashes()
    begin
        CardReads('02-04-27 05:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Read_Dots()
    begin
        CardReads('02.04.2027 05:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Read_IsoDate()
    begin
        CardReads('2027-02-04', '2/4/2027 12:00 AM');
    end;

    [Test]
    procedure Read_LeapDay()
    begin
        CardReads('02/29/28 05:06 PM', '2/29/2028 5:06 PM');
    end;

    [Test]
    procedure Read_WordT()
    begin
        CardReads('t', Format(Today, 0, '<Month>/<Day>/<Year4>') + ' 12:00 AM');
    end;

    [Test]
    procedure Read_WordWorkdateWithTime()
    begin
        CardReads('w 17:06', Format(WorkDate(), 0, '<Month>/<Day>/<Year4>') + ' 5:06 PM');
    end;

    [Test]
    procedure Unchanged_ShownForm()
    begin
        CardReads('2/4/2027 5:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Unchanged_ShownFormSeconds()
    begin
        CardReads('2/4/2027 5:06:07 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Unchanged_Empty()
    begin
        CardReads('', '');
    end;

    [Test]
    procedure Refused_DayThatDoesNotExist()
    begin
        CardRefuses('02/30/27 05:06 PM', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_DayOfFourDigitYear()
    begin
        CardRefuses('02/30/2027 05:06 PM', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_Hour25()
    begin
        CardRefuses('02/04/27 25:00', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_Hour13Pm()
    begin
        CardRefuses('02/04/27 13:00 PM', 'The date is not valid.');
    end;

    [Test]
    procedure Refused_LongEntryIsShortened()
    begin
        CardRefuses('02/30/2027 05:06:07 PM', 'Your entry of ''02/30/20...06:07 PM''');
    end;

    [Test]
    procedure Unchanged_TimeWithoutDate()
    begin
        CardRefuses('05:06 PM', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_YearFirstSlashes()
    begin
        CardRefuses('2027/02/04', 'The date is not valid.');
    end;

    [Test]
    procedure Read_ZeroDateTime()
    begin
        CardReads('1/1/0001 12:00 AM', '');
    end;

    [Test]
    procedure Unchanged_ThreeBlanksBeforeTime()
    begin
        CardReads('2/4/2027   5:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Unchanged_NarrowNoBreakSpaceBeforePm()
    var
        Space: Char;
    begin
        Space := 8239;
        CardReads('2/4/2027 5:06' + Format(Space) + 'PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Unchanged_FirstDayWithATime()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        asserterror Card.DtVarCtl.SetValue('1/1/0001 5:06 PM');
        Contains(GetLastErrorText(), 'date');
    end;

    [Test]
    procedure Card_TableField()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DtCtl.SetValue('02/04/27 05:06 PM');
        Same(Card.DtCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Card_TableFieldOnValidate_RunsOnce()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DtValCtl.SetValue('02/04/27 05:06 PM');
        Same(Card.DtValCtl.Value() + '|' + Card.ValidatedCtl.Value(), '2/4/2027 5:06 PM|1');
    end;

    [Test]
    procedure Card_TableFieldRefused_KeepsRow()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        asserterror Card.DtCtl.SetValue('02/30/27 05:06 PM');
        Contains(GetLastErrorText(), 'evaluated into type DateTime. (Select Refresh to discard errors)');
    end;

    [Test]
    procedure List_TableField()
    var
        List: TestPage "NB DT List";
    begin
        Initialize();
        List.OpenEdit();
        List.First();
        List.DtCtl.SetValue('02/04/27 05:06 PM');
        Same(List.DtCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Dialog_NoSourceTable()
    var
        Dialog: TestPage "NB DT Dialog";
    begin
        Initialize();
        Dialog.OpenEdit();
        Dialog.DtVarCtl.SetValue('02/04/27 05:06 PM');
        Same(Dialog.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure ValueAssignment()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DtVarCtl.Value := '02/04/27 05:06 PM';
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure CodeArgument()
    var
        Card: TestPage "NB DT Card";
        Typed: Code[20];
    begin
        OpenCard(Card);
        Typed := '02/04/27 05:06 PM';
        Card.DtVarCtl.SetValue(Typed);
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure TypedArgument_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DtVarCtl.SetValue(CreateDateTime(20270204D, 170600T));
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure VariantHoldingDateTime_Unchanged()
    var
        Card: TestPage "NB DT Card";
        Typed: Variant;
    begin
        OpenCard(Card);
        Typed := CreateDateTime(20270204D, 170600T);
        Card.DtVarCtl.SetValue(Typed);
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure VariantHoldingText_Time_Unchanged()
    var
        Card: TestPage "NB DT Card";
        Typed: Variant;
    begin
        OpenCard(Card);
        Typed := '5:06:00 PM';
        Card.TimeVarCtl.SetValue(Typed);
        Same(Card.TimeVarCtl.Value(), '5:06:00 PM');
    end;

    [Test]
    procedure Language1031_Reads()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        Card.DtVarCtl.SetValue('02/04/27 05:06 PM');
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Language1031_ShownForm_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        Card.DtVarCtl.SetValue('2/4/2027 5:06 PM');
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Language1030_DateYear30_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        Card.DateVarCtl.SetValue('02/04/30');
        Same(Card.DateVarCtl.Value(), '2/4/2030');
    end;

    [Test]
    procedure Date_Year30_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DateVarCtl.SetValue('02/04/30');
        Same(Card.DateVarCtl.Value(), '2/4/2030');
    end;

    [Test]
    procedure Date_Year31()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DateVarCtl.SetValue('02/04/31');
        Same(Card.DateVarCtl.Value(), '2/4/2031');
    end;

    [Test]
    procedure Date_Year49()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DateVarCtl.SetValue('02/04/49');
        Same(Card.DateVarCtl.Value(), '2/4/2049');
    end;

    [Test]
    procedure Date_Year50_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DateVarCtl.SetValue('02/04/50');
        Same(Card.DateVarCtl.Value(), '2/4/1950');
    end;

    [Test]
    procedure Date_TableField_Year31()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DatCtl.SetValue('02/04/31');
        Same(Card.DatCtl.Value(), '2/4/2031');
    end;

    [Test]
    procedure ClosingDates_Year31()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.ClosingCtl.SetValue('02/04/31');
        Same(Card.ClosingCtl.Value(), '2/4/2031');
    end;

    [Test]
    procedure Date_FourDigitYear_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DateVarCtl.SetValue('02/04/2031');
        Same(Card.DateVarCtl.Value(), '2/4/2031');
    end;

    [Test]
    procedure Date_BadDay_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        asserterror Card.DateVarCtl.SetValue('02/30/31');
        Contains(GetLastErrorText(), 'The format of the Date ''02/30/31'' does not match');
    end;

    [Test]
    procedure Time_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.TimeVarCtl.SetValue('5:06 PM');
        Same(Card.TimeVarCtl.Value(), '5:06:00 PM');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPage()
    begin
        GlobalLanguage(1033);
        TypedText := '02/04/27 05:06 PM';
        Report.Run(Report::"NB DT Request");
        Same(ExpectedText, '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure AssertEquals_ComparesShownText()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DtVarCtl.SetValue('02/04/27 05:06 PM');
        Card.DtVarCtl.AssertEquals('2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Refused_BadDayAndPmHour13()
    begin
        CardRefuses('02/30/27 13:00 PM', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_PmHour13AndMinute60()
    begin
        CardRefuses('02/04/27 13:60 PM', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Read_OneDigitYear_Dashes()
    begin
        CardReads('2-4-7 5:06 PM', '2/4/2007 5:06 PM');
    end;

    [Test]
    procedure Read_ThreeDigitYear_Dots()
    begin
        CardReads('2.4.027 5:06 PM', '2/4/0027 5:06 PM');
    end;

    [Test]
    procedure Unchanged_HourPmWithoutDate()
    begin
        CardRefuses('5 PM', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_LetterAWithoutDate()
    begin
        CardRefuses('5:06 A', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_FiveDigitYear_Dashes()
    begin
        CardRefuses('2-4-02027 5:06 PM', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_IsoWithT()
    begin
        CardRefuses('2027-02-04T17:06', 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_Iso()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        Card.DtVarCtl.SetValue('2027-02-04');
        Same(Card.DtVarCtl.Value(), '2/4/2027 12:00 AM');
    end;

    [Test]
    procedure Language1031_Dots()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        Card.DtVarCtl.SetValue('02.04.2027');
        Same(Card.DtVarCtl.Value(), '2/4/2027 12:00 AM');
    end;

    [Test]
    procedure Language1031_FourDigitsTime()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        Card.DtVarCtl.SetValue('02/04/27 1706');
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Language1030_DateBadDayYear31_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        asserterror Card.DateVarCtl.SetValue('02/30/31');
        Contains(GetLastErrorText(), '02/30/31');
    end;

    // Refused by main, so they run after the tests above.

    [Test]
    procedure Refused_Entry20_IsShortened()
    begin
        CardRefuses('02/04/12027 05:06 PM', 'Your entry of ''02/04/12...05:06 PM''');
    end;

    [Test]
    procedure Refused_Word()
    begin
        CardRefuses('noon', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_WordAfterDate()
    begin
        CardRefuses('02/04/27 noon', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_LetterPWithoutDate()
    begin
        CardRefuses('5:06 P', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_HourPWithoutDate()
    begin
        CardRefuses('5 P', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Language1031_Refused()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('02/30/27 05:06 PM');
        Contains(GetLastErrorText(), 'kann nicht in Typ DateTime ausgewertet werden.');
    end;

    [Test]
    procedure Language1031_Word_t()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('t');
        Contains(GetLastErrorText(), 'kann nicht in Typ DateTime ausgewertet werden.');
    end;

    [Test]
    procedure Language1031_Word_today()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('today');
        Contains(GetLastErrorText(), 'kann nicht in Typ DateTime ausgewertet werden.');
    end;

    [Test]
    procedure Language1031_Word_w()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('w');
        Contains(GetLastErrorText(), 'kann nicht in Typ DateTime ausgewertet werden.');
    end;

    [Test]
    procedure Language1031_Word_workdate()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('workdate');
        Contains(GetLastErrorText(), 'kann nicht in Typ DateTime ausgewertet werden.');
    end;

    [Test]
    procedure Language1031_TimeWithoutDate()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('05:06 PM');
        Contains(GetLastErrorText(), 'Das Datum ist ungültig.');
    end;

    [Test]
    procedure Refused_NoYear_BadMonth()
    begin
        CardRefuses('13/04', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_NoYear_BadDay()
    begin
        CardRefuses('2/32', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_DayAlone0()
    begin
        CardRefuses('0', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_DayAlone32()
    begin
        CardRefuses('32', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_DayAlone45()
    begin
        CardRefuses('45', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_BadMonth_HourAlone()
    begin
        CardRefuses('13/04/27 5 PM', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_BadDay_PmHour13Alone()
    begin
        CardRefuses('02/30/27 13 PM', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_Hour24Alone()
    begin
        CardRefuses('02/04/27 24', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_BadDay_TimeAfterT()
    begin
        CardRefuses('02/30/27T17:06', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_SixDigits_BadDay()
    begin
        CardRefuses('023027', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_DateWord_PmHour13()
    begin
        CardRefuses('t 13:00 PM', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_DateWord_Word()
    begin
        CardRefuses('t noon', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_SymbolFirst()
    begin
        CardRefuses('?', 'can''t be evaluated into type DateTime.');
    end;

    [Test]
    procedure Refused_ClosingLetter()
    begin
        CardRefuses('c', 'Cannot specify a closing date.');
    end;

    [Test]
    procedure Unchanged_ZerosBeforeYear()
    begin
        CardRefuses('2/4/02027', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_ClockWithoutDate()
    begin
        CardRefuses('17:06', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_NoYear_Hour24()
    begin
        CardRefuses('2/4 24', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_MonthName()
    begin
        CardRefuses('4 Feb 2027', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_YearInFront()
    begin
        CardRefuses('2027.02.04', 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_Word_noon()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('noon');
        Contains(GetLastErrorText(), 'kann nicht in Typ DateTime ausgewertet werden.');
    end;

    [Test]
    procedure Language1031_ClosingLetter()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('u');
        Contains(GetLastErrorText(), 'Hier kann kein Ultimodatum angegeben werden.');
    end;

    [Test]
    procedure Language1030_Word_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        asserterror Card.DtVarCtl.SetValue('noon');
        Contains(GetLastErrorText(), 'is not an acceptable value');
    end;

    [Test]
    procedure Language1030_TimeWithoutDate_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        asserterror Card.DtVarCtl.SetValue('05:06 PM');
        Contains(GetLastErrorText(), 'is not an acceptable value');
    end;

    [Test]
    procedure Unchanged_ClosingLetterWithSign()
    begin
        CardRefuses('c-5', 'is not an acceptable value');
    end;

    [Test]
    procedure Unchanged_ClosingDateWithTime()
    begin
        CardRefuses('c5 x', 'is not an acceptable value');
    end;

    [Test]
    procedure Unchanged_ClosingLetterBlankNoDay()
    begin
        CardRefuses('c 45', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_ClosingLetterBlankZero()
    begin
        CardRefuses('c 0', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_ClosingLetterNoYear()
    begin
        CardRefuses('c2/4', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_MonthName_Sept()
    begin
        CardRefuses('Sept 4 2027', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_MonthName_Febr()
    begin
        CardRefuses('Febr 4 2027', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_DayAndMonthName()
    begin
        CardRefuses('Thu Feb 4 2027', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_MonthNameAfterDate()
    begin
        CardRefuses('02/04/27 dec', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_MonthNameInDate()
    begin
        CardRefuses('4-Dec-2027', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_LetterAFirst()
    begin
        CardRefuses('a 17:06', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_DayOfThreeDigitsWithLetter()
    begin
        CardRefuses('2/004x', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_WordNotMeasured()
    begin
        CardRefuses('hello', 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_ClosingLetterBlankNoDay_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('u 45');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_Month_Dez_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('Dez 4 2027');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_Month_Mai_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('Mai 4 2027');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_Month_Maerz_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('März 4 2027');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_DayThenMonth_Dez_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('4 Dez 2027');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_Month_Okt_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('Okt 5');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_MonthAlone_Dez_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('Dez');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Language1031_WeekdayMonth_Unchanged()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        asserterror Card.DtVarCtl.SetValue('Do Dez 4 2027');
        Contains(GetLastErrorText(), 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_ClockThenLetterT()
    begin
        CardRefuses('5:06 T', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_LetterTThenHour()
    begin
        CardRefuses('02/04/27 T 5', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_FourDigitsThenSignBetweenNumbers()
    begin
        CardRefuses('1304 5-6', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_SignNotMeasured()
    begin
        CardRefuses('+5', 'The date is not valid.');
    end;

    [Test]
    procedure Unchanged_FourDigitsTwoNumbersThenClock()
    begin
        CardRefuses('1304 5 6 17:06', 'The date is not valid.');
    end;

    // Refused by main.

    [Test]
    procedure Refused_Entry24_IsShortened()
    begin
        CardRefuses('02/30/27 05:06:07.123 PM', 'Your entry of ''02/30/27...7.123 PM''');
    end;

    [Test]
    procedure Refused_PmHour13_Entry22_IsShortened()
    begin
        CardRefuses('02/04/2027 13:00:00 PM', 'Your entry of ''02/04/20...00:00 PM''');
    end;

    // Refused by the runner, so they run last.

    [Test]
    procedure NotModelled_HourAlone()
    begin
        CardReads('02/04/27 5 PM', '2/4/2027 5:00 PM');
    end;

    [Test]
    procedure NotModelled_SixDigits()
    begin
        CardReads('020427 05:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure NotModelled_TimeAfterT()
    begin
        CardReads('02/04/27T17:06', '2/4/2027 12:00 AM');
    end;

    [Test]
    procedure NotModelled_NoYear()
    begin
        CardReads('02/04 05:06 PM', '2/4/' + Format(Date2DMY(WorkDate(), 3)) + ' 5:06 PM');
    end;

    [Test]
    procedure NotModelled_LetterP()
    begin
        CardReads('02/04/27 5:06 P', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure NotModelled_MixedSeparators()
    begin
        CardReads('02/04-27 05:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure ThreeBlanksBeforeTime_TwoDigitYear()
    begin
        CardReads('2/4/27   5:06 PM', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Regrouped_Day()
    begin
        CardReads('02/004/27 05:06 PM', '2/27/0004 5:06 PM');
    end;

    [Test]
    procedure Regrouped_Minute()
    begin
        CardReads('02/04/27 5:006 PM', '2/4/2027 5:00 PM');
    end;

    [Test]
    procedure VariantHoldingText_DateTime()
    var
        Card: TestPage "NB DT Card";
        Typed: Variant;
    begin
        OpenCard(Card);
        Typed := '2/4/2027 5:06 PM';
        asserterror Card.DtVarCtl.SetValue(Typed);
        Contains(GetLastErrorCode(), 'Conversion');
    end;

    [Test]
    procedure VariantHoldingText_Date()
    var
        Card: TestPage "NB DT Card";
        Typed: Variant;
    begin
        OpenCard(Card);
        Typed := '02/04/2027';
        asserterror Card.DateVarCtl.SetValue(Typed);
        Contains(GetLastErrorCode(), 'Conversion');
    end;

    [Test]
    procedure Language1030_TwoDigitYear()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        Card.DtVarCtl.SetValue('02/04/27 05:06 PM');
        Same(Card.DtVarCtl.Value(), '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure Language1030_DateYear31()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        Card.DateVarCtl.SetValue('02/04/31');
        Same(Card.DateVarCtl.Value(), '2/4/2031');
    end;

    [Test]
    procedure NotModelled_NoYear_Dash()
    begin
        CardReads('02-04', '2/4/' + Format(Date2DMY(WorkDate(), 3)) + ' 12:00 AM');
    end;

    [Test]
    procedure NotModelled_NoYear_Dot()
    begin
        CardReads('02.04 05:06 PM', '2/4/' + Format(Date2DMY(WorkDate(), 3)) + ' 5:06 PM');
    end;

    [Test]
    procedure NotModelled_LongMonth_Dashes()
    begin
        CardReads('002-04-27', '4/27/0002 12:00 AM');
    end;

    [Test]
    procedure NotModelled_LongDay_Dots()
    begin
        CardReads('02.004.27', '2/27/0004 12:00 AM');
    end;

    [Test]
    procedure NotModelled_HourAlone_Dashes()
    begin
        CardReads('02-04-27 5', '2/4/2027 5:00 AM');
    end;

    [Test]
    procedure NotModelled_HourAlone_Iso()
    begin
        CardReads('2027-02-04 5 PM', '2/4/2027 5:00 PM');
    end;

    [Test]
    procedure NotModelled_TimeAfterT_Dashes()
    begin
        CardReads('02-04-27T17:06', '2/4/2027 12:00 AM');
    end;

    [Test]
    procedure NotModelled_DayAlone()
    begin
        CardReads('5', Format(Date2DMY(WorkDate(), 2)) + '/5/' + Format(Date2DMY(WorkDate(), 3)) + ' 12:00 AM');
    end;

    [Test]
    procedure NotModelled_HourAlone_WordT()
    begin
        CardReads('t 5 PM', Format(Today(), 0, '<Month>/<Day>/<Year4>') + ' 5:00 PM');
    end;

    [Test]
    procedure NotModelled_SixDigits_FourDigitsTime()
    begin
        CardReads('020427 1706', '2/4/2027 5:06 PM');
    end;

    [Test]
    procedure NotModelled_HourAlone_Workdate()
    begin
        CardReads('workdate 5 PM', Format(WorkDate(), 0, '<Month>/<Day>/<Year4>') + ' 5:00 PM');
    end;

    [Test]
    procedure NotModelled_NoYear_FourDigitsTime()
    begin
        CardReads('02/04 1706', '2/4/' + Format(Date2DMY(WorkDate(), 3)) + ' 5:06 PM');
    end;

    [Test]
    procedure NotModelled_DateWordCutShort()
    begin
        CardReads('tod', Format(Today(), 0, '<Month>/<Day>/<Year4>') + ' 12:00 AM');
    end;

    [Test]
    procedure NotModelled_ClockAsDate()
    begin
        CardReads('5:06', '5/6/' + Format(Date2DMY(WorkDate(), 3)) + ' 12:00 AM');
    end;

    [Test]
    procedure Language1030_DayThatDoesNotExist()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        asserterror Card.DtVarCtl.SetValue('02/30/27 05:06 PM');
        Contains(GetLastErrorText(), '');
    end;

    [Test]
    procedure Language1031_Word_h()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1031);
        Card.DtVarCtl.SetValue('h');
        Same(Card.DtVarCtl.Value(), Format(Today(), 0, '<Month>/<Day>/<Year4>') + ' 12:00 AM');
    end;

    [Test]
    procedure NotModelled_DigitsWithLetters()
    begin
        CardReads('12abc', Format(Date2DMY(WorkDate(), 2)) + '/12/' + Format(Date2DMY(WorkDate(), 3)) + ' 12:00 AM');
    end;

    [Test]
    procedure NotModelled_WordWithNumber()
    begin
        CardReads('t1', Format(DWY2Date(2, 1, Date2DMY(WorkDate(), 3)), 0, '<Month>/<Day>/<Year4>') + ' 12:00 AM');
    end;

    [Test]
    procedure Language1030_FourDigitYear_DayThatDoesNotExist()
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        GlobalLanguage(1030);
        asserterror Card.DtVarCtl.SetValue('02/30/2027 5:06 PM');
        Contains(GetLastErrorText(), '02/30/2027');
    end;

    [Test]
    procedure NotModelled_WordWithSlashAndNumber()
    begin
        CardReads('t/1', Format(DWY2Date(2, 1, Date2DMY(WorkDate(), 3)), 0, '<Month>/<Day>/<Year4>') + ' 12:00 AM');
    end;

    [RequestPageHandler]
    procedure RequestHandler(var Request: TestRequestPage "NB DT Request")
    begin
        Request.DtVarCtl.SetValue(TypedText);
        ExpectedText := Request.DtVarCtl.Value();
        Request.Cancel().Invoke();
    end;

    local procedure Initialize()
    var
        Row: Record "NB DT Row";
    begin
        GlobalLanguage(1033);
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
    end;

    local procedure OpenCard(var Card: TestPage "NB DT Card")
    begin
        Initialize();
        Card.OpenEdit();
        Card.First();
    end;

    local procedure CardReads(Typed: Text; Expected: Text)
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        Card.DtVarCtl.SetValue(Typed);
        Same(Card.DtVarCtl.Value(), Expected);
    end;

    local procedure CardRefuses(Typed: Text; Expected: Text)
    var
        Card: TestPage "NB DT Card";
    begin
        OpenCard(Card);
        asserterror Card.DtVarCtl.SetValue(Typed);
        Contains(GetLastErrorText(), Expected);
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;

    local procedure Contains(Actual: Text; Expected: Text)
    begin
        if not Actual.Contains(Expected) then
            Error('expected [%1] in [%2]', Expected, Actual);
    end;
}
