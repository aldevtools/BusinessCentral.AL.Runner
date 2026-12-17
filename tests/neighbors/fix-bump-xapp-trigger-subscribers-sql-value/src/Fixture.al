// Fixture of the counter value tests: ReadPermission on a database record in the trigger setup ask
// (GetDatabaseTableTriggerSetup) of each table's first Insert (al-vm `SqlCounters::free_in_setup_ask`). One table per test.
table 52970 "NRV Discard Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52971 "NRV Delta Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52972 "NRV Format Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52973 "NRV Compare Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52974 "NRV Field Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52975 "NRV Store Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52978 "NRV Holder" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } field(2; Count; BigInteger) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52976 "NRV Setup" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 52970 "NRV Setup Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NRV Setup";
    begin
        case TableId of
            Database::"NRV Discard Row", Database::"NRV Delta Row", Database::"NRV Format Row", Database::"NRV Compare Row",
            Database::"NRV Field Row", Database::"NRV Store Row":
                if Setup.ReadPermission() then;
        end;
    end;
}
