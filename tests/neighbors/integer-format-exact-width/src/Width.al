codeunit 55193 "Neutral Width Controls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FormatIntegerWithoutWidth()
    var
        Sample: Integer;
    begin
        Sample := 321;
        if Format(Sample) <> '321' then
            Error('Expected the full value with the default width.');
    end;

    [Test]
    procedure FormatIntegerShorterThanWidthPads()
    var
        Sample: Integer;
        Actual: Text;
    begin
        Sample := 42;
        Actual := Format(Sample, 3);
        if Actual <> ' 42' then
            Error('Unexpected width result [%1].', Actual);
    end;

    [Test]
    procedure FormatIntegerLongerThanWidthTruncates()
    var
        Sample: Integer;
        Actual: Text;
    begin
        Sample := 321;
        Actual := Format(Sample, 2);
        if Actual <> '32' then
            Error('Unexpected width result [%1].', Actual);
    end;
}

codeunit 55194 "Neutral Width Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FormatIntegerWithExactWidth()
    var
        Sample: Integer;
    begin
        Sample := 321;
        if Format(Sample, 3) <> '321' then
            Error('Expected the full value at matching width.');
    end;

    [Test]
    procedure FormatIntegerExactWidthExplicitStandardZero()
    var
        Sample: Integer;
        Actual: Text;
    begin
        Sample := -18;
        Actual := Format(Sample, 3, 0);
        if Actual <> '-18' then
            Error('Unexpected width result [%1].', Actual);
    end;

    [Test]
    procedure FormatIntegerExactWidthTwo()
    var
        Sample: Integer;
        Actual: Text;
    begin
        Sample := 43;
        Actual := Format(Sample, 2);
        if Actual <> '43' then
            Error('Unexpected width result [%1].', Actual);
    end;

    [Test]
    procedure FormatIntegerExactNegativeWidth()
    var
        Sample: Integer;
        Actual: Text;
    begin
        Sample := 321;
        Actual := Format(Sample, -3);
        if Actual <> '321' then
            Error('Unexpected width result [%1].', Actual);
    end;

    [Test]
    procedure FormatDecimalWithExactWidth()
    var
        Sample: Decimal;
    begin
        Sample := 3.21;
        if Format(Sample, 4) <> '3.21' then
            Error('Expected the full decimal text at matching width.');
    end;

    [Test]
    procedure FormatIntegerWithExactWidthStandardNine()
    var
        Sample: Integer;
    begin
        Sample := 321;
        if Format(Sample, 3, 9) <> '321' then
            Error('Expected the full integer text at matching width.');
    end;
}
