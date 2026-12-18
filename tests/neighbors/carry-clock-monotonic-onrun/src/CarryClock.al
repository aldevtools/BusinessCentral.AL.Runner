// The cells of corpus PR 2364 (tests/al-language/codeunits/run-onrun/CarryClock.al): codeunit A sleeps, inserts a row, keeps a time in the row
// and in IsolatedStorage, and sleeps again; codeunit B (the next codeunit) compares each of them with its own CurrentDateTime and Today.
table 53610 "N CC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Held; DateTime) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 53611 "N CC Probe"
{
    procedure WriteA()
    var
        Row: Record "N CC Row";
    begin
        Sleep(2000);
        Row.Init();
        Row.Id := 1;
        Row.Held := CurrentDateTime();
        Row.Insert(true);
        IsolatedStorage.Set('N-CC-Time', Format(CurrentDateTime(), 0, 9), DataScope::Module);
        Sleep(2000);
    end;

    procedure RowNotAfterNow(): Boolean
    var
        Row: Record "N CC Row";
    begin
        Row.Get(1);
        exit(Row.SystemCreatedAt <= CurrentDateTime());
    end;

    procedure HeldNotAfterNow(): Boolean
    var
        Row: Record "N CC Row";
    begin
        Row.Get(1);
        exit(Row.Held <= CurrentDateTime());
    end;

    procedure StorageNotAfterNow(): Boolean
    var
        Stored: DateTime;
        Text: Text;
    begin
        IsolatedStorage.Get('N-CC-Time', DataScope::Module, Text);
        Evaluate(Stored, Text, 9);
        exit(Stored <= CurrentDateTime());
    end;
}

codeunit 53612 "N CC A"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    trigger OnRun()
    var
        Probe: Codeunit "N CC Probe";
    begin
        Probe.WriteA();
    end;

    [Test]
    procedure A_Runs()
    begin
    end;
}

codeunit 53613 "N CC B"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure B_RowStampIsNotAfterNow()
    var
        Probe: Codeunit "N CC Probe";
    begin
        if not Probe.RowNotAfterNow() then
            Error('the row of the earlier codeunit is stamped after the clock');
    end;

    [Test]
    procedure B_HeldTimeIsNotAfterNow()
    var
        Probe: Codeunit "N CC Probe";
    begin
        if not Probe.HeldNotAfterNow() then
            Error('a time the earlier codeunit kept is after the clock');
    end;

    [Test]
    procedure B_StoredTimeIsNotAfterNow()
    var
        Probe: Codeunit "N CC Probe";
    begin
        if not Probe.StorageNotAfterNow() then
            Error('a time in isolated storage is after the clock');
    end;

    [Test]
    procedure B_TodayIsNotBeforeEarlierToday()
    var
        Row: Record "N CC Row";
    begin
        Row.Get(1);
        if DT2Date(Row.Held) > Today() then
            Error('Today is before the day of the earlier codeunit');
    end;
}

// Review round 3 of PR 10713: the OnRun of A2 does not sleep, its test sleeps an hour after it and keeps the time in a SingleInstance
// codeunit; B2 compares it with its CurrentDateTime (the clock of the OnRun carry is the one at the end of A2's tests), and a
// second test of B2 reads no clock at all (it stays a clean pass: the assumption is marked where AL code reads the clock).
codeunit 53616 "N CC Held"
{
    SingleInstance = true;

    var
        HeldAt: DateTime;

    procedure Keep()
    begin
        HeldAt := CurrentDateTime();
    end;

    procedure NotAfterNow(): Boolean
    begin
        exit(HeldAt <= CurrentDateTime());
    end;
}

codeunit 53614 "N CC A2"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    trigger OnRun()
    var
        Row: Record "N CC Row";
    begin
        Row.Init();
        Row.Id := 2;
        Row.Insert();
    end;

    [Test]
    procedure A2_SleepsAnHourAfterOnRun()
    var
        Held: Codeunit "N CC Held";
    begin
        Sleep(3600000);
        Held.Keep();
    end;
}

codeunit 53615 "N CC B2"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure B2_HeldAfterTestSleepIsNotAfterNow()
    var
        Held: Codeunit "N CC Held";
    begin
        if not Held.NotAfterNow() then
            Error('a time kept after the test sleep is after the clock');
    end;

    [Test]
    procedure B2_ReadsNoClock()
    var
        Row: Record "N CC Row";
    begin
        Row.Get(2);
    end;
}
