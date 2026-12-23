// Review round 7: a refused codeunit between an insert-only Disabled codeunit and the reader. On the branch our run
// does not take it inserts a row, and the OnRun trigger of a codeunit of this app without a Subtype takes a number of another sequence, named by a constant.
// The inserted sequence stays followed: the reader runs.
table 54000 "NR7E Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 54000 "NR7E Run By Id"
{
    trigger OnRun()
    begin
        NumberSequence.Next('NR7E-OTHER');
    end;
}

codeunit 54001 "NR7E Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR7E-K', 'v');
        NumberSequence.Insert('NR7E-S', 100, 1);
        Commit();
    end;
}

codeunit 54002 "NR7E Inserts A Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsWhenNoKey()
    var
        Row: Record "NR7E Row";
    begin
        if not IsolatedStorage.Contains('NR7E-K') then
            Row.Insert();
    end;
}

codeunit 54003 "NR7E Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR7E-S') <> 100 then
            Error('wrong');
    end;
}
