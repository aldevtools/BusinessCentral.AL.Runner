// Neighbors of al-vm `SqlCounters::free_in_setup_ask`: ReadPermission on a database record, run by an app under test's AL code
// in the trigger setup ask (GetDatabaseTableTriggerSetup), keeps the ask clean (SkSqlBudget.al:439 with XApp A's
// LmXaLoginCaches.al:312, :399). One table per test: each first Insert asks its table's setup once.
table 52950 "NRP Read Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52951 "NRP Write Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52952 "NRP Db Event Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52953 "NRP Read Then Count Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52955 "NRP Later Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52956 "NRP Unread Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52954 "NRP Setup" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 52950 "NRP Setup Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NRP Setup";
    begin
        case TableId of
            Database::"NRP Read Row", Database::"NRP Later Row", Database::"NRP Unread Row":
                if Setup.ReadPermission() then;
            Database::"NRP Write Row":
                if Setup.WritePermission() then;
            Database::"NRP Db Event Row":
                OnDatabaseInsert := true;
            Database::"NRP Read Then Count Row":
                if Setup.ReadPermission() then
                    if Setup.IsEmpty() then;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnDbInsert(RecRef: RecordRef)
    var
        Setup: Record "NRP Setup";
    begin
        if RecRef.Number() = Database::"NRP Db Event Row" then
            if Setup.ReadPermission() then;
    end;
}
