// al-runner issue 9980: a test codeunit refused in its OnRun trigger (a Confirm outside a test method, the shape of
// "LT DO Confirm", corpus PR 1783) whose OnRun writes a table. A Global Triggers OnDatabaseInsert subscriber writes
// "DS Log" on every insert it is raised for. BC raises it only for a table GetDatabaseTableTriggerSetup enabled
// (record/TestTriggerDispatchOrder.al:125-165). Each writer is followed by one reader of "DS Log".
table 59900 "DS Quiet Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59901 "DS Enabled Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59902 "DS Setup"
{
    fields { field(1; K; Code[20]) { } field(2; Enable; Boolean) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59903 "DS Log"
{
    fields { field(1; K; Integer) { AutoIncrement = true; } field(2; TableNo; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59900 "DS Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure EnableDatabaseTableTriggers(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "DS Setup";
        Cache: Codeunit "DS Setup Cache";
        Any: RecordRef;
    begin
        // Fills a SingleInstance cache while asked, as Base App's "Change Log Management" and "Server Setting Impl." do.
        Cache.Fill(TableId);
        if TableId = Database::"DS Enabled Row" then
            OnDatabaseInsert := true;
        if TableId = Database::"DS Setup" then
            if Setup.Get('ON') then
                OnDatabaseInsert := Setup.Enable;
        // A storage call while asked about "DS Seq Row": what the ask reads of number sequences the writer may change.
        if TableId = Database::"DS Seq Row" then
            if NumberSequence.Exists('DSSEQ') then;
        // Never reached for these tables, as in Base App's setup subscribers: the ask's static reach is not known.
        if TableId = 0 then begin
            Any.Open(TableId);
            Any.Insert();
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var
        Log: Record "DS Log";
    begin
        if RecRef.Number = Database::"DS Log" then
            exit;
        Log.TableNo := RecRef.Number;
        Log.Insert();
    end;
}

table 59904 "DS Seq Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59908 "DS Counter"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Bump()
    begin
        N += 1;
    end;
}

codeunit 59919 "DS Setup Cache"
{
    SingleInstance = true;

    var
        LastAsked: Integer;

    procedure Fill(TableId: Integer)
    begin
        LastAsked := TableId;
    end;
}
