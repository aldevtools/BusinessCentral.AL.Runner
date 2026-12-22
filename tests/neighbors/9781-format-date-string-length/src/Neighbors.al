// One fact flipped per test from a cell of corpus PR 1741. A length, kind or string the probe did not measure keeps main's
// refusal; a Variant holding a measured Date reaches the same cell.
codeunit 50464 "NFD Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure DayMonthYear4_UnmeasuredLength10()
    begin
        Check(Format(DMY2Date(7, 3, 2026), 10, '<Day,2><Month,2><Year4>'), '  07032026');
    end;

    [Test]
    procedure DayMonthYear4_ClosingDate_UnmeasuredNegativeShorter()
    begin
        Check(Format(ClosingDate(DMY2Date(7, 3, 2026)), -6, '<Day,2><Month,2><Year4>'), '070320');
    end;

    [Test]
    procedure DayMonthYear4_DateTime_UnmeasuredLength9()
    begin
        Check(Format(CreateDateTime(DMY2Date(7, 3, 2026), 130509T), 9, '<Day,2><Month,2><Year4>'), ' 07032026');
    end;

    [Test]
    procedure DashSeparatedDate_UnmeasuredString()
    begin
        Check(Format(DMY2Date(7, 3, 2026), 10, '<Day,2>-<Month,2>-<Year4>'), '07-03-2026');
    end;

    [Test]
    procedure Hours2Compact_Time_UnmeasuredNegativeShorter()
    begin
        Check(Format(130509T, -4, '<Hours,2><Minutes,2><Seconds,2>'), '1305');
    end;

    [Test]
    procedure DayMonthYear4_ThroughVariant()
    var
        V: Variant;
    begin
        V := DMY2Date(7, 3, 2026);
        Check(Format(V, 8, '<Day,2><Month,2><Year4>'), '07032026');
    end;
}
