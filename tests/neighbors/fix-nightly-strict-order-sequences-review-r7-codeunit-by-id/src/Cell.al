// Review round 7: a refused codeunit between an insert-only Disabled codeunit and the reader. On the branch our run
// does not take it inserts a row, and the OnRun trigger of a codeunit of this app without a Subtype takes a number. No code of this app runs it: a Microsoft
// routine can, by an id it reads from a row.
// The reader keeps main's answer.
table 53970 "NR7B Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53970 "NR7B Run By Id"
{
    trigger OnRun()
    begin
        NumberSequence.Next('NR7B-S');
    end;
}

codeunit 53971 "NR7B Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR7B-K', 'v');
        NumberSequence.Insert('NR7B-S', 100, 1);
        Commit();
    end;
}

codeunit 53972 "NR7B Inserts A Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsWhenNoKey()
    var
        Row: Record "NR7B Row";
    begin
        if not IsolatedStorage.Contains('NR7B-K') then
            Row.Insert();
    end;
}

codeunit 53973 "NR7B Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR7B-S') <> 100 then
            Error('wrong');
    end;
}
