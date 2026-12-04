codeunit 51059 "NR2 Helpers"
{
    procedure Check(Ok: Boolean; What: Text)
    begin
        if not Ok then
            Error('Check failed: %1', What);
    end;

    procedure SeedItem(No: Code[10])
    var
        Item: Record "NR2 Item";
    begin
        Item."No." := No;
        Item.Kind := 'K';
        Item.Amount := 5;
        Item.Insert();
    end;
}

// Row cache by load-field set: only system fields is pinned (P81LoadFields.al:451-555); any other field runs on
// load-fields-full-get-row (corpus PR 1638).
codeunit 51040 "NR2 RowCache"
{
    Subtype = Test;

    [Test]
    procedure RC2_SystemIdOnly()
    var
        H: Codeunit "NR2 Helpers";
        Full: Record "NR2 Item";
        Item: Record "NR2 Item";
    begin
        H.SeedItem('B1');
        Full.Get('B1');
        Item.SetLoadFields(SystemId);
        Item.Get('B1');
        H.Check(Item.AreFieldsLoaded(Kind), 'Kind loaded');
    end;

    [Test]
    procedure RC2_AuditFieldsOnly()
    var
        H: Codeunit "NR2 Helpers";
        Full: Record "NR2 Item";
        Item: Record "NR2 Item";
    begin
        H.SeedItem('B2');
        Full.Get('B2');
        Item.SetLoadFields(SystemCreatedAt, SystemModifiedAt);
        Item.Get('B2');
        H.Check(Item.AreFieldsLoaded(Amount), 'Amount loaded');
    end;

    [Test]
    procedure RC2_NormalField()
    var
        H: Codeunit "NR2 Helpers";
        Full: Record "NR2 Item";
        Item: Record "NR2 Item";
    begin
        H.SeedItem('B3');
        Full.Get('B3');
        Item.SetLoadFields(Amount);
        Item.Get('B3');
        H.Check(Item.AreFieldsLoaded(Kind), 'Kind loaded');
    end;

    [Test]
    procedure RC2_SystemAndNormalField()
    var
        H: Codeunit "NR2 Helpers";
        Full: Record "NR2 Item";
        Item: Record "NR2 Item";
    begin
        H.SeedItem('B4');
        Full.Get('B4');
        Item.SetLoadFields(SystemId, Amount);
        Item.Get('B4');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded (main)');
    end;

    [Test]
    procedure RC2_TwoOwnFields()
    var
        H: Codeunit "NR2 Helpers";
        Full: Record "NR2 Item";
        Item: Record "NR2 Item";
    begin
        // Not measured: keeps the partial load (main).
        H.SeedItem('B6');
        Full.Get('B6');
        Item.SetLoadFields(Kind, Amount);
        Item.Get('B6');
        H.Check(not Item.AreFieldsLoaded(Name2), 'Name2 not loaded');
    end;

    [Test]
    procedure RC2_OtherSystemList()
    var
        H: Codeunit "NR2 Helpers";
        Full: Record "NR2 Item";
        Item: Record "NR2 Item";
    begin
        // Not measured: keeps the partial load (main).
        H.SeedItem('B7');
        Full.Get('B7');
        Item.SetLoadFields(SystemId, SystemCreatedAt);
        Item.Get('B7');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC2_NormalField_NoAreFieldsLoaded()
    var
        H: Codeunit "NR2 Helpers";
        Full: Record "NR2 Item";
        Item: Record "NR2 Item";
    begin
        // The Get alone takes no mark: only the AreFieldsLoaded answer reads the cache.
        H.SeedItem('B5');
        Full.Get('B5');
        Item.SetLoadFields(Amount);
        Item.Get('B5');
        H.Check(Item.Amount = 5, 'Amount read');
    end;
}

// A failed Insert of a temporary record: only a Record.Copy(x, true) share is measured (corpus PR 1313
// RecordPathsUnpinned.al:376-430); every other holder of the table keeps main's answer.
codeunit 51041 "NR2 FailedInsert"
{
    Subtype = Test;

    [Test]
    procedure FI2_CopyShare_Insert()
    var
        H: Codeunit "NR2 Helpers";
        TempRow: Record "NR2 Row" temporary;
        TempSecond: Record "NR2 Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        H.Check(IsNullGuid(TempSecond.SystemId), 'null');
    end;

    [Test]
    procedure FI2_RecordRefGetTable_Insert()
    var
        H: Codeunit "NR2 Helpers";
        TempRow: Record "NR2 Row" temporary;
        Ref: RecordRef;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        Ref.GetTable(TempRow);
        TempRow.Init();
        TempRow."No." := 'T1';
        Assigned := CreateGuid();
        TempRow.SystemId := Assigned;
        H.Check(not TempRow.Insert(), 'fails');
        H.Check(TempRow.SystemId = Assigned, 'keeps the id (main)');
        H.Check(Ref.Number <> 0, 'ref alive');
    end;

    [Test]
    procedure FI2_RecordRefGetTable_InsertWithId()
    var
        H: Codeunit "NR2 Helpers";
        TempRow: Record "NR2 Row" temporary;
        Ref: RecordRef;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        Ref.GetTable(TempRow);
        TempRow.Init();
        TempRow."No." := 'T1';
        Assigned := CreateGuid();
        TempRow.SystemId := Assigned;
        H.Check(not TempRow.Insert(false, true), 'fails');
        H.Check(TempRow.SystemId = Assigned, 'keeps the id (main)');
        H.Check(Ref.Number <> 0, 'ref alive');
    end;

    [Test]
    procedure FI2_RecordRefCopySetTable_Insert()
    var
        H: Codeunit "NR2 Helpers";
        TempRow: Record "NR2 Row" temporary;
        TempSecond: Record "NR2 Row" temporary;
        Ref: RecordRef;
        Ref2: RecordRef;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        Ref2.GetTable(TempRow);
        Ref.Copy(Ref2, true);
        Ref.SetTable(TempSecond);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        H.Check(not TempSecond.Insert(), 'fails');
        H.Check(TempSecond.SystemId = Assigned, 'keeps the id (main)');
    end;

    [Test]
    procedure FI2_CopyShareAndRecordRef_Insert()
    var
        H: Codeunit "NR2 Helpers";
        TempRow: Record "NR2 Row" temporary;
        TempSecond: Record "NR2 Row" temporary;
        Ref: RecordRef;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        Ref.GetTable(TempSecond);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        H.Check(not TempSecond.Insert(), 'fails');
        H.Check(TempSecond.SystemId = Assigned, 'keeps the id (main)');
        H.Check(Ref.Number <> 0, 'ref alive');
    end;

    [Test]
    procedure FI2_CopySourceFails_Insert()
    var
        H: Codeunit "NR2 Helpers";
        TempRow: Record "NR2 Row" temporary;
        TempSecond: Record "NR2 Row" temporary;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempRow.Init();
        TempRow."No." := 'T1';
        Assigned := CreateGuid();
        TempRow.SystemId := Assigned;
        H.Check(not TempRow.Insert(), 'fails');
        H.Check(TempRow.SystemId = Assigned, 'keeps the id (main)');
        H.Check(TempSecond.Count() = 1, 'second alive');
    end;

    [Test]
    [HandlerFunctions('RowListHandler')]
    procedure FI2_PageOverTempSource_Insert()
    var
        H: Codeunit "NR2 Helpers";
        TempRow: Record "NR2 Row" temporary;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        Page.RunModal(Page::"NR2 Row List", TempRow);
        TempRow.Init();
        TempRow."No." := 'T1';
        Assigned := CreateGuid();
        TempRow.SystemId := Assigned;
        H.Check(not TempRow.Insert(), 'fails');
        H.Check(TempRow.SystemId = Assigned, 'keeps the id (main)');
    end;

    [ModalPageHandler]
    procedure RowListHandler(var List: TestPage "NR2 Row List")
    begin
        List.OK().Invoke();
    end;
}
