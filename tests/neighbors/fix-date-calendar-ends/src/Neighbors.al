// Neighbors of the calendar ends (al-runner issues 10798 and 8084, corpus PR 2002 CalcDateFormulaOverflow.al): the literals
// 00010101D and 00010102D, and CalcDate with a DateFormula past 9999-12-31 or below 0001-01-02. Each test is one shape next to
// the measured ones: the other literal, other sources of the same day, each unit, the controls in range, the shapes still
// refused (a step of 2, a closing date, the text overload of a quarter, two terms, the weekday unit).
codeunit 50490 "DCE Same"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure ExpectDateInvalid()
    begin
        Check(GetLastErrorCode(), 'DateInvalid');
        Check(GetLastErrorText(), 'The date is not valid.');
    end;

    local procedure Formula(Text: Text; Base: Date): Date
    var
        DF: DateFormula;
    begin
        Evaluate(DF, Text);
        exit(CalcDate(DF, Base));
    end;

    local procedure PastEnd(Text: Text; Base: Date)
    var
        D: Date;
    begin
        asserterror D := Formula(Text, Base);
        ExpectDateInvalid();
    end;

    [Test]
    procedure Formula_Year_PastLastDay_AlreadyServed()
    begin
        PastEnd('<1Y>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_InRange_ReturnsTheDate()
    begin
        Check(Format(Formula('<1D>', DMY2Date(15, 12, 9999)), 0, 9), '9999-12-16');
        Check(Format(Formula('<1W>', DMY2Date(15, 12, 9999)), 0, 9), '9999-12-22');
        Check(Format(Formula('<1M>', DMY2Date(15, 11, 9999)), 0, 9), '9999-12-15');
        Check(Format(Formula('<CM>', DMY2Date(15, 12, 9999)), 0, 9), '9999-12-31');
        Check(Format(Formula('<1Y>', DMY2Date(31, 12, 9998)), 0, 9), '9999-12-31');
    end;

    [Test]
    procedure Literal_00010103D_Assign()
    var
        D: Date;
    begin
        D := 00010103D;
        Check(Format(D, 0, 9), '0001-01-03');
    end;

    [Test]
    procedure Literal_00010101D_Format_AlreadyRaised()
    begin
        asserterror Check(Format(00010101D, 0, 9), '');
        ExpectDateInvalid();
    end;

    [Test]
    procedure Literal_00010101D_ArithmeticOperand_AlreadyRaised()
    var
        D: Date;
    begin
        asserterror D := 00010101D - 1;
        ExpectDateInvalid();
    end;

    [Test]
    procedure Literal_ValidNeighbors_Assign()
    var
        D: Date;
    begin
        D := 00010104D;
        Check(Format(D, 0, 9), '0001-01-04');
        D := 99991231D;
        Check(Format(D, 0, 9), '9999-12-31');
        D := 0D;
        Check(Format(D, 0, 9), '');
    end;

    [Test]
    procedure Dmy2Date_Day2_StaysValid()
    var
        D: Date;
    begin
        D := DMY2Date(2, 1, 1);
        Check(Format(D, 0, 9), '0001-01-02');
    end;

    [Test]
    procedure Formula_MinusDay_From00010103_InRange()
    begin
        Check(Format(Formula('<-1D>', DMY2Date(3, 1, 1)), 0, 9), '0001-01-02');
    end;

    [Test]
    procedure Text_MinusDay_From00010102_AlreadyRaised()
    var
        D: Date;
    begin
        asserterror D := CalcDate('<-1D>', DMY2Date(2, 1, 1));
        ExpectDateInvalid();
    end;
}

codeunit 50491 "DCE Served"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure ExpectDateInvalid()
    begin
        Check(GetLastErrorCode(), 'DateInvalid');
        Check(GetLastErrorText(), 'The date is not valid.');
    end;

    local procedure Formula(Text: Text; Base: Date): Date
    var
        DF: DateFormula;
    begin
        Evaluate(DF, Text);
        exit(CalcDate(DF, Base));
    end;

    local procedure PastEnd(Text: Text; Base: Date)
    var
        D: Date;
    begin
        asserterror D := Formula(Text, Base);
        ExpectDateInvalid();
    end;

    [Test]
    procedure Formula_MinusDay_From00010102()
    begin
        PastEnd('<-1D>', DMY2Date(2, 1, 1));
    end;

    [Test]
    procedure Literal_00010101D_Assign()
    var
        D: Date;
    begin
        asserterror D := 00010101D;
        ExpectDateInvalid();
    end;

    [Test]
    procedure Literal_00010102D_Assign()
    var
        D: Date;
    begin
        asserterror D := 00010102D;
        ExpectDateInvalid();
    end;

    [Test]
    procedure Formula_Day_PastLastDay()
    begin
        PastEnd('<1D>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_Week_PastLastDay()
    begin
        PastEnd('<1W>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_Month_PastLastDay()
    begin
        PastEnd('<1M>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_Quarter_PastLastDay()
    begin
        PastEnd('<1Q>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_EndOfMonthPlusDay_PastLastDay()
    begin
        PastEnd('<CM+1D>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_Month_FromMidDecember_Past()
    begin
        PastEnd('<1M>', DMY2Date(15, 12, 9999));
    end;

    [Test]
    procedure Formula_Quarter_FromMidDecember_Past()
    begin
        PastEnd('<1Q>', DMY2Date(15, 12, 9999));
    end;
}

codeunit 50492 "DCE Refused"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure ExpectDateInvalid()
    begin
        Check(GetLastErrorCode(), 'DateInvalid');
        Check(GetLastErrorText(), 'The date is not valid.');
    end;

    local procedure Formula(Text: Text; Base: Date): Date
    var
        DF: DateFormula;
    begin
        Evaluate(DF, Text);
        exit(CalcDate(DF, Base));
    end;

    local procedure PastEnd(Text: Text; Base: Date)
    var
        D: Date;
    begin
        asserterror D := Formula(Text, Base);
        ExpectDateInvalid();
    end;

    [Test]
    procedure Formula_StepOfTwo_PastLastDay_StillRefused()
    begin
        PastEnd('<2D>', DMY2Date(30, 12, 9999));
    end;

    [Test]
    procedure Formula_Weekday_PastLastDay_StillRefused()
    begin
        PastEnd('<WD1>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_TwoTerms_PastLastDay_StillRefused()
    begin
        PastEnd('<1D+1D>', DMY2Date(31, 12, 9999));
    end;

    [Test]
    procedure Formula_FromClosingDate_PastLastDay_StillRefused()
    begin
        PastEnd('<1D>', ClosingDate(DMY2Date(31, 12, 9999)));
    end;

    [Test]
    procedure Text_Quarter_PastLastDay_StillRefused()
    var
        D: Date;
    begin
        asserterror D := CalcDate('<1Q>', DMY2Date(31, 12, 9999));
        ExpectDateInvalid();
    end;

    [Test]
    procedure Formula_MinusTwoDays_From00010102_StillRefused()
    begin
        PastEnd('<-2D>', DMY2Date(2, 1, 1));
    end;

    [Test]
    procedure Formula_PlusDay_From00010102_StillRefused()
    begin
        Check(Format(Formula('<1D>', DMY2Date(2, 1, 1)), 0, 9), '0001-01-03');
    end;
}
