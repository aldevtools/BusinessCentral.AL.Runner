// One test that reads the kept cache of NBA1 Memo (9977-ask-reads, al-runner issue 9977).
codeunit 72115 "NBA1 Tests"
{
    Subtype = Test;

    [Test]
    procedure KeptCacheAfterTheRunnerRows()
    var
        Memo: Codeunit "NBA1 Memo";
    begin
        if Memo.Raw() = '' then
            Error('empty');
    end;
}
