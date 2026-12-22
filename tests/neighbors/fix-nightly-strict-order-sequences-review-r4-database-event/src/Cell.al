// Review round 4, HIGH 2: a codeunit that is refused after an insert-only Disabled codeunit takes a number of the inserted
// sequence only in an OnDatabaseInsert subscriber, on the branch our run does not take. The later reader of the sequence
// keeps main's answer.
table 53920 "NR4B Row"
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { } }
}

codeunit 53920 "NR4B Database Events"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NR4B Row" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Inserted(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"NR4B Row" then
            NumberSequence.Next('NR4B-S');
    end;
}

codeunit 53921 "NR4B Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR4B-K', 'v');
        NumberSequence.Insert('NR4B-S', 100, 1);
        Commit();
    end;
}

codeunit 53922 "NR4B Reads Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsRowWhenNoKey()
    var
        Row: Record "NR4B Row";
    begin
        if not IsolatedStorage.Contains('NR4B-K') then begin
            Row."No." := 1;
            Row.Insert();
        end;
    end;
}

codeunit 53923 "NR4B Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR4B-S') <> 100 then
            Error('wrong');
    end;
}
