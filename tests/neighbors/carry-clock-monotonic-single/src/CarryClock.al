// The SingleInstance cell of corpus PR 2364 (tests/al-language/codeunits/run-onrun/CarryClock.al, CCK Hub Cu A and B): codeunit A sleeps and keeps
// its time in a SingleInstance codeunit; codeunit B (the next codeunit, one session) compares it with its own CurrentDateTime.
codeunit 53621 "N CS Holder"
{
    SingleInstance = true;

    var
        HeldTime: DateTime;

    procedure Hold(T: DateTime)
    begin
        HeldTime := T;
    end;

    procedure Held(): DateTime
    begin
        exit(HeldTime);
    end;
}

codeunit 53622 "N CS A"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure A_SleepsAndHolds()
    var
        Holder: Codeunit "N CS Holder";
    begin
        Sleep(2000);
        Holder.Hold(CurrentDateTime());
        Sleep(2000);
    end;
}

codeunit 53623 "N CS B"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure B_HeldTimeIsKept()
    var
        Holder: Codeunit "N CS Holder";
    begin
        if Holder.Held() = 0DT then
            Error('the SingleInstance codeunit did not keep the time of the earlier codeunit');
    end;

    [Test]
    procedure B_HeldTimeIsNotAfterNow()
    var
        Holder: Codeunit "N CS Holder";
    begin
        if Holder.Held() > CurrentDateTime() then
            Error('a time a SingleInstance codeunit kept is after the clock');
    end;
}
