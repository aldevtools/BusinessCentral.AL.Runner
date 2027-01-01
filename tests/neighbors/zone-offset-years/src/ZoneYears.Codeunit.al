dotnet
{
    assembly("mscorlib")
    {
        type("System.TimeZoneInfo"; NbTimeZoneInfo) { }
        type("System.DateTime"; NbDateTime) { }
    }
}

// Fixed dates of 2026, read while the session clock is in a later year (al-runner issue 12824).
codeunit 50310 "ZY Year 2026 Tests"
{
    Subtype = Test;

    var
        Help: Codeunit "ZY Help";

    [Test]
    procedure WestEurope_Transitions()
    var
        Z: Text;
    begin
        Z := 'W. Europe Standard Time';
        Help.Check(Z, '2026-03-29T00:59:59Z', 60);
        Help.Check(Z, '2026-03-29T01:00:00Z', 120);
        Help.Check(Z, '2026-10-25T00:59:59Z', 120);
        Help.Check(Z, '2026-10-25T01:00:00Z', 60);
    end;

    [Test]
    procedure AusEastern_Transitions()
    var
        Z: Text;
    begin
        Z := 'AUS Eastern Standard Time';
        Help.Check(Z, '2026-04-04T15:59:59Z', 660);
        Help.Check(Z, '2026-04-04T16:00:00Z', 600);
        Help.Check(Z, '2026-10-03T15:59:59Z', 600);
        Help.Check(Z, '2026-10-03T16:00:00Z', 660);
    end;

    [Test]
    procedure FirstAndLastSecondOfTheYear()
    begin
        Help.Check('W. Europe Standard Time', '2026-01-01T00:00:00Z', 60);
        Help.Check('W. Europe Standard Time', '2026-12-31T23:59:59Z', 60);
    end;

    // A zone outside the ten that the probe reads year by year.
    [Test]
    procedure India_2026()
    begin
        Help.Check('India Standard Time', '2026-06-15T12:00:00Z', 330);
    end;
}

// A zone left out of the measured list: refused for a past year, on main and head.
codeunit 50317 "ZY Excluded Zone Tests"
{
    Subtype = Test;

    [Test]
    procedure Egypt_2026()
    var
        Help: Codeunit "ZY Help";
    begin
        Help.Check('Egypt Standard Time', '2026-01-15T12:00:00Z', 120);
    end;
}

// Served by main and head. A codeunit of their own: no refused test runs before them on main.
codeunit 50316 "ZY Clock Tests"
{
    Subtype = Test;

    var
        Help: Codeunit "ZY Help";

    // The clock's own year.
    [Test]
    procedure ClockYear()
    begin
        Help.Check('W. Europe Standard Time', Format(Date2DMY(Today, 3)) + '-01-15T12:00:00Z', 60);
    end;

    // The UTC zone made in process answers 0 for any year.
    [Test]
    procedure UtcZone_2023()
    begin
        Help.Check('UTC', '2023-07-15T12:00:00Z', 0);
    end;
}

codeunit 50311 "ZY Help"
{
    procedure Check(ZoneId: Text; Moment: Text; Expected: Integer)
    var
        At: DateTime;
        Got: Integer;
    begin
        Evaluate(At, Moment, 9);
        Got := OffsetMinutes(ZoneId, At);
        if Got <> Expected then
            Error('%1 %2: offset %3 min, expected %4', ZoneId, Moment, Got, Expected);
    end;

    local procedure OffsetMinutes(ZoneId: Text; At: DateTime): Integer
    var
        Zone: DotNet NbTimeZoneInfo;
        D: Duration;
    begin
        Zone := Zone.FindSystemTimeZoneById(ZoneId);
        D := Zone.GetUtcOffset(At);
        exit(D div 60000);
    end;
}

// Refused on main and head. One codeunit per shape, so that a refusal does not stop another test.
codeunit 50312 "ZY Year 2025 Tests"
{
    Subtype = Test;

    [Test]
    procedure LastSecondBeforeTheFirstServedYear()
    var
        Help: Codeunit "ZY Help";
    begin
        Help.Check('W. Europe Standard Time', '2025-12-31T23:59:59Z', 60);
    end;
}

codeunit 50313 "ZY Next Year Tests"
{
    Subtype = Test;

    [Test]
    procedure YearAfterTheClock()
    var
        Help: Codeunit "ZY Help";
    begin
        Help.Check('W. Europe Standard Time', Format(Date2DMY(Today, 3) + 1) + '-01-15T12:00:00Z', 60);
    end;
}

// A DateTime of 2026 that is no by-value parameter: main refuses it for its year, head for its origin.
codeunit 50314 "ZY Local Variable Tests"
{
    Subtype = Test;

    [Test]
    procedure LocalVariable_2026()
    var
        Zone: DotNet NbTimeZoneInfo;
        At: DateTime;
        D: Duration;
    begin
        Evaluate(At, '2026-07-15T12:00:00Z', 9);
        Zone := Zone.FindSystemTimeZoneById('W. Europe Standard Time');
        D := Zone.GetUtcOffset(At);
        if D div 60000 <> 120 then
            Error('local variable: offset %1 min', D div 60000);
    end;
}

codeunit 50315 "ZY Daylight Tests"
{
    Subtype = Test;

    [Test]
    procedure IsDaylightSavingTime_2026()
    begin
        if not IsDst('2026-07-15T12:00:00Z') then
            Error('no daylight saving time in July');
    end;

    local procedure IsDst(Moment: Text): Boolean
    var
        At: DateTime;
    begin
        Evaluate(At, Moment, 9);
        exit(IsDst(At));
    end;

    local procedure IsDst(At: DateTime): Boolean
    var
        Zone: DotNet NbTimeZoneInfo;
    begin
        Zone := Zone.FindSystemTimeZoneById('W. Europe Standard Time');
        exit(Zone.IsDaylightSavingTime(At));
    end;
}
