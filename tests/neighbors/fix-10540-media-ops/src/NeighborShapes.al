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
    procedure TMS_ModifyOfARowAnALInsertStored_KeepsTheIndex()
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
        TMS.Get(SetId, TMS."Media ID");
        if TMS."Media Index" <> 6 then
            Error('index: %1', TMS."Media Index");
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
    procedure TMS_DeleteAllOfAnImportedSetRow_RemovesTheRow()
    var
        Row: Record "LT MZ Row";
        TMS: Record "Tenant Media Set";
    begin
        Import(Row, 'pics');
        TMS.SetRange(ID, Row.Pics.MediaId());
        TMS.DeleteAll();
        if not TMS.IsEmpty() then
            Error('the set row is still there');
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
    procedure TenantMediaDeleteOfASetItem_ThenSetCount_CountsTheItem()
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
        if Row.Pics.Count() <> 1 then
            Error('count: %1', Row.Pics.Count());
    end;

    // The Delete of a Tenant Media row that is not there (the second Delete) returns false and leaves the set as it was.
    [Test]
    procedure TenantMediaDeleteOfASetItem_SecondDeleteFails_SetReadsAsBefore()
    var
        Row: Record "LT MZ Row";
        TM: Record "Tenant Media";
        Item: Guid;
    begin
        Import(Row, 'pics');
        Item := Row.Pics.Item(1);
        TM.Get(Item);
        TM.Delete();
        TM.ID := Item;
        if TM.Delete() then
            Error('the second Delete found a row');
        if Row.Pics.Count() <> 1 then
            Error('count: %1', Row.Pics.Count());
        if Row.Pics.Item(1) <> Item then
            Error('item 1 is another media');
    end;

    // A Delete of a Tenant Media row that is not there, of an id no set holds, before any read of the set: the set is not
    // marked and reads as main reads it.
    [Test]
    procedure TenantMediaDeleteOfAMissingRow_ThenSetReads_AsOnMain()
    var
        Row: Record "LT MZ Row";
        TM: Record "Tenant Media";
        Item: Guid;
    begin
        Import(Row, 'pics');
        Item := Row.Pics.Item(1);
        TM.ID := CreateGuid();
        if TM.Delete() then
            Error('the Delete found a row');
        if Row.Pics.Count() <> 1 then
            Error('count: %1', Row.Pics.Count());
        if Row.Pics.Item(1) <> Item then
            Error('item 1 is another media');
    end;

    [Test]
    procedure TenantMediaDeleteOfASetItem_ThenSetRows_KeepsTheRow()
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
        if TMS.Count() <> 1 then
            Error('set rows: %1', TMS.Count());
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

    // Two rows hold one set and one of them lets go of it: main wrote the row and kept the Tenant Media rows of the items.
    [Test]
    procedure MediaSet_ModifyClearWhileAnotherRowHoldsTheSet_WritesAndKeepsTheItems()
    var
        Row: Record "LT MZ Row";
        Other: Record "LT MZ Row";
        TM: Record "Tenant Media";
        Item: Guid;
    begin
        Import(Row, 'pics');
        Item := Row.Pics.Item(1);
        Other.Init();
        Other.Id := 2;
        Other.Pics := Row.Pics;
        Other.Insert();
        Clear(Other.Pics);
        Other.Modify();
        if not TM.Get(Item) then
            Error('the item of a set another row still holds is kept');
    end;

    // FieldRef.SetRange() without a value on the Media ID of a temporary Tenant Media Set record resets the filter, as on main.
    [Test]
    procedure TMS_FieldRefSetRangeResetOnATemporaryRecord_ResetsTheFilter()
    var
        TMS: Record "Tenant Media Set" temporary;
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        RecRef.GetTable(TMS);
        FRef := RecRef.Field(2);
        FRef.SetRange();
        if RecRef.GetFilters() <> '' then
            Error('filters: %1', RecRef.GetFilters());
    end;

    // A Delete of the Tenant Media row of a set item that is rolled back leaves no mark on the set: the row is back and the set
    // reads as before the Delete (Count, Item and its Tenant Media Set row).
    [Test]
    procedure TenantMediaDeleteOfASetItem_RolledBack_SetReadsAsBefore()
    var
        Row: Record "LT MZ Row";
        TM: Record "Tenant Media";
        TMS: Record "Tenant Media Set";
        Item: Guid;
    begin
        Import(Row, 'pics');
        Item := Row.Pics.Item(1);
        Commit();
        TM.Get(Item);
        TM.Delete();
        asserterror Error('roll back');
        if not TM.Get(Item) then
            Error('the Tenant Media row is back after the rollback');
        if Row.Pics.Count() <> 1 then
            Error('count: %1', Row.Pics.Count());
        if Row.Pics.Item(1) <> Item then
            Error('item 1 is another media');
        TMS.SetRange(ID, Row.Pics.MediaId());
        if TMS.Count() <> 1 then
            Error('set rows: %1', TMS.Count());
    end;
}
