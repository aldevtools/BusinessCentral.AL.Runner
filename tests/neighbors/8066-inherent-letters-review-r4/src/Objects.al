table 78800 "N4 Off"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78801 "N4 On"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78802 "N4 Sub"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78803 "N4 Trg"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify() begin end;
    trigger OnDelete() begin end;
}
permissionset 78810 "N4 None"
{
    Assignable = true;
    Permissions = table "N4 Off" = X;
}
permissionset 78811 "N4 Read"
{
    Assignable = true;
    Permissions = tabledata "N4 Off" = R, tabledata "N4 On" = R, tabledata "N4 Sub" = R, tabledata "N4 Trg" = R;
}
codeunit 78830 "N4 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean)
    begin
        if TableId <> Database::"N4 On" then
            exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"N4 Sub", 'OnBeforeModifyEvent', '', false, false)]
    local procedure M(var Rec: Record "N4 Sub") begin end;

    [EventSubscriber(ObjectType::Table, Database::"N4 Sub", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure D(var Rec: Record "N4 Sub") begin end;
}
