// The shape of the pre-login ask: a partner dependency app with a login subscriber and a setup-ask subscriber; and the same under Disabled isolation (main's order).
codeunit 72315 "NBP1 Tests"
{
    Subtype = Test;

    [Test]
    procedure FirstAskIsUserPersonalization()
    var
        Log: Codeunit "NBP1 Log";
    begin
        if Log.First() <> 2000000073 then
            Error('first ask: %1', Log.First());
    end;
}

codeunit 72316 "NBP1 Tests Disabled"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure FirstAskUnderDisabledIsolation()
    var
        Log: Codeunit "NBP1 Log";
    begin
        if Log.First() <> 2000000073 then
            Error('first ask: %1', Log.First());
    end;
}
