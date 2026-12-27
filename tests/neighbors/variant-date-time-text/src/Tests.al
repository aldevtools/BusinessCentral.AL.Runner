table 78620 "VDT Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Stamp; DateTime) { }
        field(3; Clock; Time) { }
    }
}

codeunit 78621 "VDT Neighbors"
{
    Subtype = Test;

    [Test]
    procedure TimeFieldInVariant()
    var
        Row: Record "VDT Row";
        V: Variant;
    begin
        Row.Clock := 101112T;
        V := Row.Clock;
        Check(Format(Variant2Time(V), 0, 9), '10:11:12');
    end;

    [Test]
    procedure DateTimeFieldInVariant()
    var
        Row: Record "VDT Row";
        V: Variant;
    begin
        Row.Stamp := CreateDateTime(20250615D, 101112T);
        V := Row.Stamp;
        Check(Format(Variant2Date(V), 0, 9), '2025-06-15');
        Check(Format(Variant2Time(V), 0, 9), '10:11:12');
    end;

    [Test]
    procedure OptionInVariantIsNoDate()
    var
        V: Variant;
        O: Option A,B;
        D: Date;
    begin
        V := O;
        asserterror D := Variant2Date(V);
        Check(GetLastErrorCode(), 'InvalidType');
    end;

    [Test]
    procedure EvaluateIntoTimeField()
    var
        Row: Record "VDT Row";
    begin
        Evaluate(Row.Clock, '12.34');
        Check(Format(Row.Clock, 0, 9), '12:34:00');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1 <> %2', Actual, Expected);
    end;
}

// Its own codeunit: a refused test flags the tests after it in the same codeunit.
codeunit 78622 "VDT Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure BlankSeparatedSeconds()
    begin
        Read('12 34 56');
    end;

    [Test]
    procedure DashSeparatedSeconds()
    begin
        Read('12-34-56');
    end;

    [Test]
    procedure PointThenColon()
    begin
        Read('12.34:56');
    end;

    [Test]
    procedure PointAM()
    begin
        Read('12.34 AM');
    end;

    [Test]
    procedure DashPM()
    begin
        Read('12-34 PM');
    end;

    [Test]
    procedure PointSecondsPM()
    begin
        Read('12.34.56 PM');
    end;

    [Test]
    procedure DashMinuteOutOfRange()
    begin
        Read('12-60');
    end;

    [Test]
    procedure OneDigitMillisecond()
    begin
        Read('12.34.56.7');
    end;

    [Test]
    procedure FiveDigits()
    begin
        Read('12345');
    end;

    [Test]
    procedure PointTextWithFormat1()
    var
        T: Time;
    begin
        if Evaluate(T, '12.34', 1) then
            Error('read %1', Format(T, 0, 9));
    end;

    local procedure Read(S: Text)
    var
        T: Time;
    begin
        if Evaluate(T, S) then
            Error('read %1', Format(T, 0, 9))
        else
            Error('refused');
    end;
}
