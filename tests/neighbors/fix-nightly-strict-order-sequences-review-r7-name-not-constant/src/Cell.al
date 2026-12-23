// Review round 7: a refused codeunit between an insert-only Disabled codeunit and the reader. On the branch our run
// does not take it inserts a row, and the OnRun trigger of a codeunit of this app without a Subtype takes a number of a sequence it names by a variable.
// The reader keeps main's answer.
table 53990 "NR7D Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53990 "NR7D Run By Id"
{
    trigger OnRun()
    var
        Name: Text;
    begin
        Name := 'NR7D-S';
        NumberSequence.Next(Name);
    end;
}

codeunit 53991 "NR7D Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR7D-K', 'v');
        NumberSequence.Insert('NR7D-S', 100, 1);
        Commit();
    end;
}

codeunit 53992 "NR7D Inserts A Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsWhenNoKey()
    var
        Row: Record "NR7D Row";
    begin
        if not IsolatedStorage.Contains('NR7D-K') then
            Row.Insert();
    end;
}

codeunit 53993 "NR7D Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR7D-S') <> 100 then
            Error('wrong');
    end;
}
