// Review round 5, the other side: this app's OnDatabaseInsert subscriber writes a row and takes no number. The
// inserted sequence stays followed.
table 53930 "NR5N Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 53931 "NR5N Log"
{
    fields { field(1; K; Integer) { AutoIncrement = true; } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53930 "NR5N Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Enable(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NR5N Row" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var
        Log: Record "NR5N Log";
    begin
        if RecRef.Number = Database::"NR5N Row" then
            Log.Insert();
    end;
}

codeunit 53931 "NR5N Sets And Inserts"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageAndInserts()
    begin
        IsolatedStorage.Set('NR5N-K', 'v');
        NumberSequence.Insert('NR5N-S', 100, 1);
        Commit();
    end;
}

codeunit 53932 "NR5N Inserts A Row"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure InsertsWhenNoKey()
    var
        Row: Record "NR5N Row";
    begin
        if not IsolatedStorage.Contains('NR5N-K') then
            Row.Insert();
    end;
}

codeunit 53933 "NR5N Reads After Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesAfterRefusedWriter()
    begin
        if NumberSequence.Next('NR5N-S') <> 100 then
            Error('wrong');
    end;
}
