// The lower app: its login subscriber raises events of its own codeunit in which the higher app fills its caches.
codeunit 72000 "NB Core Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', true, true)]
    local procedure RefreshOnAfterLogin()
    begin
        OnRelay();
        OnRelayParam(1);
        OnRelayBusiness();
        OnRelaySkip();
        RaiseFromHelper();
    end;

    local procedure RaiseFromHelper()
    begin
        OnRelayHelper();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRelay()
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRelayParam(Value: Integer)
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnRelayBusiness()
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRelaySkip()
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRelayHelper()
    begin
    end;
}

// A Dictionary cache of the lower app, filled by the higher app's subscriber of OnRelay.
codeunit 72001 "NB Core Dict Memo"
{
    SingleInstance = true;

    var
        Cache: Dictionary of [Integer, Boolean];

    procedure HasAccess(): Boolean
    var
        Cached: Boolean;
    begin
        if Cache.Get(1, Cached) then
            exit(Cached);
        Cached := true;
        Cache.Add(1, Cached);
        exit(Cached);
    end;

    procedure RawCount(): Integer
    begin
        exit(Cache.Count());
    end;
}

table 72002 "NB Core Field Setup"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Page ID"; Integer) { }
        field(2; "Table ID"; Integer)
        {
            TableRelation = AllObj."Object ID" where("Object Type" = const(Table));
        }
    }

    keys
    {
        key(PK; "Page ID") { Clustered = true; }
    }
}

table 72003 "NB Core Install Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Name; Text[50]) { }
        field(2; Value; Text[50]) { }
    }

    keys
    {
        key(PK; Name) { Clustered = true; }
    }
}

table 72004 "NB Core Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 72005 "NB Core Item API"
{
    APIGroup = 'nb';
    APIPublisher = 'nb9977';
    APIVersion = 'v1.0';
    DelayedInsert = true;
    EntityName = 'coreItem';
    EntitySetName = 'coreItems';
    PageType = API;
    SourceTable = "NB Core Item";

    layout
    {
        area(Content)
        {
            field(number; Rec."No.") { }
        }
    }
}

// The reporter's install shape: register the source table of every API page of the group, and log what Page Metadata
// shows during this install (the higher app installs after this one).
codeunit 72006 "NB Core Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        PageMetadata: Record "Page Metadata";
        FieldSetup: Record "NB Core Field Setup";
    begin
        Log('own page', Format(PageMetadata.Get(72005)));
        Log('later page', Format(PageMetadata.Get(72027)));
        PageMetadata.Reset();
        PageMetadata.SetRange(APIPublisher, 'nb9977');
        PageMetadata.SetRange(APIGroup, 'nb');
        PageMetadata.SetRange(PageType, PageMetadata.PageType::API);
        PageMetadata.SetFilter(SourceTable, '>%1', 0);
        Log('group count', Format(PageMetadata.Count()));
        if not PageMetadata.FindSet() then
            exit;
        repeat
            if not FieldSetup.Get(PageMetadata.ID) then begin
                Clear(FieldSetup);
                FieldSetup."Page ID" := PageMetadata.ID;
                FieldSetup.Validate("Table ID", PageMetadata.SourceTable);
                FieldSetup.Insert(true);
            end;
        until PageMetadata.Next() = 0;
    end;

    local procedure Log(Name: Text[50]; Value: Text[50])
    var
        L: Record "NB Core Install Log";
    begin
        L.Name := Name;
        L.Value := Value;
        if not L.Insert() then
            L.Modify();
    end;
}
