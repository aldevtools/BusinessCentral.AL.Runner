// No partner login subscriber: main's order, the first ask is the first write after the login (no pre-login ask, no flag).
codeunit 72335 "NBP3 Tests"
{
    Subtype = Test;

    [Test]
    procedure AskedBeforeTheTest()
    var
        Log: Codeunit "NBP3 Log";
    begin
        if Log.First() = 0 then
            Error('no ask');
    end;
}
