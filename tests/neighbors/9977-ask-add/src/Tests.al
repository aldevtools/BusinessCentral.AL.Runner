// One test that reads the kept cache of NBA2 Memo (9977-ask-add, al-runner issue 9977).
codeunit 72125 "NBA2 Tests"
{
    Subtype = Test;

    [Test]
    procedure KeptCacheAfterTheRunnerRows()
    var
        Memo: Codeunit "NBA2 Memo";
    begin
        if Memo.Raw() = '' then
            Error('empty');
    end;
}
