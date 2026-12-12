// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-system-tables
// Scope: in-scope (Tenant Media and Tenant Media Set are Scope = Cloud)
// Fixtures used: Probe Observer (69160); self-contained objects 75849 - 75852
// Probe: runner issue 10540.
//        (1) Tenant Media: Insert(true) and Insert(false) of a new row (ID, Content written through an OutStream, Mime Type,
//        Description, File Name, Company Name, no content, null ID), the row afterwards (Get, Count of its ID, every column,
//        the content read back), a second Insert of the same ID, Modify and Delete with and without triggers, and what a Media
//        field that holds the ID shows (HasValue, ExportStream) before and after the Tenant Media row is deleted.
//        (2) Tenant Media Set: FindSet, FindFirst, FindLast, Find('-'), IsEmpty and Count on an unused set ID; the rows of a
//        set of two imported items (FindSet loop, filters on Company Name, Media ID, Media Index), the rows of a set imported
//        into a temporary record, what Delete of the owning row, MediaSet.Insert and MediaSet.Remove do to the rows, and an
//        Insert and Delete of a Tenant Media Set row from AL code.
//        Every write runs in a codeunit of its own (Codeunit.Run): an error BC raises is observed and the test goes on.
//        Media ids are GUIDs and are never printed: relations only. Rows written to Tenant Media and Tenant Media Set are deleted
//        at the end of each case.
// Facts (BC 27.5, 28.5 and 29.0, all the same):
//   Tenant Media Insert(true) runs the OnInsert trigger, which raises TestField errors for ID, Description, Height and Width (in that order of
//   the columns; Mime Type, File Name, Company Name and Content are not required). Insert(false) accepts any of them empty. Modify(true)
//   raises 'Cannot modify a media record' (NotSupported); Modify(false) works. Delete(true) and Delete(false) work.
//   Tenant Media Set: FindSet, FindFirst, FindLast, Find and Count on an unused set id find nothing and raise nothing; the rows of a
//   MediaSet import are readable by set id, Company Name, Media Index and Media ID (Media ID filters through a FieldRef).
//   Deleting the owner row of a MediaSet removes its Tenant Media Set rows and the Tenant Media rows of its items.
// BC versions: 27, 28, 29

table 75849 "LT TM2 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 75850 "LT TM2 Step"
{
    var
        Step: Text;
        RunTrigger: Boolean;
        WithCompany: Boolean;
        WithContent: Boolean;
        WithNullId: Boolean;
        Mime: Text;
        Extra: Text;
        MediaGuid: Guid;
        SetGuid: Guid;
        ItemGuid: Guid;
        Result: Text;

    procedure SetStep(NewStep: Text; NewRunTrigger: Boolean; NewMediaGuid: Guid)
    begin
        Step := NewStep;
        RunTrigger := NewRunTrigger;
        MediaGuid := NewMediaGuid;
        Result := '';
        WithCompany := false;
        WithContent := true;
        WithNullId := false;
        Mime := '';
        Extra := '';
    end;

    procedure SetInsert(NewWithCompany: Boolean; NewWithContent: Boolean; NewWithNullId: Boolean; NewMime: Text; NewExtra: Text)
    begin
        WithCompany := NewWithCompany;
        WithContent := NewWithContent;
        WithNullId := NewWithNullId;
        Mime := NewMime;
        Extra := NewExtra;
    end;

    procedure SetSets(NewSetGuid: Guid; NewItemGuid: Guid)
    begin
        SetGuid := NewSetGuid;
        ItemGuid := NewItemGuid;
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;

    procedure GetMediaGuid(): Guid
    begin
        exit(MediaGuid);
    end;

    procedure GetSetGuid(): Guid
    begin
        exit(SetGuid);
    end;

    procedure GetItemGuid(): Guid
    begin
        exit(ItemGuid);
    end;

    local procedure TextStream(var TempBlob: Codeunit "Temp Blob"; var InS: InStream)
    var
        OutS: OutStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('Test content');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
    end;

    local procedure OwnRow(var Row: Record "LT TM2 Row"; Id: Integer)
    begin
        if not Row.Get(Id) then begin
            Row.Init();
            Row.Id := Id;
            Row.Insert();
        end;
    end;

    local procedure Row(Id: Guid): Text
    var
        TM: Record "Tenant Media";
        InS: InStream;
        Company: Text;
        Content: Text;
    begin
        TM.SetRange(ID, Id);
        if TM.IsEmpty() then
            exit('no row');
        TM.FindFirst();
        TM.CalcFields(Content);
        if TM."Company Name" = CompanyName() then
            Company := '<CompanyName()>'
        else
            Company := '[' + TM."Company Name" + ']';
        if TM.Content.HasValue() then begin
            TM.Content.CreateInStream(InS);
            InS.ReadText(Content);
        end;
        exit('count=' + Format(TM.Count()) + '|Description=' + TM.Description + '|Mime Type=' + TM."Mime Type" + '|File Name=' + TM."File Name" +
            '|Height=' + Format(TM.Height) + '|Width=' + Format(TM.Width) + '|Company Name=' + Company + '|Prohibit Cache=' + Format(TM."Prohibit Cache") +
            '|Creating User empty=' + Format(TM."Creating User" = '') + '|Expiration empty=' + Format(TM."Expiration Date" = 0DT) +
            '|Security Token empty=' + Format(TM."Security Token" = '') + '|hasvalue=' + Format(TM.Content.HasValue()) + '|len=' + Format(TM.Content.Length()) + '|content=' + Content);
    end;

    local procedure PicFacts(RowId: Integer): Text
    var
        PicRow: Record "LT TM2 Row";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        Facts: Text;
    begin
        PicRow.Get(RowId);
        Facts := 'pic hasvalue=' + Format(PicRow.Pic.HasValue()) + ' mediaid = id=' + Format(PicRow.Pic.MediaId() = MediaGuid);
        TempBlob.CreateOutStream(OutS);
        if TryExport(PicRow, OutS) then
            Facts += ' export len=' + Format(TempBlob.Length())
        else
            Facts += ' export error';
        exit(Facts);
    end;

    [TryFunction]
    local procedure TryExport(var PicRow: Record "LT TM2 Row"; var OutS: OutStream)
    begin
        PicRow.Pic.ExportStream(OutS);
    end;

    local procedure SetRows(Id: Guid): Text
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, Id);
        exit('tms count=' + Format(TMS.Count()));
    end;

    trigger OnRun()
    var
        TM: Record "Tenant Media";
        TMS: Record "Tenant Media Set";
        PicRow: Record "LT TM2 Row";
        TempPics: Record "LT TM2 Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        InS: InStream;
        OutS: OutStream;
        NullGuid: Guid;
    begin
        case Step of
            // WithCompany, WithContent, WithNullId, Mime and Extra (the columns to set, see below) come from SetInsert.
            'tm insert':
                begin
                    TM.Init();
                    if WithNullId then
                        MediaGuid := NullGuid
                    else
                        TM.ID := MediaGuid;
                    if WithCompany then
                        TM."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(TM."Company Name"));
                    if Mime <> '' then
                        TM."Mime Type" := CopyStr(Mime, 1, MaxStrLen(TM."Mime Type"));
                    // Extra: letters of the columns to set: D Description, F File Name, H Height, W Width.
                    if StrPos(Extra, 'D') > 0 then
                        TM.Description := 'desc';
                    if StrPos(Extra, 'F') > 0 then
                        TM."File Name" := 'f.png';
                    if StrPos(Extra, 'H') > 0 then
                        TM.Height := 7;
                    if StrPos(Extra, 'W') > 0 then
                        TM.Width := 9;
                    if WithContent then begin
                        TM.Content.CreateOutStream(OutS);
                        OutS.WriteText('Test content');
                    end;
                    Result := Format(TM.Insert(RunTrigger));
                    if not WithNullId then
                        Result += ' / ' + Row(MediaGuid);
                end;
            'tm modify':
                begin
                    TM.Get(MediaGuid);
                    TM.Description := 'changed';
                    Result := Format(TM.Modify(RunTrigger)) + ' / ' + Row(MediaGuid);
                end;
            'tm delete':
                begin
                    TM.Get(MediaGuid);
                    Result := Format(TM.Delete(RunTrigger)) + ' / ' + Row(MediaGuid);
                end;
            'tm delete if exists':
                begin
                    if TM.Get(MediaGuid) then
                        TM.Delete();
                    Result := Row(MediaGuid);
                end;
            // A media field of an own row that holds the id of the Tenant Media row.
            'pic set':
                begin
                    OwnRow(PicRow, 1);
                    RecRef.GetTable(PicRow);
                    RecRef.Field(PicRow.FieldNo(Pic)).Value(MediaGuid);
                    RecRef.Modify();
                    Result := PicFacts(1);
                end;
            'pic facts':
                Result := PicFacts(1);
            'pic row delete':
                begin
                    if PicRow.Get(1) then
                        PicRow.Delete();
                    Result := 'deleted';
                end;
            // The Tenant Media Set rows. Own row 2 gets a MediaSet of two imported items.
            'set import':
                begin
                    OwnRow(PicRow, 2);
                    TextStream(TempBlob, InS);
                    PicRow.Pics.ImportStream(InS, 'a');
                    TextStream(TempBlob, InS);
                    PicRow.Pics.ImportStream(InS, 'b');
                    PicRow.Modify();
                    SetGuid := PicRow.Pics.MediaId();
                    ItemGuid := PicRow.Pics.Item(1);
                    MediaGuid := PicRow.Pics.Item(2);
                    Result := 'imported / ' + SetRows(SetGuid);
                end;
            'set import into temp':
                begin
                    TempPics.Init();
                    TempPics.Id := 3;
                    TempPics.Insert();
                    TextStream(TempBlob, InS);
                    TempPics.Pics.ImportStream(InS, 'a');
                    TempPics.Modify();
                    SetGuid := TempPics.Pics.MediaId();
                    ItemGuid := TempPics.Pics.Item(1);
                    Result := 'imported / pics count=' + Format(TempPics.Pics.Count()) + ' / ' + SetRows(SetGuid);
                end;
            'set row delete':
                begin
                    PicRow.Get(2);
                    PicRow.Delete();
                    Result := 'row deleted / ' + SetRows(SetGuid) + ' / item 1 tm row=' + Format(TM.Get(ItemGuid));
                end;
            'set remove item':
                begin
                    PicRow.Get(2);
                    Result := 'remove=' + Format(PicRow.Pics.Remove(ItemGuid));
                    PicRow.Modify();
                    Result += ' / pics count=' + Format(PicRow.Pics.Count()) + ' / ' + SetRows(SetGuid) + ' / item 1 tm row=' + Format(TM.Get(ItemGuid));
                end;
            // MediaGuid is the id of an inserted Tenant Media row.
            'set insert item':
                begin
                    PicRow.Get(2);
                    Result := 'insert=' + Format(PicRow.Pics.Insert(MediaGuid));
                    PicRow.Modify();
                    Result += ' / pics count=' + Format(PicRow.Pics.Count()) + ' / ' + SetRows(SetGuid);
                end;
            'set cleanup':
                begin
                    if PicRow.Get(2) then
                        PicRow.Delete();
                    if TM.Get(ItemGuid) then
                        TM.Delete();
                    if TM.Get(MediaGuid) then
                        TM.Delete();
                    TMS.SetRange(ID, SetGuid);
                    TMS.DeleteAll();
                    Result := SetRows(SetGuid);
                end;
            // A Tenant Media Set row from AL code; MediaGuid is the Media ID, SetGuid the set id.
            'tms insert row':
                begin
                    TMS.Init();
                    TMS.ID := SetGuid;
                    TMS."Media Index" := 5;
                    TMS."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(TMS."Company Name"));
                    Result := Format(TMS.Insert(RunTrigger)) + ' / ' + SetRows(SetGuid);
                end;
            'tms delete rows':
                begin
                    TMS.SetRange(ID, SetGuid);
                    TMS.DeleteAll(RunTrigger);
                    Result := 'deleted / ' + SetRows(SetGuid);
                end;
        end;
    end;
}

codeunit 75851 "LT Tenant Media Insert"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    // Error texts carry the media id in braces: it changes per run.
    local procedure ScrubIds(Value: Text): Text
    var
        StartPos: Integer;
        EndPos: Integer;
    begin
        StartPos := StrPos(Value, '{');
        if StartPos = 0 then
            exit(Value);
        EndPos := StrPos(CopyStr(Value, StartPos), '}');
        if EndPos = 0 then
            exit(Value);
        exit(CopyStr(Value, 1, StartPos) + '<id>' + CopyStr(Value, StartPos + EndPos - 1));
    end;

    local procedure Run(Name: Text; var StepCu: Codeunit "LT TM2 Step")
    begin
        ClearLastError();
        if StepCu.Run() then
            Observer.Observe(Name, 'ok: ' + StepCu.GetResult())
        else
            Observer.Observe(Name, 'error: ' + ScrubIds(GetLastErrorText()) + ' | ' + GetLastErrorCode());
    end;

    local procedure Insert(Name: Text; RunTrigger: Boolean; Id: Guid; WithCompany: Boolean; WithContent: Boolean; WithNullId: Boolean; Mime: Text; Extra: Text)
    var
        StepCu: Codeunit "LT TM2 Step";
    begin
        StepCu.SetStep('tm insert', RunTrigger, Id);
        StepCu.SetInsert(WithCompany, WithContent, WithNullId, Mime, Extra);
        Run(Name, StepCu);
    end;

    local procedure Other(Name: Text; Step: Text; RunTrigger: Boolean; Id: Guid)
    var
        StepCu: Codeunit "LT TM2 Step";
    begin
        StepCu.SetStep(Step, RunTrigger, Id);
        Run(Name, StepCu);
    end;

    local procedure Cleanup(Id: Guid)
    begin
        Other('cleanup', 'tm delete if exists', false, Id);
    end;

    // The statements of the reporter's case, inline: Init, ID, Content through an OutStream, Insert(true), Get.
    [Test]
    procedure TM_InsertTrue_Inline_Get()
    var
        TM: Record "Tenant Media";
        OutS: OutStream;
        MediaId: Guid;
    begin
        Clear(Observer);
        MediaId := CreateGuid();
        TM.Init();
        TM.ID := MediaId;
        TM.Description := 'desc';
        TM.Height := 7;
        TM.Width := 9;
        TM.Content.CreateOutStream(OutS);
        OutS.WriteText('Test content');
        Observer.Observe('insert(true)', Format(TM.Insert(true)));
        Clear(TM);
        Observer.Observe('get', Format(TM.Get(MediaId)));
        TM.SetRange(ID, MediaId);
        Observer.Observe('count', Format(TM.Count()));
        TM.Get(MediaId);
        TM.Delete();
        Observer.Observe('get after delete', Format(TM.Get(MediaId)));
        Observer.Expect('insert(true)', 'Yes');
        Observer.Expect('get', 'Yes');
        Observer.Expect('count', '1');
        Observer.Expect('get after delete', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure TM_InsertFalse_Inline_Get()
    var
        TM: Record "Tenant Media";
        OutS: OutStream;
        MediaId: Guid;
    begin
        Clear(Observer);
        MediaId := CreateGuid();
        TM.Init();
        TM.ID := MediaId;
        TM.Description := 'desc';
        TM.Height := 7;
        TM.Width := 9;
        TM.Content.CreateOutStream(OutS);
        OutS.WriteText('Test content');
        Observer.Observe('insert(false)', Format(TM.Insert(false)));
        Clear(TM);
        Observer.Observe('get', Format(TM.Get(MediaId)));
        TM.SetRange(ID, MediaId);
        Observer.Observe('count', Format(TM.Count()));
        TM.Get(MediaId);
        TM.Delete();
        Observer.Observe('get after delete', Format(TM.Get(MediaId)));
        Observer.Expect('insert(false)', 'Yes');
        Observer.Expect('get', 'Yes');
        Observer.Expect('count', '1');
        Observer.Expect('get after delete', 'No');
        Observer.Verify();
    end;

    [Test]
    procedure TM_Insert_WithoutDescription()
    var
        IdTrue: Guid;
        IdFalse: Guid;
    begin
        Clear(Observer);
        IdTrue := CreateGuid();
        IdFalse := CreateGuid();
        Insert('insert(true)', true, IdTrue, true, true, false, '', 'HW');
        Insert('insert(false)', false, IdFalse, true, true, false, '', 'HW');
        Cleanup(IdTrue);
        Cleanup(IdFalse);
        Observer.Expect('insert(true)', 'error: Description must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('insert(false)', 'ok: Yes / count=1|Description=|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Verify();
    end;

    // The reporter's statements without a Description: the OnInsert trigger of Tenant Media raises.
    [Test]
    procedure TM_InsertTrue_Inline_WithoutDescription()
    var
        TM: Record "Tenant Media";
        OutS: OutStream;
        MediaId: Guid;
    begin
        Clear(Observer);
        MediaId := CreateGuid();
        TM.Init();
        TM.ID := MediaId;
        TM.Height := 7;
        TM.Width := 9;
        TM.Content.CreateOutStream(OutS);
        OutS.WriteText('Test content');
        asserterror TM.Insert(true);
        Observer.Observe('insert(true) error', ScrubIds(GetLastErrorText()) + ' | ' + GetLastErrorCode());
        Observer.Observe('row exists', Format(TM.Get(MediaId)));
        Observer.Expect('insert(true) error', 'Description must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('row exists', 'No');
        Observer.Verify();
    end;

    // Which columns Insert(true) requires: the OnInsert trigger raises TestField errors.
    [Test]
    procedure TM_InsertTrue_RequiredColumns()
    var
        Id: Guid;
    begin
        Clear(Observer);
        Id := CreateGuid();
        Insert('none', true, Id, true, true, false, '', '');
        Insert('D', true, Id, true, true, false, '', 'D');
        Insert('H', true, Id, true, true, false, '', 'H');
        Insert('DH', true, Id, true, true, false, '', 'DH');
        Insert('DW', true, Id, true, true, false, '', 'DW');
        Insert('HW', true, Id, true, true, false, '', 'HW');
        Insert('DHW without content', true, Id, true, false, false, '', 'DHW');
        Cleanup(Id);
        Insert('DHW without company', true, Id, false, true, false, '', 'DHW');
        Cleanup(Id);
        Insert('DHW', true, Id, true, true, false, '', 'DHW');
        Cleanup(Id);
        Observer.Expect('none', 'error: Description must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('D', 'error: Height must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('H', 'error: Description must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('DH', 'error: Width must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('DW', 'error: Height must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('HW', 'error: Description must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('DHW without content', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=No|len=0|content=');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Expect('DHW without company', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=[]|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Expect('DHW', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Verify();
    end;

    [Test]
    procedure TM_Insert_WithCompanyAndContent()
    var
        IdTrue: Guid;
        IdFalse: Guid;
    begin
        Clear(Observer);
        IdTrue := CreateGuid();
        IdFalse := CreateGuid();
        Insert('insert(true)', true, IdTrue, true, true, false, '', 'DHW');
        Insert('insert(false)', false, IdFalse, true, true, false, '', 'DHW');
        Insert('insert(true) again', true, IdTrue, true, true, false, '', 'DHW');
        Insert('insert(false) again', false, IdFalse, true, true, false, '', 'DHW');
        Cleanup(IdTrue);
        Cleanup(IdFalse);
        Observer.Expect('insert(true)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('insert(false)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('insert(true) again', 'ok: No / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('insert(false) again', 'ok: No / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Verify();
    end;

    [Test]
    procedure TM_Insert_WithoutCompany()
    var
        IdTrue: Guid;
        IdFalse: Guid;
    begin
        Clear(Observer);
        IdTrue := CreateGuid();
        IdFalse := CreateGuid();
        Insert('insert(true)', true, IdTrue, false, true, false, '', 'DHW');
        Insert('insert(false)', false, IdFalse, false, true, false, '', 'DHW');
        Cleanup(IdTrue);
        Cleanup(IdFalse);
        Observer.Expect('insert(true)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=[]|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('insert(false)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=[]|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Verify();
    end;

    [Test]
    procedure TM_Insert_WithoutContent()
    var
        IdTrue: Guid;
        IdFalse: Guid;
    begin
        Clear(Observer);
        IdTrue := CreateGuid();
        IdFalse := CreateGuid();
        Insert('insert(true)', true, IdTrue, true, false, false, '', 'DHW');
        Insert('insert(false)', false, IdFalse, true, false, false, '', 'DHW');
        Cleanup(IdTrue);
        Cleanup(IdFalse);
        Observer.Expect('insert(true)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=No|len=0|content=');
        Observer.Expect('insert(false)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=No|len=0|content=');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Verify();
    end;

    [Test]
    procedure TM_Insert_NullId()
    var
        NullGuid: Guid;
    begin
        Clear(Observer);
        Insert('insert(true)', true, NullGuid, true, true, true, '', 'DHW');
        Insert('insert(false)', false, NullGuid, true, true, true, '', 'DHW');
        Cleanup(NullGuid);
        Observer.Expect('insert(true)', 'error: ID must have a value in Tenant Media: ID={<id>}. It cannot be zero or empty. | TestField');
        Observer.Expect('insert(false)', 'ok: Yes');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Verify();
    end;

    [Test]
    procedure TM_Insert_MimeAndDetails()
    var
        IdTrue: Guid;
        IdFalse: Guid;
    begin
        Clear(Observer);
        IdTrue := CreateGuid();
        IdFalse := CreateGuid();
        Insert('insert(true)', true, IdTrue, true, true, false, 'image/png', 'DFHW');
        Insert('insert(false)', false, IdFalse, true, true, false, 'image/png', 'DFHW');
        Cleanup(IdTrue);
        Cleanup(IdFalse);
        Observer.Expect('insert(true)', 'ok: Yes / count=1|Description=desc|Mime Type=image/png|File Name=f.png|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('insert(false)', 'ok: Yes / count=1|Description=desc|Mime Type=image/png|File Name=f.png|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Expect('cleanup', 'ok: no row');
        Observer.Verify();
    end;

    [Test]
    procedure TM_ModifyAndDelete_WithAndWithoutTriggers()
    var
        IdTrue: Guid;
        IdFalse: Guid;
    begin
        Clear(Observer);
        IdTrue := CreateGuid();
        IdFalse := CreateGuid();
        Insert('insert(true)', true, IdTrue, true, true, false, '', 'DHW');
        Insert('insert(false)', false, IdFalse, true, true, false, '', 'DHW');
        Other('modify(true) of insert(true)', 'tm modify', true, IdTrue);
        Other('modify(false) of insert(true)', 'tm modify', false, IdTrue);
        Other('modify(true) of insert(false)', 'tm modify', true, IdFalse);
        Other('delete(true) of insert(true)', 'tm delete', true, IdTrue);
        Other('delete(false) of insert(false)', 'tm delete', false, IdFalse);
        Other('delete(true) of a missing row', 'tm delete', true, IdTrue);
        Observer.Expect('insert(true)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('insert(false)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('modify(true) of insert(true)', 'error: Cannot modify a media record | NotSupported');
        Observer.Expect('modify(false) of insert(true)', 'ok: Yes / count=1|Description=changed|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('modify(true) of insert(false)', 'error: Cannot modify a media record | NotSupported');
        Observer.Expect('delete(true) of insert(true)', 'ok: Yes / no row');
        Observer.Expect('delete(false) of insert(false)', 'ok: Yes / no row');
        Observer.Expect('delete(true) of a missing row', 'error: The Tenant Media does not exist. Identification fields and values: ID=''{<id>}'' | DB:RecordNotFound');
        Observer.Verify();
    end;

    [Test]
    procedure TM_InsertTrue_ThenMediaFieldHoldsId()
    var
        Id: Guid;
    begin
        Clear(Observer);
        Id := CreateGuid();
        Insert('insert(true)', true, Id, true, true, false, '', 'DHW');
        Other('pic set', 'pic set', false, Id);
        Other('tm delete', 'tm delete', true, Id);
        Other('pic facts after tm delete', 'pic facts', false, Id);
        Other('pic row delete', 'pic row delete', false, Id);
        Observer.Expect('insert(true)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=<CompanyName()>|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('pic set', 'ok: pic hasvalue=Yes mediaid = id=Yes export len=12');
        Observer.Expect('tm delete', 'ok: Yes / no row');
        Observer.Expect('pic facts after tm delete', 'ok: pic hasvalue=No mediaid = id=Yes export len=0');
        Observer.Expect('pic row delete', 'ok: deleted');
        Observer.Verify();
    end;

    [Test]
    procedure TM_InsertTrue_NoCompany_ThenMediaFieldHoldsId()
    var
        Id: Guid;
    begin
        Clear(Observer);
        Id := CreateGuid();
        Insert('insert(true)', true, Id, false, true, false, '', 'DHW');
        Other('pic set', 'pic set', false, Id);
        Other('tm delete', 'tm delete', true, Id);
        Other('pic row delete', 'pic row delete', false, Id);
        Observer.Expect('insert(true)', 'ok: Yes / count=1|Description=desc|Mime Type=|File Name=|Height=7|Width=9|Company Name=[]|Prohibit Cache=No|Creating User empty=Yes|Expiration empty=Yes|Security Token empty=Yes|hasvalue=Yes|len=12|content=Test content');
        Observer.Expect('pic set', 'ok: pic hasvalue=Yes mediaid = id=Yes export len=12');
        Observer.Expect('tm delete', 'ok: Yes / no row');
        Observer.Expect('pic row delete', 'ok: deleted');
        Observer.Verify();
    end;
}

codeunit 75852 "LT Tenant Media Set Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Run(Name: Text; var StepCu: Codeunit "LT TM2 Step")
    begin
        ClearLastError();
        if StepCu.Run() then
            Observer.Observe(Name, 'ok: ' + StepCu.GetResult())
        else
            Observer.Observe(Name, 'error: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;

    local procedure ImportSet(Name: Text; var StepCu: Codeunit "LT TM2 Step")
    begin
        StepCu.SetStep('set import', false, CreateGuid());
        Run(Name, StepCu);
    end;

    local procedure Cleanup(var StepCu: Codeunit "LT TM2 Step")
    var
        Cu: Codeunit "LT TM2 Step";
    begin
        Cu.SetStep('set cleanup', false, StepCu.GetMediaGuid());
        Cu.SetSets(StepCu.GetSetGuid(), StepCu.GetItemGuid());
        Run('cleanup', Cu);
    end;

    local procedure CountByMediaId(SetId: Guid; MediaId: Guid): Integer
    var
        TMS: Record "Tenant Media Set";
        RecRef: RecordRef;
    begin
        TMS.SetRange(ID, SetId);
        RecRef.GetTable(TMS);
        RecRef.Field(TMS.FieldNo("Media ID")).SetRange(MediaId);
        exit(RecRef.Count());
    end;

    [Test]
    procedure TMS_UnusedId_Reads()
    var
        TMS: Record "Tenant Media Set";
        Iterations: Integer;
    begin
        Clear(Observer);
        TMS.SetRange(ID, CreateGuid());
        Observer.Observe('findset', Format(TMS.FindSet()));
        Observer.Observe('findset(true)', Format(TMS.FindSet(true)));
        Observer.Observe('findfirst', Format(TMS.FindFirst()));
        Observer.Observe('findlast', Format(TMS.FindLast()));
        Observer.Observe('find(-)', Format(TMS.Find('-')));
        Observer.Observe('find(+)', Format(TMS.Find('+')));
        Observer.Observe('isempty', Format(TMS.IsEmpty()));
        Observer.Observe('count', Format(TMS.Count()));
        Observer.Observe('next', Format(TMS.Next()));
        if TMS.FindSet() then
            repeat
                Iterations += 1;
            until TMS.Next() = 0;
        Observer.Observe('loop iterations', Format(Iterations));
        Observer.Expect('findset', 'No');
        Observer.Expect('findset(true)', 'No');
        Observer.Expect('findfirst', 'No');
        Observer.Expect('findlast', 'No');
        Observer.Expect('find(-)', 'No');
        Observer.Expect('find(+)', 'No');
        Observer.Expect('isempty', 'Yes');
        Observer.Expect('count', '0');
        Observer.Expect('next', '0');
        Observer.Expect('loop iterations', '0');
        Observer.Verify();
    end;

    [Test]
    procedure TMS_NoFilter_BeforeAndAfterImport()
    var
        TMS: Record "Tenant Media Set";
        StepCu: Codeunit "LT TM2 Step";
        Before: Integer;
        After: Integer;
    begin
        Clear(Observer);
        Before := TMS.Count();
        ImportSet('import set', StepCu);
        After := TMS.Count();
        Observer.Observe('count delta after import of two items', Format(After - Before));
        TMS.Reset();
        Observer.Observe('findset', Format(TMS.FindSet()));
        Observer.Observe('findfirst', Format(TMS.FindFirst()));
        Observer.Observe('findlast', Format(TMS.FindLast()));
        Observer.Observe('isempty', Format(TMS.IsEmpty()));
        Cleanup(StepCu);
        Observer.Expect('import set', 'ok: imported / tms count=2');
        Observer.Expect('count delta after import of two items', '2');
        Observer.Expect('findset', 'Yes');
        Observer.Expect('findfirst', 'Yes');
        Observer.Expect('findlast', 'Yes');
        Observer.Expect('isempty', 'No');
        Observer.Expect('cleanup', 'ok: tms count=0');
        Observer.Verify();
    end;

    [Test]
    procedure TMS_ImportedSet_FindSetLoop()
    var
        TMS: Record "Tenant Media Set";
        StepCu: Codeunit "LT TM2 Step";
        Iterations: Integer;
        SameSetId: Boolean;
        Item1Seen: Integer;
        Item2Seen: Integer;
    begin
        Clear(Observer);
        ImportSet('import set', StepCu);
        TMS.SetRange(ID, StepCu.GetSetGuid());
        SameSetId := true;
        if TMS.FindSet() then
            repeat
                Iterations += 1;
                if TMS.ID <> StepCu.GetSetGuid() then
                    SameSetId := false;
                if TMS."Media ID".MediaId() = StepCu.GetItemGuid() then
                    Item1Seen += 1;
                if TMS."Media ID".MediaId() = StepCu.GetMediaGuid() then
                    Item2Seen += 1;
            until TMS.Next() = 0;
        Observer.Observe('loop iterations', Format(Iterations));
        Observer.Observe('every row has the set id', Format(SameSetId));
        Observer.Observe('item 1 seen', Format(Item1Seen));
        Observer.Observe('item 2 seen', Format(Item2Seen));
        Observer.Observe('findfirst', Format(TMS.FindFirst()));
        Observer.Observe('findlast', Format(TMS.FindLast()));
        Cleanup(StepCu);
        Observer.Expect('import set', 'ok: imported / tms count=2');
        Observer.Expect('loop iterations', '2');
        Observer.Expect('every row has the set id', 'Yes');
        Observer.Expect('item 1 seen', '1');
        Observer.Expect('item 2 seen', '1');
        Observer.Expect('findfirst', 'Yes');
        Observer.Expect('findlast', 'Yes');
        Observer.Expect('cleanup', 'ok: tms count=0');
        Observer.Verify();
    end;

    [Test]
    procedure TMS_ImportedSet_Filters()
    var
        TMS: Record "Tenant Media Set";
        StepCu: Codeunit "LT TM2 Step";
    begin
        Clear(Observer);
        ImportSet('import set', StepCu);
        TMS.SetRange(ID, StepCu.GetSetGuid());
        TMS.SetRange("Company Name", CompanyName());
        Observer.Observe('company filter = CompanyName(): count', Format(TMS.Count()));
        TMS.SetRange("Company Name", 'No Such Company');
        Observer.Observe('company filter other: count', Format(TMS.Count()));
        Observer.Observe('company filter other: findset', Format(TMS.FindSet()));
        TMS.SetRange("Company Name");
        TMS.SetFilter("Media Index", '>0');
        Observer.Observe('media index > 0: count', Format(TMS.Count()));
        TMS.SetRange("Media Index");
        Observer.Observe('media id = item 1: count', Format(CountByMediaId(StepCu.GetSetGuid(), StepCu.GetItemGuid())));
        Observer.Observe('media id = item 2: count', Format(CountByMediaId(StepCu.GetSetGuid(), StepCu.GetMediaGuid())));
        Observer.Observe('media id = random: count', Format(CountByMediaId(StepCu.GetSetGuid(), CreateGuid())));
        Cleanup(StepCu);
        Observer.Expect('import set', 'ok: imported / tms count=2');
        Observer.Expect('company filter = CompanyName(): count', '2');
        Observer.Expect('company filter other: count', '0');
        Observer.Expect('company filter other: findset', 'No');
        Observer.Expect('media index > 0: count', '2');
        Observer.Expect('media id = item 1: count', '1');
        Observer.Expect('media id = item 2: count', '1');
        Observer.Expect('media id = random: count', '0');
        Observer.Expect('cleanup', 'ok: tms count=0');
        Observer.Verify();
    end;

    [Test]
    procedure TMS_ImportIntoTempRecord()
    var
        StepCu: Codeunit "LT TM2 Step";
        TM: Record "Tenant Media";
    begin
        Clear(Observer);
        StepCu.SetStep('set import into temp', false, CreateGuid());
        Run('import into temp', StepCu);
        Observer.Observe('item 1 tm row', Format(TM.Get(StepCu.GetItemGuid())));
        if TM.Get(StepCu.GetItemGuid()) then
            TM.Delete();
        Observer.Expect('import into temp', 'ok: imported / pics count=1 / tms count=1');
        Observer.Expect('item 1 tm row', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure TMS_OwnerRowDelete_RemoveAndInsertItem()
    var
        StepCu: Codeunit "LT TM2 Step";
        Cu: Codeunit "LT TM2 Step";
        Id: Guid;
    begin
        Clear(Observer);
        ImportSet('import set', StepCu);
        Cu.SetStep('set remove item', false, StepCu.GetMediaGuid());
        Cu.SetSets(StepCu.GetSetGuid(), StepCu.GetItemGuid());
        Run('remove item 1', Cu);
        Clear(Cu);
        Cu.SetStep('set insert item', false, StepCu.GetItemGuid());
        Cu.SetSets(StepCu.GetSetGuid(), StepCu.GetItemGuid());
        Run('insert item 1 again', Cu);
        Clear(Cu);
        Cu.SetStep('set row delete', false, StepCu.GetMediaGuid());
        Cu.SetSets(StepCu.GetSetGuid(), StepCu.GetItemGuid());
        Run('owner row delete', Cu);
        Cleanup(StepCu);
        Observer.Expect('import set', 'ok: imported / tms count=2');
        Observer.Expect('remove item 1', 'ok: remove=Yes / pics count=1 / tms count=1 / item 1 tm row=Yes');
        Observer.Expect('insert item 1 again', 'ok: insert=Yes / pics count=2 / tms count=2');
        Observer.Expect('owner row delete', 'ok: row deleted / tms count=0 / item 1 tm row=No');
        Observer.Expect('cleanup', 'ok: tms count=0');
        Observer.Verify();
    end;

    [Test]
    procedure TMS_InsertAndDeleteRowFromCode()
    var
        TMS: Record "Tenant Media Set";
        StepCu: Codeunit "LT TM2 Step";
        SetId: Guid;
        NullGuid: Guid;
    begin
        Clear(Observer);
        SetId := CreateGuid();
        StepCu.SetStep('tms insert row', true, NullGuid);
        StepCu.SetSets(SetId, NullGuid);
        Run('insert(true)', StepCu);
        Clear(StepCu);
        StepCu.SetStep('tms delete rows', true, NullGuid);
        StepCu.SetSets(SetId, NullGuid);
        Run('delete rows(true)', StepCu);
        Clear(StepCu);
        StepCu.SetStep('tms insert row', false, NullGuid);
        StepCu.SetSets(SetId, NullGuid);
        Run('insert(false)', StepCu);
        TMS.SetRange(ID, SetId);
        Observer.Observe('findfirst', Format(TMS.FindFirst()));
        Observer.Observe('media index', Format(TMS."Media Index"));
        Clear(StepCu);
        StepCu.SetStep('tms delete rows', false, NullGuid);
        StepCu.SetSets(SetId, NullGuid);
        Run('delete rows(false)', StepCu);
        Observer.Expect('insert(true)', 'ok: Yes / tms count=1');
        Observer.Expect('delete rows(true)', 'ok: deleted / tms count=0');
        Observer.Expect('insert(false)', 'ok: Yes / tms count=1');
        Observer.Expect('findfirst', 'Yes');
        Observer.Expect('media index', '5');
        Observer.Expect('delete rows(false)', 'ok: deleted / tms count=0');
        Observer.Verify();
    end;
}
