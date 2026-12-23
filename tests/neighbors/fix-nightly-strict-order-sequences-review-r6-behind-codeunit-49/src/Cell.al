// Review round 6: a refused codeunit between an insert-only Disabled codeunit and the reader. On the branch our run
// does not take it inserts a row, and an subscriber to codeunit 49's OnAfterOnDatabaseInsert of this app takes a number. The reader keeps
// main's answer.
table 53940 "NR6D Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 53941 "NR6D Log"
{
    fields { field(1; K; Integer) { AutoIncrement = true; } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53940 "NR6D Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Enable(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NR6D Row" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"NR6D Row" then
            NumberSequence.Next('NR6D-S');
    end;
}

codeunit 53941 "NR6D Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR6D-K', 'v');
        NumberSequence.Insert('NR6D-S', 100, 1);
        Commit();
    end;
}

codeunit 53942 "NR6D Inserts A Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsWhenNoKey()
    var
        Row: Record "NR6D Row";
    begin
        if not IsolatedStorage.Contains('NR6D-K') then
            Row.Insert();
    end;
}

codeunit 53943 "NR6D Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR6D-S') <> 100 then
            Error('wrong');
    end;
}
