// One test that reads the kept cache of NBA3 Memo (9977-ask-getvar, al-runner issue 9977).
codeunit 72135 "NBA3 Tests"
{
    Subtype = Test;

    [Test]
    procedure KeptCacheAfterTheRunnerRows()
    var
        Memo: Codeunit "NBA3 Memo";
    begin
        if Memo.Raw() = '' then
            Error('empty');
    end;
}
