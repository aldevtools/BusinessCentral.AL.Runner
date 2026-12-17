// Scope: in-scope (Cloud). Uses only platform records.
// BC versions: 27.5, 28.5, 29.0

// local object: the empty Media field supplies the ID to the subscriber.
table 68536 "TM Empty Source"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Entry; Integer) { }
        field(2; Picture; Media) { }
        field(3; Checked; Boolean) { }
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

    procedure CheckPicture(var Seen: Boolean)
    begin
        OnCheckPicture(Rec, Seen);
    end;

    procedure AutoWrite()
    begin
        OnAutoWrite(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAutoWrite(var Source: Record "TM Empty Source")
    begin
    end;

    procedure CheckAbsent(var Seen: Boolean)
    begin
        OnCheckAbsent(Rec, Seen);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCheckAbsent(var Source: Record "TM Empty Source"; var Seen: Boolean)
    begin
    end;

    procedure SingleRead(var Seen: Boolean)
    begin
        OnSingleRead(Rec, Seen);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSingleRead(var Source: Record "TM Empty Source"; var Seen: Boolean)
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

    [EventSubscriber(ObjectType::Table, Database::"TM Empty Source", 'OnAutoWrite', '', false, false)]
    local procedure AutoWrite(var Source: Record "TM Empty Source")
    var
        Row: Record "Tenant Media";
    begin
        Row.Init();
        Row.ID := Source.Picture.MediaId();
        Row.Description := 'Empty picture';
        Row.Insert(false);
    end;

    [EventSubscriber(ObjectType::Table, Database::"TM Empty Source", 'OnCheckAbsent', '', false, false)]
    local procedure CheckAbsent(var Source: Record "TM Empty Source"; var Seen: Boolean)
    var
        Row: Record "Tenant Media";
    begin
        if Row.Get(Source.Picture.MediaId()) then
            Error('Deleted media was still visible.');
        Seen := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"TM Empty Source", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "TM Empty Source"; RunTrigger: Boolean)
    var
        Row: Record "Tenant Media";
    begin
        Row.Get(Rec.Picture.MediaId());
        Row.CalcFields(Content);
        if Row.Content.HasValue() or (Row.Content.Length() <> 0) then
            Error('Expected empty content.');
        Rec.Checked := true;
    end;
}

// local object: the reader lifetime is the variable under test.
codeunit 68545 "REC Empty Single Reader"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"TM Empty Source", 'OnSingleRead', '', false, false)]
    local procedure SingleRead(var Source: Record "TM Empty Source"; var Seen: Boolean)
    var
        Row: Record "Tenant Media";
    begin
        Row.Get(Source.Picture.MediaId());
        Row.CalcFields(Content);
        if Row.Content.HasValue() or (Row.Content.Length() <> 0) then
            Error('Expected empty content.');
        Seen := true;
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

    [Test]
    procedure Record_CalcFields_DirectWriter_Empty()
    var
        Source: Record "TM Empty Source";
        Row: Record "Tenant Media";
        EmptyId: Guid;
        Seen: Boolean;
    begin
        Initialize();
        Row.Init();
        Row.ID := EmptyId;
        Row.Description := 'Empty picture';
        Row.Insert(false);
        Source.CheckPicture(Seen);
        if not Seen then
            Error('The reader did not run.');
        CheckAndRemove(EmptyId, 'Empty picture');
    end;

    [Test]
    procedure Record_CalcFields_AutoWriter_Empty()
    var
        Source: Record "TM Empty Source";
        EmptyId: Guid;
        Seen: Boolean;
    begin
        Initialize();
        Source.AutoWrite();
        Source.CheckPicture(Seen);
        if not Seen then
            Error('The reader did not run.');
        CheckAndRemove(EmptyId, 'Empty picture');
    end;

    [Test]
    procedure Record_CalcFields_AfterDelete_Absent()
    var
        Source: Record "TM Empty Source";
        Row: Record "Tenant Media";
        EmptyId: Guid;
        Seen: Boolean;
    begin
        Initialize();
        Row.Init();
        Row.ID := EmptyId;
        Row.Description := 'Empty picture';
        Row.Insert(false);
        Row.Delete();
        Source.CheckAbsent(Seen);
        if not Seen then
            Error('The reader did not run.');
    end;

    [Test]
    procedure Record_CalcFields_SingleReader_Empty()
    var
        Source: Record "TM Empty Source";
        Row: Record "Tenant Media";
        EmptyId: Guid;
        Seen: Boolean;
    begin
        Initialize();
        Row.Init();
        Row.ID := EmptyId;
        Row.Description := 'Empty picture';
        Row.Insert(false);
        Source.SingleRead(Seen);
        if not Seen then
            Error('The reader did not run.');
        CheckAndRemove(EmptyId, 'Empty picture');
    end;

    [Test]
    procedure Record_CalcFields_AfterInsertReader_Empty()
    var
        Source: Record "TM Empty Source";
        Row: Record "Tenant Media";
        EmptyId: Guid;
        Seen: Boolean;
    begin
        Initialize();
        Row.Init();
        Row.ID := EmptyId;
        Row.Description := 'Empty picture';
        Row.Insert(false);
        Source.Entry := 1;
        Source.Insert(false);
        Seen := Source.Checked;
        Source.Delete();
        if not Seen then
            Error('The reader did not run.');
        CheckAndRemove(EmptyId, 'Empty picture');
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
