// Neighbor shapes of the 10540 change: each test runs one shape next to the ones the corpus probe pins. A shape the change does not
// serve refuses (the test is not run on the head); one it serves passes through assumption media-text-guid-and-tenant-media.
codeunit 75860 "LT MN Neighbor Shapes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Import(var Row: Record "LT MZ Row"; Target: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('mn content');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        if Target = 'pic' then
            Row.Pic.ImportStream(InS, 'd')
        else
            Row.Pics.ImportStream(InS, 'a');
        Row.Modify();
    end;

    [Test]
    procedure TMS_ModifyOfAStoredRow_IsRefused()
    var
        TMS: Record "Tenant Media Set";
        SetId: Guid;
    begin
        SetId := CreateGuid();
        TMS.Init();
        TMS.ID := SetId;
        TMS."Media Index" := 5;
        TMS.Insert();
        TMS."Media Index" := 6;
        TMS.Modify();
    end;

    [Test]
    procedure TMS_RenameOfAStoredRow_IsRefused()
    var
        TMS: Record "Tenant Media Set";
        SetId: Guid;
    begin
        SetId := CreateGuid();
        TMS.Init();
        TMS.ID := SetId;
        TMS.Insert();
        TMS.Rename(CreateGuid(), TMS."Media ID");
    end;

    [Test]
    procedure TMS_DeleteAllOfAnImportedSetRow_IsRefused()
    var
        Row: Record "LT MZ Row";
        TMS: Record "Tenant Media Set";
    begin
        Import(Row, 'pics');
        TMS.SetRange(ID, Row.Pics.MediaId());
        TMS.DeleteAll();
    end;

    [Test]
    procedure TMS_FilterTextOnMediaId_IsRefused()
    var
        Row: Record "LT MZ Row";
        TMS: Record "Tenant Media Set";
        RecRef: RecordRef;
    begin
        Import(Row, 'pics');
        TMS.SetRange(ID, Row.Pics.MediaId());
        RecRef.GetTable(TMS);
        RecRef.Field(TMS.FieldNo("Media ID")).SetFilter('<>%1', CreateGuid());
        if RecRef.Count() < 0 then
            Error('never');
    end;

    [Test]
    procedure Media_Text32HexDigitsWithoutHyphens_IsRefused()
    var
        Row: Record "LT MZ Row";
        RecRef: RecordRef;
    begin
        Import(Row, 'pic');
        RecRef.GetTable(Row);
        RecRef.Field(2).Value := '0123456789ABCDEF0123456789ABCDEF';
    end;

    [Test]
    procedure TenantMediaDeleteOfASetItem_ThenSetCount_IsRefused()
    var
        Row: Record "LT MZ Row";
        TM: Record "Tenant Media";
        TMS: Record "Tenant Media Set";
        Count: Integer;
    begin
        Import(Row, 'pics');
        TMS.SetRange(ID, Row.Pics.MediaId());
        TMS.FindFirst();
        TM.Get(TMS."Media ID");
        TM.Delete();
        Count := Row.Pics.Count();
    end;

    [Test]
    procedure TenantMediaDeleteOfASetItem_ThenSetRows_IsRefused()
    var
        Row: Record "LT MZ Row";
        TM: Record "Tenant Media";
        TMS: Record "Tenant Media Set";
    begin
        Import(Row, 'pics');
        TMS.SetRange(ID, Row.Pics.MediaId());
        TMS.FindFirst();
        TM.Get(TMS."Media ID");
        TM.Delete();
        if TMS.Count() < 0 then
            Error('never');
    end;

    [Test]
    procedure TenantMediaInsertTrue_IsRefused()
    var
        TM: Record "Tenant Media";
    begin
        TM.Init();
        TM.ID := CreateGuid();
        TM.Description := 'd';
        TM.Height := 1;
        TM.Width := 1;
        TM.Insert(true);
    end;

    [Test]
    procedure Media_ModifyClearOnATemporaryRecord_KeepsTheTenantMediaRow()
    var
        Row: Record "LT MZ Temp Row" temporary;
        TM: Record "Tenant Media";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        OldId: Guid;
    begin
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('mn content');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        Row.Pic.ImportStream(InS, 'd');
        OldId := Row.Pic.MediaId();
        Row.Modify();
        Clear(Row.Pic);
        Row.Modify();
        if not TM.Get(OldId) then
            Error('the Tenant Media row of a temporary record is kept');
    end;
}
