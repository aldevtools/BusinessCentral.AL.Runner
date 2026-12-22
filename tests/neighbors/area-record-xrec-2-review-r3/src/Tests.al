// Review round 3 of PR 9525: the 15 shapes of the review (P50410-P50424), then the facts of the pinned cells the new
// matcher reads (R50430-R50441). Each test is a codeunit of its own.
codeunit 50410 "XR2 P50410"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_ThenOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50411 "XR2 P50411"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_ThenOtherValueModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        Other.Get('T1');
        Other.Value := 99;
        Other.Modify(false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50412 "XR2 P50412"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_ThenOtherDelete()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        Other.Get('T1');
        Other.Delete(false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50413 "XR2 P50413"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_ThenOtherModifyAll()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        Other.ModifyAll(Value, 99, false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50414 "XR2 P50414"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_ThenOtherModifyTrue()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(true);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50415 "XR2 P50415"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertedGet_ThenOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Read.Get('T1');
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50416 "XR2 P50416"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertedGet_ThenOtherValueModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Read.Get('T1');
        Other.Get('T1');
        Other.Value := 99;
        Other.Modify(false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50417 "XR2 P50417"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedOtherModify_GetThenOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Other.Get('T1');
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Other.Extra := 2;
        Other.Modify(false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50418 "XR2 P50418"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure F1_DeleteInsertModify_Get()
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
        Other.Extra := 1;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50419 "XR2 P50419"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AfterGet_OtherDeleteInsert()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Delete(false);
        Other.Value := 99;
        Other.Insert(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50420 "XR2 P50420"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_ThenOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Read.FindFirst();
        Other.Get('T1');
        Other.Value := 99;
        Other.Modify(false);
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50421 "XR2 P50421"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterOtherInsertOfOtherRow()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Init();
        Other."No." := 'T2';
        Other.Value := 5;
        Other.Insert(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50422 "XR2 P50422"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_FindsRowInsertedByOther()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Init();
        Other."No." := 'A0';
        Other.Value := 10;
        Other.Mode := 1;
        Other.Insert(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50423 "XR2 P50423"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_AfterOtherDeleteOfOtherRow()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Init();
        Other."No." := 'T2';
        Other.Insert(false);
        Other.Delete(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50424 "XR2 P50424"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OwnInsert_ThenOtherModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Other.Get('T1');
        Other.Value := 99;
        Other.Modify(false);
        Read := Item;
        Item.Validate(Value, 15);
        Lib.Report(Item);
        exit;
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50430 "XR2 R50430"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_InsertRunsTrigger()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Item.DeleteAll();
        Item.Init();
        Item."No." := 'T1';
        Item.Value := 10;
        Item.Mode := 1;
        Item.Insert(true);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50431 "XR2 R50431"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_DeleteAllRunsTrigger()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Item.DeleteAll(true);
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

codeunit 50432 "XR2 R50432"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_ReaderInsertedTheRow()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Lib.AfterInsert(Read, 1);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50433 "XR2 R50433"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InsertedRow_InserterModifiesThenGet()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Lib.AfterInsert(Item, 1);
        Item.Extra := 1;
        Item.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50434 "XR2 R50434"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_CommitAfterTheGet()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        Commit();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50435 "XR2 R50435"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_RolledBackModifyAfterTheGet()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        asserterror begin
            Other.Get('T1');
            Other.Extra := 1;
            Other.Modify(false);
            Error('roll back');
        end;
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50436 "XR2 R50436"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_OtherTableWriteAfterTheGet()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Read.Get('T1');
        Log."Entry No." := 1;
        Log.Insert();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50437 "XR2 R50437"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_OtherTableWriteBeforeTheGet()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Log."Entry No." := 1;
        Log.Insert();
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50438 "XR2 R50438"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedRowModifiedByOther_ValueField()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        Other.Get('T1');
        Other.Value := 99;
        Other.Modify(false);
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50439 "XR2 R50439"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_InsertThroughRecordRef()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Item.DeleteAll();
        Ref.Open(Database::"XR2 Item");
        Ref.Field(1).Value := 'T1';
        Ref.Field(2).Value := 10;
        Ref.Field(3).Value := 1;
        Ref.Insert(false);
        Read.FindFirst();
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

codeunit 50440 "XR2 R50440"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_FilteredDeleteAll()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Item.SetRange("No.", 'T1');
        Item.DeleteAll();
        Item.Reset();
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

codeunit 50441 "XR2 R50441"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindFirst_DeleteAllThroughRecordRef()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
        Log: Record "XR3 Log";
        Ref: RecordRef;
    begin
        Ref.Open(Database::"XR2 Item");
        Ref.DeleteAll();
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

codeunit 50442 "XR2 R50442"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommittedGet_AfterRolledBackModify()
    var
        Lib: Codeunit "XR2 Lib";
        Item: Record "XR2 Item";
        Other: Record "XR2 Item";
        Read: Record "XR2 Item";
    begin
        Lib.AfterInsert(Item, 1);
        Commit();
        asserterror begin
            Other.Get('T1');
            Other.Extra := 1;
            Other.Modify(false);
            Error('roll back');
        end;
        Read.Get('T1');
        Read.Validate(Value, 15);
        Lib.Report(Read);
    end;
}

// Control: a Validate with no chain below it (Mode 0) on the AfterGet buffer passes on main and head, so the app's runs are
// compared (tools/compare_junit.py stops on an app where nothing passes).
codeunit 50425 "XR2 Control 50425"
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
