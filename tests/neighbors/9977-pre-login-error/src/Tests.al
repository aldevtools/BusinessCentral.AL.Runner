// The pre-login ask meets a setup-ask subscriber that fails (refused: no probe measured it).
codeunit 72325 "NBP2 Tests"
{
    Subtype = Test;

    [Test]
    procedure AskedAfterTheLogin()
    var
        Log: Codeunit "NBP2 Log";
    begin
        if Log.First() = 0 then
            Error('no ask');
    end;
}
