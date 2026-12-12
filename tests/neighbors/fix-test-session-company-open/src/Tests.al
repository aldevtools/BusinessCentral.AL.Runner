// corpus tests/al-language-install-session/IsInstallSessionTests.al:167: the four events before the first test, in this order.
codeunit 50303 "TS Tests A"
{
    Subtype = Test;

    [Test]
    procedure Raise_FourEventsInOrder_FirstTest()
    var
        Log: Codeunit "TS Log";
    begin
        if Log.Seen() <> 'OnAfterInitialization;OnCompanyOpen;OnAfterLogin;OnCompanyOpenCompleted' then
            Error('events: %1', Log.Seen());
    end;

    // The open is not raised again for the second test of the codeunit.
    [Test]
    procedure Raise_FourEventsOnce_SecondTest()
    var
        Log: Codeunit "TS Log";
    begin
        if Log.Seen() <> 'OnAfterInitialization;OnCompanyOpen;OnAfterLogin;OnCompanyOpenCompleted' then
            Error('events: %1', Log.Seen());
    end;
}

// A second test codeunit of the same app opens its own session: the login image of the first one is the same.
codeunit 50304 "TS Tests B"
{
    Subtype = Test;

    [Test]
    procedure Raise_FourEventsInOrder_SecondCodeunit()
    var
        Log: Codeunit "TS Log";
    begin
        if Log.Seen() <> 'OnAfterInitialization;OnCompanyOpen;OnAfterLogin;OnCompanyOpenCompleted' then
            Error('events: %1', Log.Seen());
    end;
}

// Under RequiredTestIsolation = Disabled the login is watched: the events are the same.
codeunit 50305 "TS Tests Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Raise_FourEventsInOrder_Disabled()
    var
        Log: Codeunit "TS Log";
    begin
        if Log.Seen() <> 'OnAfterInitialization;OnCompanyOpen;OnAfterLogin;OnCompanyOpenCompleted' then
            Error('events: %1', Log.Seen());
    end;
}
