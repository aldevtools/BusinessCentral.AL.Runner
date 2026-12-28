// One codeunit per shape: a refused test flags the tests after it in the same codeunit.
table 78630 "VDR Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Clock; Time) { }
    }
}

// The same clock reader after a date in a DateTime text.
codeunit 78631 "VDR DateTime Point"
{
    Subtype = Test;

    [Test]
    procedure DateTimePointClock()
    var
        DT: DateTime;
    begin
        if not Evaluate(DT, '06/15/25 12.34') then
            Error('refused');
        Error('read %1', Format(DT, 0, 9));
    end;
}

codeunit 78632 "VDR DateTime Trailing"
{
    Subtype = Test;

    [Test]
    procedure DateTimeTrailingPoint()
    var
        DT: DateTime;
    begin
        if Evaluate(DT, '06/15/25 12.') then
            Error('read %1', Format(DT, 0, 9));
    end;
}

codeunit 78633 "VDR DateTime 13 PM"
{
    Subtype = Test;

    [Test]
    procedure DateTimeStatement13PM()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 13:00 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78634 "VDR DateTime Clock Alone"
{
    Subtype = Test;

    [Test]
    procedure DateTimeClockAlone()
    var
        DT: DateTime;
    begin
        if Evaluate(DT, '9.05') then
            Error('read %1', Format(DT, 0, 9))
        else
            Error('refused');
    end;
}

// PM hours.
codeunit 78635 "VDR PM"
{
    Subtype = Test;

    [Test]
    procedure PmHours()
    var
        T: Time;
        Out: Text;
        S: Text;
    begin
        foreach S in '0.30 PM|1.00 PM|9.05 PM|11.59 PM|13.00 PM'.Split('|') do
            if Evaluate(T, S) then
                Out += S + '=' + Format(T, 0, 9) + ';'
            else
                Out += S + '=refused;';
        Error(Out);
    end;
}

// Digit splits.
codeunit 78636 "VDR Digits"
{
    Subtype = Test;

    [Test]
    procedure DigitSplits()
    var
        T: Time;
        Out: Text;
        S: Text;
    begin
        foreach S in '1234.56|1.234|123.4|9-5|9.5.6.789|12.3456'.Split('|') do
            if Evaluate(T, S) then
                Out += S + '=' + Format(T, 0, 9) + ';'
            else
                Out += S + '=refused;';
        Error(Out);
    end;
}

codeunit 78637 "VDR Language"
{
    Subtype = Test;

    [Test]
    procedure GermanSessionPointClock()
    var
        T: Time;
    begin
        GlobalLanguage(1031);
        if not Evaluate(T, '12,34') then
            Error('refused');
        Error('read %1', Format(T, 0, 9));
    end;
}

codeunit 78638 "VDR Option"
{
    Subtype = Test;

    [Test]
    procedure OptionIsNoTime()
    var
        V: Variant;
        O: Option A,B;
        T: Time;
    begin
        V := O;
        asserterror T := Variant2Time(V);
        Error('raised %1', GetLastErrorCode());
    end;
}

codeunit 78639 "VDR RecordRef"
{
    Subtype = Test;

    [Test]
    procedure RecordRefIsNoDate()
    var
        Ref: RecordRef;
        V: Variant;
        D: Date;
    begin
        Ref.Open(Database::"VDR Row");
        V := Ref;
        asserterror D := Variant2Date(V);
        Error('raised %1', GetLastErrorCode());
    end;
}

// Contents no cell measured keep main's refusal.
codeunit 78640 "VDR FieldRef"
{
    Subtype = Test;

    [Test]
    procedure FieldRefStaysRefused()
    var
        Ref: RecordRef;
        F: FieldRef;
        V: Variant;
        D: Date;
    begin
        Ref.Open(Database::"VDR Row");
        F := Ref.Field(2);
        V := F;
        asserterror D := Variant2Date(V);
        Error('raised %1', GetLastErrorCode());
    end;
}

codeunit 78641 "VDR Json"
{
    Subtype = Test;

    [Test]
    procedure JsonObjectStaysRefused()
    var
        J: JsonObject;
        V: Variant;
        D: Date;
    begin
        V := J;
        asserterror D := Variant2Date(V);
        Error('raised %1', GetLastErrorCode());
    end;
}

// Shapes beside the measured rule.
codeunit 78642 "VDR Three Separators"
{
    Subtype = Test;

    [Test]
    procedure ThreePointsStayRefused()
    var
        T: Time;
    begin
        if Evaluate(T, '12...34') then
            Error('read %1', Format(T, 0, 9))
        else
            Error('refused');
    end;
}

codeunit 78643 "VDR Format One"
{
    Subtype = Test;

    [Test]
    procedure FormatNumberOneStaysRefused()
    var
        T: Time;
    begin
        if Evaluate(T, '12.34', 1) then
            Error('read %1', Format(T, 0, 9))
        else
            Error('refused');
    end;
}

codeunit 78644 "VDR Validate"
{
    Subtype = Test;

    [Test]
    procedure FieldRefValidateStaysRefused()
    var
        Ref: RecordRef;
        F: FieldRef;
    begin
        Ref.Open(Database::"VDR Row");
        F := Ref.Field(2);
        F.Validate('12.34');
        Error('read %1', Format(F.Value, 0, 9));
    end;
}
