// Scope: in-scope (Cloud). Uses only platform records.
// BC versions: 27.5, 28.5, 29.0

// local object: the empty Media field supplies the ID to the subscriber.
table 69986 "TM Empty Source"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Entry; Integer) { }
        field(2; Picture; Media) { }
    }

    keys
    {
        key(PK; Entry) { Clustered = true; }
    }

    [IntegrationEvent(false, false)]
    local procedure OnReadPicture(var Source: Record "TM Empty Source")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCheckPicture(var Source: Record "TM Empty Source"; var Seen: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOtherRead(KeyId: Guid; UseReturn: Boolean)
    begin
    end;

    procedure OtherRead(KeyId: Guid; UseReturn: Boolean)
    begin
        OnOtherRead(KeyId, UseReturn);
    end;

    procedure CheckPicture(var Seen: Boolean)
    begin
        OnCheckPicture(Rec, Seen);
    end;

    procedure ReadPicture()
    begin
        OnReadPicture(Rec);
    end;
}

// local object: exercise Insert(false) from a manually bound event subscriber.
codeunit 69987 "TM Empty Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"TM Empty Source", 'OnReadPicture', '', false, false)]
    local procedure StorePicture(var Source: Record "TM Empty Source")
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.ID := Source.Picture.MediaId();
        if not IsNullGuid(Row.ID) then
            Error('Expected the ID of an empty picture to be null.');
        Row.Description := 'Empty picture';
        Row.Insert(false);
        if not IsNullGuid(Row.ID) then
            Error('Insert changed the empty picture ID.');
    end;
}

// local object: read the stored row from a separate, automatically bound subscriber.
codeunit 69988 "TM Check Empty Content"
{
    [EventSubscriber(ObjectType::Table, Database::"TM Empty Source", 'OnOtherRead', '', false, false)]
    local procedure OtherRead(KeyId: Guid; UseReturn: Boolean)
    var
        Row: Record "Tenant Media";
    begin
        Row.Get(KeyId);
        if UseReturn then begin
            if not Row.CalcFields(Content) then
                Error('No content read.');
        end else
            Row.CalcFields(Content);
    end;

    [EventSubscriber(ObjectType::Table, Database::"TM Empty Source", 'OnCheckPicture', '', false, false)]
    local procedure ReadStoredPicture(var Source: Record "TM Empty Source"; var Seen: Boolean)
    var
        Row: Record "Tenant Media";
    begin
        Row.Get(Source.Picture.MediaId());
        Row.TestField(Description, 'Empty picture');
        Row.TestField(Width, 0);
        Row.TestField(Height, 0);
        Row.CalcFields(Content);
        if Row.Content.HasValue() then
            Error('Unexpected stored content.');
        if Row.Content.Length() <> 0 then
            Error('Expected zero bytes.');
        Seen := true;
    end;
}

codeunit 51883 "TM Empty ID Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Record_CalcFields_NullMediaIdSubscriber_ContentEmpty()
    var
        Source: Record "TM Empty Source";
        Subscriber: Codeunit "TM Empty Subscriber";
        EmptyId: Guid;
        Seen: Boolean;
    begin
        Initialize();
        BindSubscription(Subscriber);
        Source.ReadPicture();
        Source.CheckPicture(Seen);
        UnbindSubscription(Subscriber);
        if not Seen then
            Error('The reader did not run.');
        CheckAndRemove(EmptyId, 'Empty picture');
    end;

    [Test]
    procedure ReadInTestMethod()
    var
        Row: Record "Tenant Media";
        EmptyId: Guid;
    begin
        Initialize();
        Row.Init();
        Row.ID := EmptyId;
        Row.Description := 'Direct';
        Row.Insert(false);
        Clear(Row);
        Row.Get(EmptyId);
        Row.CalcFields(Content);
    end;

    [Test]
    procedure ReadWithReturnValue()
    var
        Source: Record "TM Empty Source";
        Row: Record "Tenant Media";
        EmptyId: Guid;
    begin
        Initialize();
        Row.Init();
        Row.ID := EmptyId;
        Row.Description := 'Return';
        Row.Insert(false);
        Source.OtherRead(EmptyId, true);
    end;

    [Test]
    procedure ReadNonNullKey()
    var
        Source: Record "TM Empty Source";
        Row: Record "Tenant Media";
        KeyId: Guid;
    begin
        Initialize();
        KeyId := CreateGuid();
        Row.Init();
        Row.ID := KeyId;
        Row.Description := 'Non-null';
        Row.Insert(false);
        Source.OtherRead(KeyId, false);
    end;

    local procedure Initialize()
    var
        Row: Record "Tenant Media";
        EmptyId: Guid;
    begin
        if Row.Get(EmptyId) then
            Error('The null key was already present before the test.');
    end;

    local procedure CheckAndRemove(KeyId: Guid; Expected: Text)
    var
        Row: Record "Tenant Media";
    begin
        Row.Get(KeyId);
        Row.TestField(ID, KeyId);
        Row.TestField(Description, Expected);
        Row.Delete();
        if Row.Get(KeyId) then
            Error('The deleted key still exists.');
    end;
}
