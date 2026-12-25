// Neighbors of a media import from an InStream that was never created (codeunit 66995 of the corpus,
// streams/instream-outstream/UhUntouchedStreamsAfter.al). "NB Uncreated Measured" holds the corpus shapes on a table of this app,
// "NB Uncreated Refused" one test per neighbor no corpus test measures, "NB Uncreated Kept" shapes main answers.

table 50100 "NB Media Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Name; Text[30]) { }
        field(5; Pic2; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "NB Media Subscribed"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50102 "NB Media Trigger"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    var
        InS: InStream;
        G: Guid;
    begin
        G := Pic.ImportStream(InS, 'icon');
        if Pic.HasValue() then
            Error('a media');
    end;
}

table 50107 "NB Media Delete Subscribed"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50106 "NB Media Delete Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Media Delete Subscribed", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "NB Media Delete Subscribed")
    begin
    end;
}

table 50108 "NB Media Global Delete"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50109 "NB Media Asked"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// Turns OnDatabaseDelete on for one table and counts how often another one is asked for.
codeunit 50114 "NB Media Setup"
{
    SingleInstance = true;

    var
        Asked: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NB Media Global Delete" then
            OnDatabaseDelete := true;
        if TableId = Database::"NB Media Asked" then
            Asked += 1;
    end;

    procedure AskedCount(): Integer
    begin
        exit(Asked);
    end;
}

codeunit 50103 "NB Media Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Media Subscribed", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record "NB Media Subscribed")
    begin
        if Rec.Pic.HasValue() then
            Error('a media');
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB Media Subscribed", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "NB Media Subscribed")
    begin
        if Rec.Pic.HasValue() then
            Error('a media');
    end;
}

codeunit 50110 "NB Uncreated Measured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Media_New()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        AreEqual('No', Format(R.Pic.HasValue()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(R.Pic.MediaId()));
    end;

    [Test]
    procedure Media_New_Insert()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
        Got.Get(1);
        AreEqual('No', Format(Got.Pic.HasValue()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(Got.Pic.MediaId()));
    end;

    [Test]
    procedure Media_New_ReadThenInsert()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        AreEqual('No', Format(R.Pic.HasValue()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(R.Pic.MediaId()));
        R.Insert();
        Got.Get(1);
        AreEqual('No', Format(Got.Pic.HasValue()));
    end;

    [Test]
    procedure MediaSet_New()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pics.ImportStream(InS, 'icon');
        AreEqual('0', Format(R.Pics.Count()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(R.Pics.MediaId()));
    end;

    [Test]
    procedure MediaSet_New_Insert()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pics.ImportStream(InS, 'icon');
        R.Insert();
        Got.Get(1);
        AreEqual('0', Format(Got.Pics.Count()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(Got.Pics.MediaId()));
    end;

    [Test]
    procedure Media_Inserted()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        AreEqual('No', Format(R.Pic.HasValue()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(R.Pic.MediaId()));
    end;

    [Test]
    procedure Media_Inserted_Modify()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
        Got.Get(1);
        AreEqual('No', Format(Got.Pic.HasValue()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(Got.Pic.MediaId()));
    end;

    [Test]
    procedure MediaSet_Inserted()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pics.ImportStream(InS, 'icon');
        AreEqual('0', Format(R.Pics.Count()));
    end;

    [Test]
    procedure Media_Temporary()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        G := T.Pic.ImportStream(InS, 'icon');
        AreEqual('No', Format(T.Pic.HasValue()));
        AreEqual('{00000000-0000-0000-0000-000000000000}', Format(T.Pic.MediaId()));
    end;

    [Test]
    procedure Media_DeleteAll_New_Insert()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        R.DeleteAll();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        AreEqual('No', Format(R.Pic.HasValue()));
        R.Insert();
        Got.Get(1);
        AreEqual('No', Format(Got.Pic.HasValue()));
    end;

    [Test]
    procedure Media_DeleteAll_Inserted_Modify()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        AreEqual('No', Format(R.Pic.HasValue()));
        R.Modify();
        Got.Get(1);
        AreEqual('No', Format(Got.Pic.HasValue()));
    end;

    [Test]
    procedure MediaSet_Temporary()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        G := T.Pics.ImportStream(InS, 'icon');
        AreEqual('0', Format(T.Pics.Count()));
    end;

    local procedure Clean()
    var
        Row: Record "NB Media Row";
    begin
        Row.DeleteAll();
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 50111 "NB Uncreated Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GR: Record "NB Media Row";

    [Test]
    procedure Import_Statement()
    var
        R: Record "NB Media Row";
        InS: InStream;
    begin
        Clean();
        R.Id := 1;
        R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_OtherDescription()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'other');
    end;

    [Test]
    procedure Import_MimeType_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon', 'image/png');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Import_MimeType_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon', 'image/png');
        R.Insert();
    end;

    [Test]
    procedure Import_MimeType_Inserted()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon', 'image/png');
    end;

    [Test]
    procedure Import_MimeType_Temporary()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        G := T.Pic.ImportStream(InS, 'icon', 'image/png');
    end;

    [Test]
    procedure Import_ClearedStream()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        Clear(InS);
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_FilledField()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        Fill(R);
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_FilledSet()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        FillSet(R);
        G := R.Pics.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_AfterInsertTrue()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert(true);
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_AfterInsertFalse()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert(false);
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_AfterGet()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        R.Get(1);
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_AfterFind()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        R.FindFirst();
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_AfterModify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        R.Modify();
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_AfterCommit()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        Commit();
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_AfterOtherWrite()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        Got.Id := 2;
        Got.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_TemporaryInserted()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        T.Insert();
        G := T.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_InsertedFiltered()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        R.SetRange(Id, 1);
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_GlobalInserted()
    var
        InS: InStream;
        G: Guid;
    begin
        Clean();
        GR.Id := 1;
        GR.Insert();
        G := GR.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_InsertedFieldWritten()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        R.Name := 'x';
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_InsertedKeyWritten()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_InsertedRowWithName()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Name := 'x';
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_InsertedOtherMediaFilled()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        Fill2(R);
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_InsertedSubscribed()
    var
        Sub: Record "NB Media Subscribed";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        Sub.Id := 1;
        Sub.Insert();
        G := Sub.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure New_FieldWritten_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        R.Name := 'x';
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure New_FieldWritten_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Name := 'x';
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
    end;

    [Test]
    procedure New_OtherMediaFilled_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        Fill2(R);
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
    end;

    [Test]
    procedure New_SystemFieldWritten_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.SystemId := CreateGuid();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
    end;

    [Test]
    procedure Temporary_FieldWritten()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        T.Name := 'x';
        G := T.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Read_AfterCommit()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Commit();
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterOtherWrite()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Got.Id := 2;
        Got.Insert();
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Insert_AfterOtherWrite()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Got.Id := 2;
        Got.Insert();
        R.Insert();
    end;

    [Test]
    procedure Import_Twice()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        G := R.Pic.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure Import_BothFields()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        G := R.Pics.ImportStream(InS, 'icon');
    end;

    [Test]
    procedure New_Filtered_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.SetRange(Id, 1);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Global_Read()
    var
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        GR.Id := 1;
        G := GR.Pic.ImportStream(InS, 'icon');
        B := GR.Pic.HasValue();
    end;

    [Test]
    procedure Array_Read()
    var
        A: array[2] of Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        A[1].Id := 1;
        G := A[1].Pic.ImportStream(InS, 'icon');
        B := A[1].Pic.HasValue();
    end;

    [Test]
    procedure MediaSet_Inserted_MediaId()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pics.ImportStream(InS, 'icon');
        G := R.Pics.MediaId();
    end;

    [Test]
    procedure MediaSet_Temporary_MediaId()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        G := T.Pics.ImportStream(InS, 'icon');
        G := T.Pics.MediaId();
    end;

    [Test]
    procedure MediaSet_Inserted_Modify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pics.ImportStream(InS, 'icon');
        R.Modify();
    end;

    [Test]
    procedure Media_Temporary_Insert()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        G := T.Pic.ImportStream(InS, 'icon');
        T.Insert();
    end;

    [Test]
    procedure MediaSet_Temporary_Insert()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        T.Id := 1;
        G := T.Pics.ImportStream(InS, 'icon');
        T.Insert();
    end;

    [Test]
    procedure Read_OtherMediaField()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic2.HasValue();
    end;

    [Test]
    procedure Read_SetAfterMediaImport()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        N: Integer;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        N := R.Pics.Count();
    end;

    [Test]
    procedure Read_MediaAfterSetImport()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pics.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_PlainField()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        N: Integer;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        N := R.Id;
    end;

    [Test]
    procedure Read_AssignedToField()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Got.Pic := R.Pic;
    end;

    [Test]
    procedure Read_FormatField()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        Txt: Text;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Txt := Format(R.Pic);
    end;

    [Test]
    procedure Read_FormatRecord()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        Txt: Text;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Txt := Format(R);
    end;

    [Test]
    procedure Read_SetItem()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pics.ImportStream(InS, 'icon');
        G := R.Pics.Item(1);
    end;

    [Test]
    procedure Read_SetInsert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pics.ImportStream(InS, 'icon');
        B := R.Pics.Insert(G);
    end;

    [Test]
    procedure Read_AfterFieldWrite()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Name := 'x';
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterMediaAssigned()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Pic := Got.Pic;
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterFilledAssigned()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        Fill(Got);
        G := R.Pic.ImportStream(InS, 'icon');
        R.Pic := Got.Pic;
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterSetRange()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.SetRange(Id, 1);
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterClear()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Clear(R);
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterInit()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Init();
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterInsert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterModify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Read_AfterAssignedFromOther()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Got := R;
        B := Got.Pic.HasValue();
    end;

    [Test]
    procedure Read_ByValueParameter()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := ByValue(R);
    end;

    [Test]
    procedure Read_ThroughVariant()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        V: Variant;
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        V := R;
        Got := V;
        B := Got.Pic.HasValue();
    end;

    [Test]
    procedure Read_ThroughRecordRef()
    var
        R: Record "NB Media Row";
        RR: RecordRef;
        InS: InStream;
        G: Guid;
        Txt: Text;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        RR.GetTable(R);
        Txt := Format(RR.Field(2).Value());
    end;

    [Test]
    procedure Insert_FalseArgument()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert(false);
    end;

    [Test]
    procedure Insert_TrueArgument()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert(true);
    end;

    [Test]
    procedure Insert_Guarded()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');if not R.Insert() then Error('no row');
    end;

    [Test]
    procedure Insert_AfterFieldWrite()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Name := 'x';
        R.Insert();
    end;

    [Test]
    procedure Insert_AfterSetRange()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.SetRange(Id, 1);
        R.Insert();
    end;

    [Test]
    procedure Insert_AfterCommit()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Commit();
        R.Insert();
    end;

    [Test]
    procedure Insert_DuplicateKey()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        Got.Id := 1;
        Got.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
    end;

    [Test]
    procedure Insert_DuplicateKey_AssertError()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        Txt: Text;
    begin
        Clean();
        R.Id := 1;
        Got.Id := 1;
        Got.Insert();
        G := R.Pic.ImportStream(InS, 'icon');asserterror R.Insert();
        Txt := GetLastErrorText();
    end;

    [Test]
    procedure Insert_InUsedTry()
    var
        R: Record "NB Media Row";
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        B := TryImportInsert(R);
    end;

    [Test]
    procedure Insert_TwiceSameVariable()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
        R.Id := 2;
        R.Insert();
    end;

    [Test]
    procedure Insert_ThenModify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
        R.Modify();
    end;

    [Test]
    procedure Insert_OfCopy()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Got := R;
        Got.Insert();
    end;

    [Test]
    procedure Insert_TransferFields()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        Got.TransferFields(R);
        Got.Insert();
    end;

    [Test]
    procedure Insert_Subscribed()
    var
        Sub: Record "NB Media Subscribed";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        Sub.Id := 1;
        G := Sub.Pic.ImportStream(InS, 'icon');
        Sub.Insert();
    end;

    [Test]
    procedure Modify_Subscribed()
    var
        Sub: Record "NB Media Subscribed";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        Sub.Id := 1;
        Sub.Insert();
        G := Sub.Pic.ImportStream(InS, 'icon');
        Sub.Modify();
    end;

    [Test]
    procedure Modify_NewRecord()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
    end;

    [Test]
    procedure Modify_FalseArgument()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify(false);
    end;

    [Test]
    procedure Modify_TrueArgument()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify(true);
    end;

    [Test]
    procedure Modify_Guarded()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');if not R.Modify() then Error('no row');
    end;

    [Test]
    procedure Modify_AfterFieldWrite()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Name := 'x';
        R.Modify();
    end;

    [Test]
    procedure Modify_AfterCommit()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        Commit();
        R.Modify();
    end;

    [Test]
    procedure Modify_RowGone()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        Got.Get(1);
        Got.Delete();
        R.Modify();
    end;

    [Test]
    procedure Modify_RowChanged()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        Got.Get(1);
        Got.Name := 'x';
        Got.Modify();
        R.Modify();
    end;

    [Test]
    procedure Modify_Twice()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
        R.Modify();
    end;

    [Test]
    procedure Delete_Inserted()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Delete();
    end;

    [Test]
    procedure Rename_Inserted()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Rename(2);
    end;

    [Test]
    procedure ImportInOnInsertTrigger()
    var
        Trg: Record "NB Media Trigger";
    begin
        Clean();
        Trg.Id := 1;
        Trg.Insert(true);
    end;

    [Test]
    procedure AssignedBlank_Read()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := R2;
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AssignedBlank_Insert()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := R2;
        R.Insert();
    end;

    [Test]
    procedure AssignedBlank_Modify()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R := R2;
        R.Modify();
    end;

    [Test]
    procedure AssignedFilled_Read()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := R2;
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AssignedFilled_Insert()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := R2;
        R.Insert();
    end;

    [Test]
    procedure AssignedFilled_Modify()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R := R2;
        R.Modify();
    end;

    [Test]
    procedure AssignedVariant_Read()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        V: Variant;
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        V := R2;
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := V;
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AssignedVariant_Insert()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        V: Variant;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        V := R2;
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := V;
        R.Insert();
    end;

    [Test]
    procedure AssignedVariant_Modify()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        V: Variant;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        V := R2;
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R := V;
        R.Modify();
    end;

    [Test]
    procedure AssignedSetTable_Read()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        RR: RecordRef;
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        RR.GetTable(R2);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        RR.SetTable(R);
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AssignedSetTable_Insert()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        RR: RecordRef;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        RR.GetTable(R2);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        RR.SetTable(R);
        R.Insert();
    end;

    [Test]
    procedure AssignedSetTable_Modify()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        RR: RecordRef;
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R2.Id := 2;
        Fill(R2);
        RR.GetTable(R2);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        RR.SetTable(R);
        R.Modify();
    end;

    [Test]
    procedure AssignedFunctionResult_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := Made();
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AssignedFunctionResult_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := Made();
        R.Insert();
    end;

    [Test]
    procedure AssignedFunctionResult_Modify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R := Made();
        R.Modify();
    end;

    [Test]
    procedure AssignedItself_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R := R;
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AssignedBefore_Read()
    var
        R: Record "NB Media Row";
        R2: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R := R2;
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Rollback_InsertThenImport()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        asserterror Error('x');
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Rollback_CommitInsertThenImport()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        Commit();
        R.Id := 1;
        R.Insert();
        asserterror Error('x');
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Rollback_InsertThenImport_Modify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        asserterror Error('x');
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
    end;

    [Test]
    procedure Rollback_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        asserterror Error('x');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Rollback_New_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        asserterror Error('x');
        R.Insert();
    end;

    [Test]
    procedure Rollback_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        asserterror Error('x');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Rollback_Inserted_Modify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        asserterror Error('x');
        R.Modify();
    end;

    [Test]
    procedure Rollback_CommitInserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        Commit();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        asserterror Error('x');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Rollback_FailedRun_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        Commit();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := Codeunit.Run(Codeunit::"NB Fails");
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure Rollback_Temporary_Read()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        T.Id := 1;
        G := T.Pic.ImportStream(InS, 'icon');
        asserterror Error('x');
        B := T.Pic.HasValue();
    end;

    [Test]
    procedure GuardedInsertIfThen_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        if R.Insert() then;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure GuardedInsertIfThen_Modify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        if R.Insert() then;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
    end;

    [Test]
    procedure GuardedInsertAssigned_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        B := R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure GuardedInsertAssigned_Modify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        B := R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
    end;

    [Test]
    procedure GuardedInsertNot_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        if not R.Insert() then
            Error('x');
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure GuardedInsertNot_Modify()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        if not R.Insert() then
            Error('x');
        G := R.Pic.ImportStream(InS, 'icon');
        R.Modify();
    end;

    [Test]
    procedure GuardedInsertIfThen_SetRead()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        N: Integer;
    begin
        Clean();
        R.Id := 1;
        if R.Insert() then;
        G := R.Pics.ImportStream(InS, 'icon');
        N := R.Pics.Count();
    end;

    [Test]
    procedure VarParameterLocal_ImportAndRead()
    var
        R: Record "NB Media Row";
    begin
        Clean();
        R.Id := 1;
        ImportAndRead(R);
    end;

    [Test]
    procedure VarParameterLocal_ImportAndInsert()
    var
        R: Record "NB Media Row";
    begin
        Clean();
        R.Id := 1;
        ImportAndInsert(R);
    end;

    [Test]
    procedure VarParameterLocal_InsertImportModify()
    var
        R: Record "NB Media Row";
    begin
        Clean();
        R.Id := 1;
        InsertImportModify(R);
    end;

    [Test]
    procedure VarParameterGlobal_ImportAndRead()
    begin
        Clean();
        Clear(GR);
        GR.Id := 1;
        ImportAndRead(GR);
    end;

    [Test]
    procedure VarParameterGlobal_ImportAndInsert()
    begin
        Clean();
        Clear(GR);
        GR.Id := 1;
        ImportAndInsert(GR);
    end;

    [Test]
    procedure VarParameterGlobal_InsertImportModify()
    begin
        Clean();
        Clear(GR);
        GR.Id := 1;
        InsertImportModify(GR);
    end;

    [Test]
    procedure VarParameterArrayElement_ImportAndRead()
    var
        A: array[2] of Record "NB Media Row";
    begin
        Clean();
        A[1].Id := 1;
        ImportAndRead(A[1]);
    end;

    [Test]
    procedure VarParameterArrayElement_ImportAndInsert()
    var
        A: array[2] of Record "NB Media Row";
    begin
        Clean();
        A[1].Id := 1;
        ImportAndInsert(A[1]);
    end;

    [Test]
    procedure VarParameterArrayElement_InsertImportModify()
    var
        A: array[2] of Record "NB Media Row";
    begin
        Clean();
        A[1].Id := 1;
        InsertImportModify(A[1]);
    end;

    [Test]
    procedure VarParameterLocal_Import()
    var
        R: Record "NB Media Row";
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        ImportOnly(R);
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure VarParameterLocal_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := HasValue(R);
    end;

    [Test]
    procedure VarParameterLocal_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        InsertOnly(R);
    end;

    [Test]
    procedure VarParameterLocal_InsertBefore()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Id := 1;
        InsertOnly(R);
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure ValueParameter_ImportAndRead()
    var
        R: Record "NB Media Row";
    begin
        Clean();
        R.Id := 1;
        ImportAndReadCopy(R);
    end;

    [Test]
    procedure InUsedTry_Read()
    var
        B: Boolean;
    begin
        Clean();
        B := TryLocal();
        if not B then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure KeyNotAssigned_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure KeyNotAssigned_Insert()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        G := R.Pic.ImportStream(InS, 'icon');
        R.Insert();
    end;

    [Test]
    procedure KeyNotAssigned_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure KeyNotAssigned_Temporary_Read()
    var
        T: Record "NB Media Row" temporary;
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        G := T.Pic.ImportStream(InS, 'icon');
        B := T.Pic.HasValue();
    end;

    [Test]
    procedure SetCurrentKeyBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.SetCurrentKey(Name);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure SetCurrentKeyBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.SetCurrentKey(Name);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AscendingBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Ascending(false);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure AscendingBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Ascending(false);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure InitBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Init();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure InitBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Init();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure FailedGetBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        if R.Get(9) then;
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure FailedGetBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        if R.Get(9) then;
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure IsEmptyBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        B := R.IsEmpty();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure IsEmptyBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        B := R.IsEmpty();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure ValidateBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Validate(Id, 1);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure ValidateBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Validate(Id, 1);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure DeleteAllTwiceBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        R.DeleteAll();
        R.DeleteAll();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure DeleteAllTrueBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        R.DeleteAll(true);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure DeleteAllTrueBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        R.DeleteAll(true);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure DeleteAllAfterKey_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        R.Id := 1;
        R.DeleteAll();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure DeleteAllSubscribedBefore_New_Read()
    var
        R: Record "NB Media Delete Subscribed";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure SecurityFiltering_New_Read()
    var
        [SecurityFiltering(SecurityFilter::Ignored)]
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure NamedReturn_New_Read()
    var
        R: Record "NB Media Row";
    begin
        Clean();
        R := MadeByImport();
    end;

    [Test]
    procedure DeleteAllGlobalTriggerBefore_New_Read()
    var
        R: Record "NB Media Global Delete";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        R.DeleteAll();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure ResetBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Reset();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure ResetBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        R.Reset();
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure ClearBefore_New_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        Clear(R);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure ClearBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        Clear(R);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure GetTableBefore_New_Read()
    var
        R: Record "NB Media Row";
        RR: RecordRef;
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        RR.GetTable(R);
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    [Test]
    procedure GetTableBefore_Inserted_Read()
    var
        R: Record "NB Media Row";
        RR: RecordRef;
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Clean();
        RR.GetTable(R);
        R.Id := 1;
        R.Insert();
        G := R.Pic.ImportStream(InS, 'icon');
        B := R.Pic.HasValue();
    end;

    local procedure MadeByImport() Row: Record "NB Media Row"
    var
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Row.Id := 1;
        G := Row.Pic.ImportStream(InS, 'icon');
        B := Row.Pic.HasValue();
    end;

    local procedure Made() Row: Record "NB Media Row"
    begin
        Row.Id := 1;
    end;

    local procedure ImportAndRead(var Row: Record "NB Media Row")
    var
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        G := Row.Pic.ImportStream(InS, 'icon');
        B := Row.Pic.HasValue();
    end;

    local procedure ImportAndInsert(var Row: Record "NB Media Row")
    var
        InS: InStream;
        G: Guid;
    begin
        G := Row.Pic.ImportStream(InS, 'icon');
        Row.Insert();
    end;

    local procedure InsertImportModify(var Row: Record "NB Media Row")
    var
        InS: InStream;
        G: Guid;
    begin
        Row.Insert();
        G := Row.Pic.ImportStream(InS, 'icon');
        Row.Modify();
    end;

    local procedure ImportAndReadCopy(Row: Record "NB Media Row")
    var
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        G := Row.Pic.ImportStream(InS, 'icon');
        B := Row.Pic.HasValue();
    end;

    local procedure ImportOnly(var Row: Record "NB Media Row")
    var
        InS: InStream;
        G: Guid;
    begin
        G := Row.Pic.ImportStream(InS, 'icon');
    end;

    local procedure HasValue(var Row: Record "NB Media Row"): Boolean
    begin
        exit(Row.Pic.HasValue());
    end;

    local procedure InsertOnly(var Row: Record "NB Media Row")
    begin
        Row.Insert();
    end;

    [TryFunction]
    local procedure TryLocal()
    var
        Row: Record "NB Media Row";
        InS: InStream;
        G: Guid;
        B: Boolean;
    begin
        Row.Id := 1;
        G := Row.Pic.ImportStream(InS, 'icon');
        B := Row.Pic.HasValue();
    end;

    local procedure Clean()
    var
        Row: Record "NB Media Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Fill(var Row: Record "NB Media Row")
    var
        Src: Record "NB Png";
        InS: InStream;
    begin
        Png(Src);
        Src.Data.CreateInStream(InS);
        Row.Pic.ImportStream(InS, 'a');
    end;

    local procedure FillSet(var Row: Record "NB Media Row")
    var
        Src: Record "NB Png";
        InS: InStream;
    begin
        Png(Src);
        Src.Data.CreateInStream(InS);
        Row.Pics.ImportStream(InS, 'a');
    end;

    local procedure Fill2(var Row: Record "NB Media Row")
    var
        Src: Record "NB Png";
        InS: InStream;
    begin
        Png(Src);
        Src.Data.CreateInStream(InS);
        Row.Pic2.ImportStream(InS, 'a');
    end;

    local procedure ByValue(Row: Record "NB Media Row"): Boolean
    begin
        exit(Row.Pic.HasValue());
    end;

    [TryFunction]
    local procedure TryImportInsert(var Row: Record "NB Media Row")
    var
        InS: InStream;
        G: Guid;
    begin
        G := Row.Pic.ImportStream(InS, 'icon');
        Row.Insert();
    end;

    local procedure Png(var Src: Record "NB Png")
    var
        Base64: Codeunit "NB Png Bytes";
    begin
        Base64.Write(Src);
    end;
}

codeunit 50113 "NB Fails"
{
    trigger OnRun()
    begin
        Error('x');
    end;
}

codeunit 50112 "NB Uncreated Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GR: Record "NB Media Row";

    // One test, because the table is asked for once per session.
    [Test]
    procedure Control_DeleteAll_AsksTheTriggerSetup()
    var
        TempR: Record "NB Media Asked" temporary;
        R: Record "NB Media Asked";
        Setup: Codeunit "NB Media Setup";
    begin
        TempR.DeleteAll();
        AreEqual('0', Format(Setup.AskedCount()));
        R.DeleteAll();
        AreEqual('1', Format(Setup.AskedCount()));
    end;

    [Test]
    procedure Control_NoImport_HasValue()
    var
        R: Record "NB Media Row";
    begin
        Clean();
        R.Id := 1;
        IsFalse(R.Pic.HasValue());
        R.Insert();
        IsFalse(R.Pic.HasValue());
        AreEqual('0', Format(R.Pics.Count()));
    end;

    [Test]
    procedure Control_FilledField_HasValue()
    var
        R: Record "NB Media Row";
    begin
        Clean();
        R.Id := 1;
        Fill(R);
        IsTrue(R.Pic.HasValue());
        IsFalse(IsNullGuid(R.Pic.MediaId()));
        FillSet(R);
        AreEqual('1', Format(R.Pics.Count()));
        IsFalse(IsNullGuid(R.Pics.MediaId()));
    end;

    [Test]
    procedure Control_ReadAfterRefill()
    var
        R: Record "NB Media Row";
        Got: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        Got.Id := 1;
        Got.Insert();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.Get(1);
        IsFalse(R.Pic.HasValue());
        R.Name := 'x';
        R.Modify();
    end;

    [Test]
    procedure Control_ModifyAllAndDeleteAll()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon');
        R.ModifyAll(Name, 'x');
        R.DeleteAll();
    end;

    [Test]
    procedure Control_MimeType_Answer()
    var
        R: Record "NB Media Row";
        InS: InStream;
        G: Guid;
    begin
        Clean();
        R.Id := 1;
        G := R.Pic.ImportStream(InS, 'icon', 'image/png');
        IsTrue(IsNullGuid(G));
    end;

    [Test]
    procedure Control_FunctionResultField()
    var
    begin
        Clean();
        IsFalse(Made().Pic.HasValue());
    end;

    local procedure Clean()
    var
        Row: Record "NB Media Row";
    begin
        Row.DeleteAll();
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure IsTrue(Value: Boolean)
    begin
        if not Value then
            Error('expected true');
    end;

    local procedure IsFalse(Value: Boolean)
    begin
        if Value then
            Error('expected false');
    end;

    local procedure Fill(var Row: Record "NB Media Row")
    var
        Src: Record "NB Png";
        InS: InStream;
    begin
        Png(Src);
        Src.Data.CreateInStream(InS);
        Row.Pic.ImportStream(InS, 'a');
    end;

    local procedure FillSet(var Row: Record "NB Media Row")
    var
        Src: Record "NB Png";
        InS: InStream;
    begin
        Png(Src);
        Src.Data.CreateInStream(InS);
        Row.Pics.ImportStream(InS, 'a');
    end;

    local procedure Made() Row: Record "NB Media Row"
    begin
        Row.Id := 1;
    end;

    local procedure Png(var Src: Record "NB Png")
    var
        Base64: Codeunit "NB Png Bytes";
    begin
        Base64.Write(Src);
    end;
}

table 50104 "NB Png"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50105 "NB Png Bytes"
{
    // A 1 x 1 PNG.
    procedure Write(var Src: Record "NB Png")
    var
        OutS: OutStream;
        B: Byte;
        Hex: Text;
        i: Integer;
    begin
        Hex := '89504E470D0A1A0A0000000D4948445200000001000000010802000000907753DE0000000C49444154789C63F8CFC0000003010100C9FE92EF0000000049454E44AE426082';
        Src.Data.CreateOutStream(OutS);
        for i := 1 to StrLen(Hex) div 2 do begin
            B := (StrPos('0123456789ABCDEF', CopyStr(Hex, 2 * i - 1, 1)) - 1) * 16 + StrPos('0123456789ABCDEF', CopyStr(Hex, 2 * i, 1)) - 1;
            OutS.Write(B);
        end;
    end;
}
