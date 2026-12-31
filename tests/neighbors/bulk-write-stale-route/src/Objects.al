table 61000 "BWS Plain"
{
    fields
    {
        field(1; Id; Text[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// An installed app turns the database triggers on for this table (codeunit "BWS Sub").
table 61001 "BWS Watched"
{
    fields
    {
        field(1; Id; Text[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 61002 "BWS Triggered"
{
    fields
    {
        field(1; Id; Text[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    begin
    end;

    trigger OnDelete()
    begin
    end;
}

codeunit 61003 "BWS Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"BWS Watched" then
            exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;
}
