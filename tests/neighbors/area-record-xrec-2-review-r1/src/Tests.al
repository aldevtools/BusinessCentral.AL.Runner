// Shared setup and checks. Each test is a codeunit of its own, so a refusal or a Commit in one cannot reach another.
codeunit 50409 "XR2 Lib"
{
    procedure AfterInsert(var Item: Record "XR2 Item"; Mode: Integer)
    begin
        Item.DeleteAll();
        Item.Init();
        Item."No." := 'T1';
        Item.Value := 10;
        Item.Mode := Mode;
        Item.Insert(false);
    end;

    procedure AfterGet(var Item: Record "XR2 Item"; Mode: Integer)
    begin
        AfterInsert(Item, Mode);
        Clear(Item);
        Item.Get('T1');
    end;

    // The value a corpus cell pins.
    procedure Expect(Seen: Integer; Want: Integer)
    begin
        if Seen <> Want then
        Error('seen=%1', Seen);
    end;

    // What the test saw, as its failure message.
    procedure Report(Item: Record "XR2 Item")
    begin
        Error('seen=%1 after=%2', Item.Seen, Item.After);
    end;
}


codeunit 50460 "XR2 R50460"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Straight_GetAfterOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 2);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50461 "XR2 R50461"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FieldRef_GetAfterOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        RecRef.GetTable(Read);
        FldRef := RecRef.Field(2);
        FldRef.Validate(15);
        RecRef.SetTable(Read);
        Lib.Report(Read);
    end;
}

codeunit 50462 "XR2 R50462"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_GetAfterOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 11);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Read.Value := 15;
        Read.Modify(true);
        Lib.Report(Read);
    end;
}

codeunit 50463 "XR2 R50463"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_TriggerModifiesFirst()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 31);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50464 "XR2 R50464"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_TriggerGetsFirst()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 32);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50465 "XR2 R50465"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Own_Modify_RecProc_TriggerModifiesFirst()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 33);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50466 "XR2 R50466"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestPage_TrappedPageRun_GoToKey()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Card: TestPage "XR2 Item Card";
    begin
        Lib.AfterInsert(Item, 1);
        Card.Trap();
        Page.Run(Page::"XR2 Item Card", Item);
        Card.GoToKey('T1');
        Card.Value.SetValue(15);
        Error('seen=%1', Card.Seen.Value());
    end;
}

codeunit 50467 "XR2 R50467"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Straight_GetAfterOtherInsertedRow()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 2);
        Other.Init();
        Other."No." := 'T2';
        Other.Value := 10;
        Other.Mode := 2;
        Other.Insert(false);
        Read.Get('T2');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50468 "XR2 R50468"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Delete_Codeunit_GetAfterOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 11);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Read.Value := 15;
        Read.Delete(true);
        Lib.Report(Read);
    end;
}

codeunit 50469 "XR2 R50469"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_ProcAssignsXRecField()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 34);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50470 "XR2 R50470"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_ProcFiltersXRec()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 35);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50471 "XR2 R50471"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestPage_GoToKey_AfterOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Card: TestPage "XR2 Item Card";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Card.OpenEdit();
        Card.GoToKey('T1');
        Card.Value.SetValue(15);
        Error('seen=%1', Card.Seen.Value());
    end;
}

codeunit 50472 "XR2 R50472"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FieldRef_RecRefOpenGet()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        Lib.AfterInsert(Item, 1);
        RecRef.Open(Database::"XR2 Item");
        RecRef.Get(Item.RecordId);
        FldRef := RecRef.Field(2);
        FldRef.Validate(15);
        RecRef.SetTable(Read);
        Lib.Report(Read);
    end;
}

codeunit 50473 "XR2 R50473"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_GetAfterOtherModifyTrue()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(true);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50474 "XR2 R50474"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_GetAfterSameVariableModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Read.Get('T1');
        Read.Extra := 1;
        Read.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50475 "XR2 R50475"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_GetAfterOtherRecordRefModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        RecRef: RecordRef;
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        RecRef.GetTable(Other);
        RecRef.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50476 "XR2 R50476"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_GetAfterTwoOtherModifies()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Other.Extra := 2;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50477 "XR2 R50477"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_GetAfterOtherModify_InsertedRow()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Expect(Read.Seen, 10);
    end;
}

codeunit 50478 "XR2 R50478"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_GetAfterOtherModifyAll()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.ModifyAll(Extra, 1, false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50479 "XR2 R50479"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Insert_Codeunit_AfterTransferFields()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 11);
        Read.TransferFields(Item);
        Read."No." := 'T2';
        Read.Insert(true);
        Lib.Report(Read);
    end;
}

codeunit 50480 "XR2 R50480"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Own_Insert_RecProc_AfterTransferFields()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 12);
        Read.TransferFields(Item);
        Read."No." := 'T2';
        Read.Insert(true);
        Lib.Report(Read);
    end;
}

codeunit 50481 "XR2 R50481"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_TriggerValidatesOtherField()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 36);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50482 "XR2 R50482"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_TriggerAssignsField()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 37);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50483 "XR2 R50483"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_CodeunitGetsFirst()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 38);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50484 "XR2 R50484"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Own_Modify_RecProc_TriggerGetsFirst()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 39);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50485 "XR2 R50485"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Own_Modify_RecProc_TriggerAssignsField()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 40);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50486 "XR2 R50486"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestPage_TriggeredCard_GoToKey()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Card: TestPage "XR2 Item Card Triggered";
    begin
        Lib.AfterInsert(Item, 1);
        Card.OpenEdit();
        Card.GoToKey('T1');
        Card.Value.SetValue(15);
        Error('seen=%1', Card.Seen.Value());
    end;
}

codeunit 50497 "XR2 R50497"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_CopyOfAfterInsertBuffer()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Read.TransferFields(Item);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

// Fix round 1, second part: the write trigger's stamp (any record method or whole-record write on Rec before the call) and
// the FieldRef chain's RecordRef read of its own.

codeunit 50487 "XR2 R50487"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_TriggerSetsRange()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 41);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50488 "XR2 R50488"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Write_Modify_Codeunit_TriggerAssignsWholeRecord()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 42);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50490 "XR2 R50490"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Own_Modify_RecProc_TriggerSetsRange()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 43);
        Item.Value := 15;
        Item.Modify(true);
        Lib.Report(Item);
    end;
}

codeunit 50489 "XR2 R50489"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FieldRef_GetTableThenRecRefFind()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Read: Record "XR2 Item";
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        Lib.AfterGet(Item, 1);
        RecRef.GetTable(Item);
        RecRef.Find('=');
        FldRef := RecRef.Field(2);
        FldRef.Validate(15);
        RecRef.SetTable(Read);
        Lib.Report(Read);
    end;
}

// Review round 2 (H7): FindFirst after a write to the row keeps main's answer.
codeunit 50441 "XR2 R50441"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50442 "XR2 R50442"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterOtherModifyAll()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.ModifyAll(Extra, 1, false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50443 "XR2 R50443"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterOtherRename()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Rename('T2');
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50444 "XR2 R50444"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterOtherDeleteInsert()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Delete(false);
        Other.Insert(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50445 "XR2 R50445"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterOtherModifyTrue()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(true);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50446 "XR2 R50446"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterTwoOtherModifies()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Other.Extra := 2;
        Other.Modify(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50447 "XR2 R50447"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterInsertWithoutDeleteAll()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Item.Init();
        Item."No." := 'T1';
        Item.Value := 10;
        Item.Mode := 1;
        Item.Insert(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

// Last: its Commit marks the tests after it.
codeunit 50498 "XR2 R50498"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Validate_GetBySystemIdOfCommittedRow()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.GetBySystemId(Item.SystemId);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

// Control: a Validate with no chain below it (Mode 0) on the AfterGet buffer passes on main and head, so the app's runs are
// compared (tools/compare_junit.py stops on an app where nothing passes).
codeunit 50408 "XR2 Control 50408"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Control_ValidateWithoutChain()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
    begin
        Lib.AfterGet(Item, 0);
        Item.Validate(Value, 15);
        Lib.Expect(Item.Value, 15);
    end;
}
