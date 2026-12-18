// Review round 7 of al-runner PR 10673 (HIGH 4): writes that run code of a "Global Triggers" subscriber, which no corpus
// cell measures on the field host. 70708 and 70709 have the shape of corpus PR 2157 table 68772; the setup subscriber below
// turns on OnDatabaseDelete for both, and the database subscriber writes the log for 70709 only. Every other table's setup
// stays off, so the app's other writes keep the served path of al-vm pages/part_find_again_writes.rs.
table 70708 "NB10656 Db Delete"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70709 "NB10656 Db Delete Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 70710 "NB10656 Global Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId in [Database::"NB10656 Db Delete", Database::"NB10656 Db Delete Log"] then
            OnDatabaseDelete := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDelete(RecRef: RecordRef)
    var
        Log: Codeunit "NB10656 Log";
    begin
        if RecRef.Number = Database::"NB10656 Db Delete Log" then
            Log.Add('dD');
    end;
}
