// Review round 7: a refused codeunit between an insert-only Disabled codeunit and the reader. On the branch our run
// does not take it inserts a row, and a subscriber of this app to the insert event of Microsoft's table "Change Log Entry" takes a number. A Microsoft
// subscriber behind the database insert event (the change log) inserts such a row.
// The reader keeps main's answer.
table 53960 "NR7A Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53960 "NR7A Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"Change Log Entry", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnLogged(var Rec: Record "Change Log Entry")
    begin
        NumberSequence.Next('NR7A-S');
    end;
}

codeunit 53961 "NR7A Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR7A-K', 'v');
        NumberSequence.Insert('NR7A-S', 100, 1);
        Commit();
    end;
}

codeunit 53962 "NR7A Inserts A Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsWhenNoKey()
    var
        Row: Record "NR7A Row";
    begin
        if not IsolatedStorage.Contains('NR7A-K') then
            Row.Insert();
    end;
}

codeunit 53963 "NR7A Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR7A-S') <> 100 then
            Error('wrong');
    end;
}
