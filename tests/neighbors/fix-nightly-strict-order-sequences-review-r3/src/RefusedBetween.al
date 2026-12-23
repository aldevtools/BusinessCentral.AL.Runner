// Review round 3, HIGH 2: a codeunit that is refused after an insert-only Disabled codeunit. What it did to the
// sequences is not known, so a later reader of the inserted sequence keeps main's answer.
codeunit 53900 "NR3 Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR3-K', 'v');
        NumberSequence.Insert('NR3-S', 100, 1);
        Commit();
    end;
}

codeunit 53901 "NR3 Reads Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure TakesWhenNoKey()
    begin
        if not IsolatedStorage.Contains('NR3-K') then
            NumberSequence.Next('NR3-S');
    end;
}

codeunit 53902 "NR3 Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedReader()
    begin
        if NumberSequence.Next('NR3-S') <> 100 then
            Error('wrong');
    end;
}
