// Review round 3, HIGH 2, the other side: the refused codeunit between the insert-only Disabled codeunit and the reader
// cannot take a number (no NumberSequence call in its run or in its reach). The inserted sequence stays followed.
codeunit 53910 "NR3N Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR3N-K', 'v');
        NumberSequence.Insert('NR3N-S', 100, 1);
        Commit();
    end;
}

codeunit 53911 "NR3N Reads Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure ReadsStorageOnly()
    begin
        if not IsolatedStorage.Contains('NR3N-K') then
            Error('no key');
    end;
}

codeunit 53912 "NR3N Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedReader()
    begin
        if NumberSequence.Next('NR3N-S') <> 100 then
            Error('wrong');
    end;
}
