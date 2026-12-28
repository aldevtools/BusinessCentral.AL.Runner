// One codeunit per shape: a refused test flags the tests after it in the same codeunit.
table 78660 "VDS Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; F; TableFilter) { }
    }
}

report 78661 "VDS Report"
{
    ProcessingOnly = true;
}

xmlport 78662 "VDS Port"
{
    schema
    {
        textelement(root) { }
    }
}

interface "VDS Shape"
{
    procedure Size(): Integer;
}

codeunit 78663 "VDS Square" implements "VDS Shape"
{
    procedure Size(): Integer
    begin
        exit(1);
    end;
}

enum 78664 "VDS Shapes" implements "VDS Shape"
{
    value(0; Square)
    {
        Implementation = "VDS Shape" = "VDS Square";
    }
}

codeunit 78665 "VDS Report Variable"
{
    Subtype = Test;

    [Test]
    procedure ReportVariableIsNoDate()
    var
        Rep: Report "VDS Report";
        V: Variant;
    begin
        V := Rep;
        asserterror Variant2Date(V);
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78666 "VDS XmlPort Variable"
{
    Subtype = Test;

    [Test]
    procedure XmlPortVariableIsNoTime()
    var
        Port: XmlPort "VDS Port";
        V: Variant;
    begin
        V := Port;
        asserterror Variant2Time(V);
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78667 "VDS Interface"
{
    Subtype = Test;

    [Test]
    procedure InterfaceIsNoDate()
    var
        Shape: Interface "VDS Shape";
        V: Variant;
    begin
        Shape := "VDS Shapes"::Square;
        V := Shape;
        asserterror Variant2Date(V);
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78668 "VDS List"
{
    Subtype = Test;

    [Test]
    procedure ListIsNoTime()
    var
        L: List of [Date];
        V: Variant;
    begin
        V := L;
        asserterror Variant2Time(V);
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78669 "VDS TableFilter"
{
    Subtype = Test;

    [Test]
    procedure TableFilterFieldIsNoDate()
    var
        Row: Record "VDS Row";
        V: Variant;
    begin
        V := Row.F;
        asserterror Variant2Date(V);
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78670 "VDS 13 PM"
{
    Subtype = Test;

    [Test]
    procedure OneFieldHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 13 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78671 "VDS Point 13 PM"
{
    Subtype = Test;

    [Test]
    procedure LeadingPointHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 .13 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78672 "VDS Hyphen PM"
{
    Subtype = Test;

    [Test]
    procedure HyphenHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 13-05 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78673 "VDS Trailing"
{
    Subtype = Test;

    [Test]
    procedure TrailingPointAfterSeconds()
    var
        T: Time;
    begin
        asserterror Evaluate(T, '12.34.56.');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78674 "VDS 2305 PM"
{
    Subtype = Test;

    [Test]
    procedure BareDigitsHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 2305 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78675 "VDS Minute Range"
{
    Subtype = Test;

    [Test]
    procedure MinuteOutOfRangeHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 14:60 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78676 "VDS Second Range"
{
    Subtype = Test;

    [Test]
    procedure SecondOutOfRangeHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 13:00:60 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78677 "VDS Point After"
{
    Subtype = Test;

    [Test]
    procedure PointAfterHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 13. PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78678 "VDS Point Before PM"
{
    Subtype = Test;

    [Test]
    procedure PointBetweenMinutesAndPM()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 12:00. PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78679 "VDS Point Before PM Used"
{
    Subtype = Test;

    [Test]
    procedure PointBetweenMinutesAndPMUsed()
    var
        DT: DateTime;
    begin
        Error('returned %1', Evaluate(DT, '06/15/25 12:00. PM'));
    end;
}

codeunit 78680 "VDS Hyphen Point PM"
{
    Subtype = Test;

    [Test]
    procedure HyphenBeforeHourPointBeforePM()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 -12:00. PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78681 "VDS Colon Before PM"
{
    Subtype = Test;

    [Test]
    procedure ColonBetweenMinutesAndPM()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 12:00: PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78682 "VDS Point 9 PM"
{
    Subtype = Test;

    [Test]
    procedure LeadingPointHourUpTo12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 .9 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78683 "VDS Point At End"
{
    Subtype = Test;

    [Test]
    procedure PointAfterMinutes()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 12:00.');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78684 "VDS Unlisted"
{
    Subtype = Test;

    [Test]
    procedure UnlistedShapeStatement()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 12.34.56.. PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78685 "VDS Point Hyphen PM"
{
    Subtype = Test;

    [Test]
    procedure PointThenHyphenStatement()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 .-12 PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78686 "VDS Point Hyphen PM Used"
{
    Subtype = Test;

    [Test]
    procedure PointThenHyphenUsed()
    var
        DT: DateTime;
    begin
        Error('returned %1', Evaluate(DT, '06/15/25 .-12 PM'));
    end;
}

codeunit 78687 "VDS Lower pm 13"
{
    Subtype = Test;

    [Test]
    procedure LowerCasePMHourAbove12()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 13:05 pm');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78688 "VDS Lower pm 12"
{
    Subtype = Test;

    [Test]
    procedure LowerCasePMAfterPoint()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 12:00. pm');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78689 "VDS Hour 0"
{
    Subtype = Test;

    [Test]
    procedure HourZeroPointBeforePM()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 00:00. PM');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78690 "VDS Lower p"
{
    Subtype = Test;

    [Test]
    procedure LowerCasePAfterPoint()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 .9 p');
        Error('raised %1', GetLastErrorText());
    end;
}

codeunit 78691 "VDS Mixed pM"
{
    Subtype = Test;

    [Test]
    procedure SpellingLeftToTheOtherReaders()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '06/15/25 13:05 pM');
        Error('raised %1', GetLastErrorText());
    end;
}
