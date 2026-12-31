table 78940 "EFN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'First,Second'; }
        field(3; Num; Integer) { }
        field(4; At; DateTime) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 78941 "EFN Cells"
{
    Subtype = Test;

    var
        GlobalNum: Integer;

    [Test]
    procedure LocalFormat1()
    var
        V: Integer;
    begin
        Check(Evaluate(V, '18', 1), Format(V), '18');
    end;

    [Test]
    procedure GlobalFormat2()
    begin
        Check(Evaluate(GlobalNum, '18', 2), Format(GlobalNum), '18');
    end;

    [Test]
    procedure FieldFormat1()
    var
        R: Record "EFN Row";
    begin
        Check(Evaluate(R.Num, '18', 1), Format(R.Num), '18');
    end;

    [Test]
    procedure ArrayElementFormat1()
    var
        V: array[2] of Integer;
    begin
        Check(Evaluate(V[2], '18', 1), Format(V[2]), '18');
    end;

    [Test]
    procedure VarParameterFormat2()
    var
        V: Integer;
    begin
        Into(V, 2);
        Check(true, Format(V), '18');
    end;

    [Test]
    procedure StatementFormat1()
    var
        V: Integer;
    begin
        Evaluate(V, '18', 1);
        Check(true, Format(V), '18');
    end;

    [Test]
    procedure FieldRefFormat1()
    var
        RRef: RecordRef;
        FRef: FieldRef;
    begin
        RRef.Open(Database::"EFN Row");
        FRef := RRef.Field(3);
        Check(Evaluate(FRef, '18', 1), Format(FRef.Value), '18');
    end;

    [Test]
    procedure CaptionOptionFieldFormat1()
    var
        R: Record "EFN Row";
    begin
        Check(Evaluate(R.Kind, 'Second', 1), Format(R.Kind), 'Second');
    end;

    [Test]
    procedure PlatformOptionFormat1()
    var
        T: TextEncoding;
    begin
        Check(Evaluate(T, 'UTF8', 1), 'x', 'x');
    end;

    [Test]
    procedure Format3()
    var
        V: Integer;
    begin
        Check(Evaluate(V, '18', 3), Format(V), '18');
    end;

    [Test]
    procedure GermanFormat1()
    var
        V: Integer;
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(V, '18', 1);
        GlobalLanguage(1033);
        Check(Ok, Format(V), '18');
    end;

    [Test]
    procedure RecordIdNameFormat1()
    var
        Id: RecordId;
    begin
        Check(Evaluate(Id, 'Name', 1), 'x', 'x');
    end;

    [Test]
    procedure DurationUnmeasuredTextFormat2()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, '1.5 days', 2), 'x', 'x');
    end;

    [Test]
    procedure DurationNameFormat0()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, 'Name', 0), 'x', 'x');
    end;

    [Test]
    procedure DurationNameFormat2()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, 'Name', 2), 'x', 'x');
    end;

    [Test]
    procedure DurationPairsFormat2()
    var
        D: Duration;
    begin
        Check(Evaluate(D, '1 0 2 3', 2), Format(D / 1, 0, 9), '93600000');
    end;

    [Test]
    procedure DateShortWithTimeFormat1()
    var
        D: Date;
    begin
        Check(Evaluate(D, '10/16/26 12:00 PM', 1), Format(D, 0, 9), '2026-10-16');
    end;

    [Test]
    procedure DateShortNoTimeFormat2()
    var
        D: Date;
    begin
        Check(Evaluate(D, '10/16/26', 2), Format(D, 0, 9), '2026-10-16');
    end;

    [Test]
    procedure GermanRegionIntegerFormat1()
    var
        Rep: Report "EFN Region";
    begin
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Check(true, Rep.Read(), 'true 18');
    end;

    [Test]
    procedure EmptyTextEncodingFormat1()
    var
        V: TextEncoding;
    begin
        Check(Evaluate(V, '', 1), 'x', 'x');
    end;

    [Test]
    procedure EmptyTableConnectionTypeFormat1()
    var
        V: TableConnectionType;
    begin
        Check(Evaluate(V, '', 1), 'x', 'x');
    end;

    [Test]
    procedure EmptyExecutionModeFormat1()
    var
        V: ExecutionMode;
    begin
        Check(Evaluate(V, '', 1), 'x', 'x');
    end;

    [Test]
    procedure EmptyIsolationLevelFormat1()
    var
        V: IsolationLevel;
    begin
        Check(Evaluate(V, '', 1), 'x', 'x');
    end;

    [Test]
    procedure EmptyClientTypeFormat0()
    var
        V: ClientType;
    begin
        Check(Evaluate(V, ''), Format(V), 'Current');
    end;

    [Test]
    procedure RecordIdNameFormat0()
    var
        Id: RecordId;
    begin
        Check(Evaluate(Id, 'Name', 0), Format(Id), 'x');
    end;

    [Test]
    procedure DurationHourThenBlankFormat0()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, '2h ', 0), 'x', 'x');
    end;

    [Test]
    procedure DurationSignedWordsFormat0()
    begin
        CheckDuration('- 2 hours', 0, '-7200000');
    end;

    [Test]
    procedure DurationPointDaysFormat0()
    begin
        CheckDuration('1.5 days', 0, '129600000');
    end;

    [Test]
    procedure DurationTwoNumbersFormat0()
    begin
        CheckDuration('1 4', 0, '100800000');
    end;

    [Test]
    procedure DurationTwoNumbersFormat2()
    begin
        CheckDuration('1 4', 2, '60000');
    end;

    [Test]
    procedure DurationThreeNumbersFormat0()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, '1 0 2', 0), 'x', 'x');
    end;

    [Test]
    procedure DurationThreeNumbersFormat2()
    begin
        CheckDuration('1 0 2', 2, '93600000');
    end;

    [Test]
    procedure DurationHourReachesDayFormat2()
    begin
        CheckDurationFalse('1 0 25 2');
    end;

    [Test]
    procedure DurationCodeTenFormat2()
    begin
        CheckDurationFalse('1 0 2 10');
    end;

    [Test]
    procedure DurationFractionOfDaysFormat2()
    begin
        CheckDurationFalse('1.5 0 1 2');
    end;

    [Test]
    procedure DurationCodeSevenWithOneFormat2()
    begin
        CheckDurationFalse('1 7 1 0');
    end;

    [Test]
    procedure DurationFiveNumbersFormat2()
    begin
        CheckDurationFalse('1 0 2 3 4');
    end;

    [Test]
    procedure DurationLeadingZeroFormat2()
    begin
        CheckDurationFalse('1 0 05 2');
    end;

    [Test]
    procedure DurationQuestionMarkFormat2()
    begin
        CheckDurationFalse('?');
    end;

    [Test]
    procedure DurationExponentFormat2()
    begin
        CheckDurationFalse('1e3');
    end;

    [Test]
    procedure GermanGlobalDateTimeFormat1()
    begin
        Report.Run(Report::"EFN Region Global", false);
    end;

    [Test]
    procedure GermanArrayDateTimeFormat1()
    begin
        Report.Run(Report::"EFN Region Array", false);
    end;

    [Test]
    procedure GermanFieldDateTimeFormat2()
    begin
        Report.Run(Report::"EFN Region Field", false);
    end;

    [Test]
    procedure GermanGlobalDateFormat1()
    begin
        Report.Run(Report::"EFN Region Global Date", false);
    end;

    local procedure CheckDurationFalse(Input: Text)
    var
        D: Duration;
    begin
        Check(not Evaluate(D, Input, 2), 'x', 'x');
    end;

    local procedure CheckDuration(Input: Text; FormatNo: Integer; Expected: Text)
    var
        D: Duration;
    begin
        Check(Evaluate(D, Input, FormatNo), Format(D / 1, 0, 9), Expected);
    end;

    local procedure Into(var V: Integer; F: Integer)
    begin
        Evaluate(V, '18', F);
    end;

    local procedure Check(Ok: Boolean; Actual: Text; Expected: Text)
    begin
        if not Ok then
            Error('false');
        if Actual <> Expected then
            Error('got %1', Actual);
    end;
}
