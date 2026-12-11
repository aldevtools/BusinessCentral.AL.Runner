// A setup ask subscriber of the app under test that calls ReadPermission on its own table, as XApp A of the corpus does
// (tests/al-language-xapp-a/LmXaLoginCaches.al:312).
table 52050 "NB5 Setup" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52041 "NB5 Plain" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52042 "NB5 Gt" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52043 "NB5 Auto" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { AutoIncrement = true; } } keys { key(PK; Id) { Clustered = true; } } }
table 52044 "NB5 Restr" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52045 "NB5 Rows" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52047 "NB5 Auto Loop" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52046 "NB5 Twice" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 52049 "NB5 Ask Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NB5 Setup";
    begin
        case TableId of
            Database::"NB5 Plain", Database::"NB5 Auto", Database::"NB5 Auto Loop", Database::"NB5 Restr", Database::"NB5 Rows", Database::"NB5 Twice":
                if Setup.ReadPermission() then;
            Database::"NB5 Gt":
                begin
                    if Setup.ReadPermission() then;
                    OnDatabaseInsert := true;
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    begin
    end;
}
