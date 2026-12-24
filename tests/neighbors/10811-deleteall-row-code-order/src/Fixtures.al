// The shapes next to corpus:"DRO Probe" (record/crud/DeleteAllRowCodeOrder.al): what the row code of a descending DeleteAll
// reads, and which writes of a table with the global trigger mask 4 run.

// OnDatabaseDelete enabled, mask 0.
table 50100 "DN Db Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    var
        Mode: Codeunit "DN Mode";
        MaskRow: Record "DN Mask Row";
    begin
        if Mode.Get() = 'ondelete' then
            Mode.ReadWebhook();
        if Mode.Get() = 'empty mask row' then
            MaskRow.DeleteAll(false);
    end;
}

// OnDatabaseDelete enabled, mask 4.
table 50101 "DN Mask Row"
{
    fields { field(1; Id; Integer) { } field(2; Info; Text[20]) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    var
        Mode: Codeunit "DN Mode";
        Other: Record "DN Mask Row";
    begin
        if Mode.Get() = 'error in trigger' then
            Error('stopped');
        if (Mode.Get() = 'delete other row') and (Id = 1) then begin
            Other.Get(2);
            Other.Delete(false);
        end;
        Mode.Add('T' + Format(Id));
    end;
}

// Mask 4, OnDatabaseDelete enabled, with a Blob field.
table 50109 "DN Mask Blob Row"
{
    fields { field(1; Id; Integer) { } field(2; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// Mask 4, no database event.
table 50102 "DN Mask Alone Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// Mask 4, OnDatabaseInsert and OnDatabaseDelete enabled.
table 50103 "DN Mask Insert Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// Mask 20 (4 and 16), OnDatabaseDelete enabled.
table 50104 "DN Mask 20 Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50105 "DN Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50106 "DN Mode"
{
    SingleInstance = true;

    var
        Mode: Text;
        Seen: Text;

    procedure Set(NewMode: Text)
    begin
        Mode := NewMode;
        Seen := '';
    end;

    procedure Get(): Text
    begin
        exit(Mode);
    end;

    procedure Add(Entry: Text)
    begin
        Seen += Entry + ',';
    end;

    procedure Take() Result: Text
    begin
        Result := Seen;
        Seen := '';
    end;

    procedure ReadWebhook()
    var
        Webhook: Record "API Webhook Subscription";
    begin
        if not Webhook.IsEmpty() then
            Add('w');
    end;
}

codeunit 50107 "DN Subs"
{
    var
        Mode: Codeunit "DN Mode";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure OnGetMask(TableId: Integer; var TableTriggerMask: Integer)
    begin
        case TableId of
            Database::"API Webhook Subscription":
                if Mode.Get() in ['platform', 'platform setup raises'] then
                    TableTriggerMask := 4;
            Database::"DN Mask Row", Database::"DN Mask Blob Row", Database::"DN Mask Alone Row", Database::"DN Mask Insert Row":
                TableTriggerMask := 4;
            Database::"DN Mask 20 Row":
                TableTriggerMask := 20;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnGetSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if (TableId in [Database::"DN Mask Row", Database::"API Webhook Subscription"]) and (Mode.Get() in ['setup raises', 'platform setup raises']) then
            Error('stopped in the setup');
        if TableId in [Database::"DN Db Row", Database::"DN Mask Row", Database::"DN Mask Blob Row", Database::"DN Mask Insert Row", Database::"DN Mask 20 Row"] then
            OnDatabaseDelete := true;
        if (TableId = Database::"API Webhook Subscription") and (Mode.Get() = 'platform') then
            OnDatabaseDelete := true;
        if TableId = Database::"DN Mask Insert Row" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnGlobalDelete', '', false, false)]
    local procedure OnGlobalDelete(RecRef: RecordRef)
    begin
        Mode.Add('g' + Format(RecRef.Field(1).Value()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDatabaseDelete(RecRef: RecordRef)
    var
        Webhook: Record "API Webhook Subscription";
        Other: Record "DN Other";
        WebhookRef: RecordRef;
    begin
        case Mode.Get() of
            'error':
                Error('stopped');
            'webhook':
                Mode.ReadWebhook();
            'filtered':
                begin
                    Webhook.SetRange("Source Table Id", 1);
                    if Webhook.IsEmpty() then;
                end;
            'count':
                if Webhook.Count() = 0 then;
            'recordref':
                begin
                    WebhookRef.Open(Database::"API Webhook Subscription");
                    if WebhookRef.IsEmpty() then;
                end;
            'other':
                if Other.IsEmpty() then;
            'then other':
                begin
                    Mode.ReadWebhook();
                    if Other.IsEmpty() then;
                end;
        end;
        Mode.Add('d' + Format(RecRef.Field(1).Value()));
    end;
}

codeunit 50108 "DN Lib"
{
    procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    // As the probe's Seed: RecordRef.DeleteAll(false) and RecordRef.Insert(false).
    procedure Seed(TableNo: Integer; Rows: Integer)
    var
        Mode: Codeunit "DN Mode";
        RecRef: RecordRef;
        i: Integer;
    begin
        RecRef.Open(TableNo);
        RecRef.DeleteAll(false);
        for i := 1 to Rows do begin
            RecRef.Init();
            RecRef.Field(1).Value := i;
            RecRef.Insert(false);
        end;
        RecRef.Close();
        Mode.Take();
    end;

    procedure DeleteDescending(NewMode: Text): Text
    var
        Row: Record "DN Db Row";
        Mode: Codeunit "DN Mode";
        Result: Text;
    begin
        Seed(Database::"DN Db Row", 3);
        Mode.Set(NewMode);
        Row.Ascending(false);
        Row.DeleteAll(true);
        Result := Mode.Take();
        Mode.Set('');
        exit(Result);
    end;
}
