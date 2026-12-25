// Runner PR 11348: a new row typed by the test, a called subscriber sets a field, database triggers are subscribed.
codeunit 53900 "NBG Work"
{
    procedure Raise()
    begin
        OnWork();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnWork()
    begin
    end;
}

codeunit 53901 "NBG Triggers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NBG Host On" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Insert(RecRef: RecordRef)
    begin
        if RecRef.Number() = Database::"NBG Host On" then
            RecRef.Field(3).Value := 'R1';
    end;
}

codeunit 53910 "NBG Seen"
{
    SingleInstance = true;

    var
        Opened: Boolean;

    procedure Mark(Value: Boolean)
    begin
        Opened := Value;
    end;

    procedure Take() Result: Boolean
    begin
        Result := Opened;
        Opened := false;
    end;
}

table 53902 "NBG Rel"
{
    LookupPageId = "NBG Look";
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53903 "NBG Host On"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NBG Rel"."No."; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53903 "NBG Host On List"
{
    PageType = List;
    SourceTable = "NBG Host On";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
            }
        }
    }
}

table 53904 "NBG Host Off"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Note; Text[50]) { }
        field(3; Ref; Code[20]) { TableRelation = "NBG Rel"."No."; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53904 "NBG Host Off List"
{
    PageType = List;
    SourceTable = "NBG Host Off";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field("Note"; Rec."Note") { }
                field("Ref"; Rec."Ref") { }
            }
        }
    }
}

page 53905 "NBG Look"
{
    PageType = List;
    SourceTable = "NBG Rel";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
            }
        }
    }
}
