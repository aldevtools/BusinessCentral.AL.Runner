codeunit 51019 "NRR Helpers"
{
    procedure Check(Ok: Boolean; What: Text)
    begin
        if not Ok then
            Error('Check failed: %1', What);
    end;

    procedure SeedItem(No: Code[10])
    var
        Item: Record "NRR Item";
    begin
        Item."No." := No;
        Item.Kind := 'K';
        Item.Amount := 5;
        Item.Insert();
    end;
}

// Row cache: every shape the pin (P81LoadFields.al:451-481) does not measure keeps main's answer.
codeunit 50996 "NRR RowCache"
{
    Subtype = Test;

    [Test]
    procedure RC_GetOtherKeyAfter()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        H.SeedItem('A2');
        Full.Get('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        Item.Get('A2');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_NextAfter()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        H.SeedItem('A2');
        Full.Get('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        Item.Next();
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_SecondaryKey()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        Full.Get('A1');
        Item.SetCurrentKey(Kind);
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        H.Check(Item.AreFieldsLoaded("No."), 'No. loaded');
    end;

    [Test]
    procedure RC_SecondGetSameRow()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        Full.Get('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        Item.Get('A1');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_InitBetween()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        Full.Get('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        Item.Init();
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_ClearBetween()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        Full.Get('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        Clear(Item);
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded (main)');
    end;

    [Test]
    procedure RC_AssignBetween()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        Full.Get('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        Item.Kind := 'X';
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_CommitBetween()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('C1');
        Full.Get('C1');
        Commit();
        Item.SetLoadFields(Amount);
        Item.Get('C1');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_RollbackBetween()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A1');
        Full.Get('A1');
        asserterror ModifyAndFail('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_CopyOfCachedBuffer()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
        Other: Record "NRR Item";
    begin
        H.SeedItem('A1');
        Full.Get('A1');
        Item.SetLoadFields(Amount);
        Item.Get('A1');
        Other := Item;
        H.Check(not Other.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure RC_OneOwnField_SameShape()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
        Item: Record "NRR Item";
    begin
        H.SeedItem('A9');
        Full.Get('A9');
        Item.SetLoadFields(Amount);
        Item.Get('A9');
        H.Check(Item.AreFieldsLoaded(Kind), 'Kind loaded');
    end;

    local procedure ModifyAndFail(No: Code[10])
    var
        Item: Record "NRR Item";
    begin
        Item.Get(No);
        Item.Amount := 9;
        Item.Modify();
        Error('roll back');
    end;
}

// A full Get in an earlier test of the codeunit does not serve a later test's partial Get (main).
codeunit 50997 "NRR RowCache Earlier Test"
{
    Subtype = Test;

    [Test]
    procedure RC_A_FullGet()
    var
        H: Codeunit "NRR Helpers";
        Full: Record "NRR Item";
    begin
        H.SeedItem('E1');
        Full.Get('E1');
    end;

    [Test]
    procedure RC_B_PartialGetLaterTest()
    var
        H: Codeunit "NRR Helpers";
        Item: Record "NRR Item";
    begin
        Item.SetLoadFields(Amount);
        Item.Get('E1');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;
}

// SystemId after a failed guarded Insert: the shapes corpus PR 1313 does not measure keep main's answer.
codeunit 50998 "NRR FailedInsert"
{
    Subtype = Test;

    [Test]
    procedure FI_Database_KeepId_NullBefore()
    var
        H: Codeunit "NRR Helpers";
        Row: Record "NRR Row";
        Second: Record "NRR Row";
    begin
        Row."No." := 'D1';
        Row.Insert();
        Second."No." := 'D1';
        H.Check(not Second.Insert(false, true), 'fails');
        H.Check(not IsNullGuid(Second.SystemId), 'keeps the id (main)');
    end;

    [Test]
    procedure FI_Temp_InsertTrue()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        H.Check(not TempSecond.Insert(true), 'fails');
        H.Check(TempSecond.SystemId = Assigned, 'keeps the id (main)');
    end;

    [Test]
    procedure FI_Temp_OwnTable()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempRow.Init();
        TempRow."No." := 'T1';
        Assigned := CreateGuid();
        TempRow.SystemId := Assigned;
        H.Check(not TempRow.Insert(), 'fails');
        H.Check(TempRow.SystemId = Assigned, 'keeps the id (main)');
    end;

    [Test]
    procedure FI_Temp_NeverRead()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
    end;

    [Test]
    procedure FI_Temp_ReadThroughCopy()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
        Other: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        Other := TempSecond;
        H.Check(IsNullGuid(Other.SystemId), 'null');
    end;

    [Test]
    procedure FI_Temp_ReadAfterInit()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        TempSecond.Init();
        H.Check(IsNullGuid(TempSecond.SystemId), 'null after Init');
    end;

    [Test]
    procedure FI_Temp_ReinsertNeverRead()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        TempSecond."No." := 'T2';
        TempSecond.Insert();
    end;

    [Test]
    procedure FI_Temp_ReinsertReadThroughOther()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        TempSecond."No." := 'T2';
        TempSecond.Insert();
        TempRow.Get('T2');
        H.Check(IsNullGuid(TempRow.SystemId), 'the stored id is null');
    end;

    [Test]
    procedure FI_Temp_ModifyNeverRead()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        TempSecond.Modify();
    end;

    [Test]
    procedure FI_Temp_RenameNeverRead()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        TempSecond.Rename('T3');
    end;

    [Test]
    procedure FI_Temp_ReadAfterClear()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(), 'fails');
        Clear(TempSecond);
        H.Check(IsNullGuid(TempSecond.SystemId), 'null after Clear');
    end;

    [Test]
    procedure FI_Temp_RecordRef()
    var
        H: Codeunit "NRR Helpers";
        TempRow: Record "NRR Row" temporary;
        TempSecond: Record "NRR Row" temporary;
        Ref: RecordRef;
        Assigned: Guid;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        Assigned := CreateGuid();
        TempSecond.SystemId := Assigned;
        Ref.GetTable(TempSecond);
        H.Check(not Ref.Insert(), 'fails');
        Ref.SetTable(TempSecond);
        H.Check(TempSecond.SystemId = Assigned, 'keeps the id (main)');
    end;
}

// Record.Relation: a table in a namespace and a table-extension field keep main's answer.
codeunit 50999 "NRR Relation"
{
    Subtype = Test;

    [Test]
    procedure Rel_Namespace_UnmatchedCond()
    var
        H: Codeunit "NRR Helpers";
        Src: Record NRR.Spaced."NRR Spaced Source";
    begin
        Src.Kind := Src.Kind::B;
        H.Check(Src.Relation(Src.CondOne) = 0, '0 (main)');
    end;

    [Test]
    procedure Rel_Namespace_NoRelation()
    var
        Src: Record NRR.Spaced."NRR Spaced Source";
    begin
        asserterror Src.Relation(Src.NoRelation);
    end;

    [Test]
    procedure Rel_TableExt_UnmatchedCond()
    var
        H: Codeunit "NRR Helpers";
        Src: Record "NRR Source";
    begin
        Src.Kind := Src.Kind::B;
        H.Check(Src.Relation(Src.ExtCond) = 0, '0 (main)');
    end;

    [Test]
    procedure Rel_TableExt_NoRelation()
    var
        Src: Record "NRR Source";
    begin
        asserterror Src.Relation(Src.ExtNoRelation);
    end;
}
