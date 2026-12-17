// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-insert-boolean-method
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

codeunit 51883 "TM Empty ID Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Record_Insert_EmptyMediaIdSubscriber_ReadsBack()
    var
        Source: Record "TM Empty Source";
        Subscriber: Codeunit "TM Empty Subscriber";
        EmptyId: Guid;
    begin
        Initialize();
        BindSubscription(Subscriber);
        Source.ReadPicture();
        UnbindSubscription(Subscriber);
        CheckAndRemove(EmptyId, 'Empty picture');
    end;

    [Test]
    procedure Record_Insert_NullGuidDescription_ReadsBack()
    var
        Row: Record "Tenant Media";
        EmptyId: Guid;
    begin
        Initialize();
        Row.Init();
        Row.ID := EmptyId;
        Row.Description := 'Empty key';
        Row.Insert(false);
        if not IsNullGuid(Row.ID) then
            Error('Insert changed the null ID.');
        CheckAndRemove(EmptyId, 'Empty key');
    end;

    [Test]
    procedure Record_Insert_NonNullGuidDescription_ReadsBack()
    var
        Row: Record "Tenant Media";
        KeyId: Guid;
    begin
        Initialize();
        KeyId := CreateGuid();
        Row.Init();
        Row.ID := KeyId;
        Row.Description := 'Assigned key';
        Row.Insert(false);
        Row.TestField(ID, KeyId);
        CheckAndRemove(KeyId, 'Assigned key');
    end;

    [Test]
    procedure EmptyDescription()
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.Insert(false);
    end;

    [Test]
    procedure SuppliedMimeType()
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.Description := 'Metadata';
        Row."Mime Type" := 'text/plain';
        Row.Insert(false);
    end;

    [Test]
    procedure SuppliedContent()
    var
        Row: Record "Tenant Media";
        Output: OutStream;
    begin
        Row.Init();
        Row.Description := 'Content';
        Row.Content.CreateOutStream(Output);
        Output.WriteText('Example');
        Row.Insert(false);
    end;

    [Test]
    procedure RunTrigger()
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.Description := 'With trigger';
        Row.Insert(true);
    end;

    [Test]
    procedure OmittedArgument()
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.Description := 'Default argument';
        Row.Insert();
    end;

    [Test]
    procedure ReturnUsed()
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.Description := 'Boolean';
        if not Row.Insert(false) then
            Error('Insert returned false.');
    end;

    [Test]
    procedure ThroughRecordRef()
    var
        Row: Record "Tenant Media";
        Ref: RecordRef;
    begin
        Row.Init();
        Row.Description := 'Reference';
        Ref.GetTable(Row);
        Ref.Insert(false);
    end;

    [Test]
    procedure FromHelper()
    begin
        StoreFromHelper();
    end;

    local procedure StoreFromHelper()
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.Description := 'Helper';
        Row.Insert(false);
    end;

    [Test]
    procedure WithIdFilter()
    var
        Row: Record "Tenant Media";
    begin
        Row.SetRange(ID, CreateGuid());
        Row.Init();
        Row.Description := 'Filtered';
        Row.Insert(false);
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
