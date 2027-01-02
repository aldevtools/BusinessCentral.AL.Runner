// Pairs of a writer (Sleep, then hold a value) and a reader (the next codeunit: the held value is not after its clock).
// The shapes that keep main's answer come first: once a DateTime global moves a clock, it moves the later ones too.

codeunit 79920 "NB A Variant"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Variant";
    begin
        Sleep(5000);
        H.Hold(CurrentDateTime());
    end;
}

codeunit 79921 "NB B Variant"
{
    Subtype = Test;

    [Test]
    procedure VariantGlobal()
    var
        H: Codeunit "NB Hold Variant";
    begin
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79922 "NB A Date"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Date";
    begin
        Sleep(5000);
        H.Hold(Today());
    end;
}

codeunit 79923 "NB B Date"
{
    Subtype = Test;

    [Test]
    procedure DateGlobal()
    var
        H: Codeunit "NB Hold Date";
    begin
        if H.Held() = 0D then
            Error('nothing is held');
        if H.Held() > Today() then
            Error('the held day is later than today');
    end;
}

codeunit 79924 "NB A Time"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Time";
    begin
        Sleep(5000);
        H.Hold(Time());
    end;
}

codeunit 79925 "NB B Time"
{
    Subtype = Test;

    [Test]
    procedure TimeGlobal()
    var
        H: Codeunit "NB Hold Time";
    begin
        if H.Held() > Time() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79926 "NB A Text"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Text";
    begin
        Sleep(5000);
        H.Hold(CurrentDateTime());
    end;
}

codeunit 79927 "NB B Text"
{
    Subtype = Test;

    [Test]
    procedure TextGlobal()
    var
        H: Codeunit "NB Hold Text";
    begin
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79928 "NB A Array"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Array";
    begin
        Sleep(5000);
        H.Hold(CurrentDateTime());
    end;
}

codeunit 79929 "NB B Array"
{
    Subtype = Test;

    [Test]
    procedure ArrayGlobal()
    var
        H: Codeunit "NB Hold Array";
    begin
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79930 "NB A Record"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Record";
    begin
        Sleep(5000);
        H.Hold(CurrentDateTime());
    end;
}

codeunit 79931 "NB B Record"
{
    Subtype = Test;

    [Test]
    procedure RecordGlobal()
    var
        H: Codeunit "NB Hold Record";
    begin
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79932 "NB A List"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold List";
    begin
        Sleep(5000);
        H.Hold(CurrentDateTime());
    end;
}

codeunit 79933 "NB B List"
{
    Subtype = Test;

    [Test]
    procedure ListGlobal()
    var
        H: Codeunit "NB Hold List";
    begin
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79934 "NB A Ahead"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Ahead";
    begin
        H.Hold(CreateDateTime(DMY2Date(1, 1, 9500), 0T));
    end;
}

codeunit 79935 "NB B Ahead"
{
    Subtype = Test;

    [Test]
    procedure TimeTheClockNeverReached()
    var
        H: Codeunit "NB Hold Ahead";
    begin
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79936 "NB A Scalar"
{
    Subtype = Test;

    [Test]
    procedure Holds()
    var
        H: Codeunit "NB Hold Scalar";
    begin
        Sleep(5000);
        H.Hold(CurrentDateTime());
    end;
}

codeunit 79937 "NB B Scalar"
{
    Subtype = Test;

    [Test]
    procedure ReadsNoHeldValue()
    begin
        if CurrentDateTime() > CreateDateTime(DMY2Date(1, 1, 9000), 0T) then
            Error('the clock jumped');
    end;

    [Test]
    procedure DateTimeGlobal()
    var
        H: Codeunit "NB Hold Scalar";
    begin
        if H.Held() = 0DT then
            Error('nothing is held');
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}

codeunit 79938 "NB A OnRun"
{
    Subtype = Test;

    trigger OnRun()
    var
        H: Codeunit "NB Hold OnRun";
    begin
        Sleep(5000);
        H.Hold(CurrentDateTime());
    end;

    [Test]
    procedure Runs()
    begin
    end;
}

codeunit 79939 "NB B OnRun"
{
    Subtype = Test;

    [Test]
    procedure DateTimeGlobalSetInOnRun()
    var
        H: Codeunit "NB Hold OnRun";
    begin
        if H.Held() = 0DT then
            Error('nothing is held');
        if H.Held() > CurrentDateTime() then
            Error('the held time is later than the clock');
    end;
}
