codeunit 50989 "NRP Helpers"
{


    procedure ExpectError(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('Expected error <%1>, got <%2>', Expected, GetLastErrorText());
    end;

    procedure Check(Ok: Boolean; What: Text)
    begin
        if not Ok then
            Error('Check failed: %1', What);
    end;

    procedure SeedItem(No: Code[10])
    var
        Item: Record "NRP Item";
    begin
        Item."No." := No;
        Item.Kind := 'K';
        Item.Amount := 5;
        Item.Insert();
    end;
}

codeunit 50970 "NRP Relation_NoRelation_NoCapt"
{
    Subtype = Test;

    // Record.Relation: the cell (no caption) and its neighbors.
    [Test]
    procedure Relation_NoRelation_NoCaption()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
        T: Integer;
    begin
        asserterror T := Src.Relation(Src.NoRelation);
        H.ExpectError('No relationship has been associated with the field NoRelation in NRP Source.');
        H.Check(GetLastErrorCode() = 'NoRelationship', 'code');
    end;
}

codeunit 50971 "NRP Relation"
{
    Subtype = Test;

    [Test]
    procedure Relation_UnmatchedCond_NoCaption()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
        T: Integer;
    begin
        Src.Kind := Src.Kind::B;
        asserterror T := Src.Relation(Src.CondOne);
        H.ExpectError('No relationship has been associated with the field CondOne in NRP Source.');
    end;

    [Test]
    procedure Relation_UnmatchedCond_TempGet()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source" temporary;
        T: Integer;
    begin
        Src."No." := 'S1';
        Src.Kind := Src.Kind::B;
        Src.Insert();
        Clear(Src);
        Src.Get('S1');
        asserterror T := Src.Relation(Src.CondOne);
        H.ExpectError('No relationship has been associated with the field CondOne in NRP Source.');
    end;

    [Test]
    procedure Relation_UnmatchedCond_DatabaseGet()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
        T: Integer;
    begin
        Src."No." := 'S1';
        Src.Kind := Src.Kind::B;
        Src.Insert();
        Clear(Src);
        Src.Get('S1');
        asserterror T := Src.Relation(Src.CondOne);
        H.ExpectError('No relationship has been associated with the field CondOne in NRP Source.');
    end;

    [Test]
    procedure Relation_MatchedArm()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
    begin
        Src.Kind := Src.Kind::A;
        H.Check(Src.Relation(Src.CondOne) = Database::"NRP Target", 'matched arm');
    end;

    [Test]
    procedure Relation_Plain()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
    begin
        H.Check(Src.Relation(Src.Plain) = Database::"NRP Target", 'plain');
    end;
}

codeunit 50972 "NRP Relation_CaptionedField_No"
{
    Subtype = Test;

    [Test]
    procedure Relation_CaptionedField_NoRelation()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
        T: Integer;
    begin
        asserterror T := Src.Relation(Src.CaptionedNoRel);
        H.Check(GetLastErrorCode() = 'NoRelationship', 'code');
    end;
}

codeunit 50973 "NRP Relation_CaptionedField_Un"
{
    Subtype = Test;

    [Test]
    procedure Relation_CaptionedField_Unmatched()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
        T: Integer;
    begin
        Src.Kind := Src.Kind::B;
        asserterror T := Src.Relation(Src.CaptionedCond);
        H.Check(GetLastErrorCode() = 'NoRelationship', 'code');
    end;
}

codeunit 50974 "NRP Relation_CaptionedTable_No"
{
    Subtype = Test;

    [Test]
    procedure Relation_CaptionedTable_NoRelation()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Captioned Source";
        T: Integer;
    begin
        asserterror T := Src.Relation(Src.NoRelation);
        H.Check(GetLastErrorCode() = 'NoRelationship', 'code');
    end;
}

codeunit 50975 "NRP Relation_SystemField"
{
    Subtype = Test;

    [Test]
    procedure Relation_SystemField()
    var
        H: Codeunit "NRP Helpers";
        Src: Record "NRP Source";
        T: Integer;
    begin
        asserterror T := Src.Relation(Src.SystemId);
        H.Check(GetLastErrorCode() = 'NoRelationship', 'code');
    end;
}

codeunit 50976 "NRP LoadFields"
{
    Subtype = Test;

    [Test]
    procedure LoadFields_FullGetOtherVariable()
    var
        H: Codeunit "NRP Helpers";
        Full: Record "NRP Item";
        Item: Record "NRP Item";
    begin
        H.SeedItem('K10');
        Full.Get('K10');
        Item.SetLoadFields(Amount);
        Item.Get('K10');
        H.Check(Item.AreFieldsLoaded(Kind), 'Kind loaded');
    end;

    [Test]
    procedure LoadFields_InsertedNotRead()
    var
        H: Codeunit "NRP Helpers";
        Item: Record "NRP Item";
    begin
        H.SeedItem('K11');
        Item.SetLoadFields(Amount);
        Item.Get('K11');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure LoadFields_FullFindFirstThenGet()
    var
        H: Codeunit "NRP Helpers";
        Full: Record "NRP Item";
        Item: Record "NRP Item";
    begin
        H.SeedItem('K12');
        Full.FindFirst();
        Item.SetLoadFields(Amount);
        Item.Get('K12');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure LoadFields_FullGetThenFindFirst()
    var
        H: Codeunit "NRP Helpers";
        Full: Record "NRP Item";
        Item: Record "NRP Item";
    begin
        H.SeedItem('K13');
        Full.Get('K13');
        Item.SetRange("No.", 'K13');
        Item.SetLoadFields(Amount);
        Item.FindFirst();
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure LoadFields_ModifiedAfterFullGet()
    var
        H: Codeunit "NRP Helpers";
        Full: Record "NRP Item";
        Item: Record "NRP Item";
    begin
        H.SeedItem('K14');
        Full.Get('K14');
        Full.Kind := 'K2';
        Full.Modify();
        Item.SetLoadFields(Amount);
        Item.Get('K14');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure LoadFields_SelectLatestVersion()
    var
        H: Codeunit "NRP Helpers";
        Full: Record "NRP Item";
        Item: Record "NRP Item";
    begin
        H.SeedItem('K15');
        Full.Get('K15');
        SelectLatestVersion();
        Item.SetLoadFields(Amount);
        Item.Get('K15');
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure LoadFields_AfterCommit()
    var
        H: Codeunit "NRP Helpers";
        Full: Record "NRP Item";
        Item: Record "NRP Item";
    begin
        H.SeedItem('K16');
        Full.Get('K16');
        Commit();
        Item.SetLoadFields(Amount);
        Item.Get('K16');
        // A Commit between the Gets is not measured: main's answer.
        H.Check(not Item.AreFieldsLoaded(Kind), 'Kind not loaded');
    end;

    [Test]
    procedure LoadFields_RecordRefGet()
    var
        H: Codeunit "NRP Helpers";
        Full: Record "NRP Item";
        RecRef: RecordRef;
    begin
        H.SeedItem('K17');
        Full.Get('K17');
        RecRef.Open(Database::"NRP Item");
        RecRef.SetLoadFields(3);
        RecRef.Get(Full.RecordId);
        H.Check(RecRef.AreFieldsLoaded(2), 'Kind loaded');
    end;
}

codeunit 50978 "NRP FailedInsert"
{
    Subtype = Test;

    // SystemId after a failed guarded Insert: the cell and its neighbors.
    [Test]
    procedure FailedInsert_Temp_Assigned()
    var
        H: Codeunit "NRP Helpers";
        TempRow: Record "NRP Row" temporary;
        TempSecond: Record "NRP Row" temporary;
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
    procedure FailedInsert_Temp_NoAssignment()
    var
        H: Codeunit "NRP Helpers";
        TempRow: Record "NRP Row" temporary;
        TempSecond: Record "NRP Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        H.Check(not TempSecond.Insert(), 'fails');
        H.Check(IsNullGuid(TempSecond.SystemId), 'null');
    end;

    [Test]
    procedure FailedInsert_Temp_WithSystemId()
    var
        H: Codeunit "NRP Helpers";
        TempRow: Record "NRP Row" temporary;
        TempSecond: Record "NRP Row" temporary;
    begin
        TempRow."No." := 'T1';
        TempRow.Insert();
        TempSecond.Copy(TempRow, true);
        TempSecond.Init();
        TempSecond."No." := 'T1';
        TempSecond.SystemId := CreateGuid();
        H.Check(not TempSecond.Insert(false, true), 'fails');
        H.Check(IsNullGuid(TempSecond.SystemId), 'null');
    end;

    [Test]
    procedure FailedInsert_Database_WithSystemId()
    var
        H: Codeunit "NRP Helpers";
        Row: Record "NRP Row";
        Second: Record "NRP Row";
    begin
        Row."No." := 'K26';
        Row.Insert();
        Second."No." := 'K26';
        Second.SystemId := CreateGuid();
        H.Check(not Second.Insert(false, true), 'fails');
        H.Check(IsNullGuid(Second.SystemId), 'null');
    end;

    [Test]
    procedure FailedInsert_Database_Plain()
    var
        H: Codeunit "NRP Helpers";
        Row: Record "NRP Row";
        Second: Record "NRP Row";
    begin
        Row."No." := 'K27';
        Row.Insert();
        Second."No." := 'K27';
        Second.SystemId := CreateGuid();
        H.Check(not Second.Insert(), 'fails');
        H.Check(IsNullGuid(Second.SystemId), 'null');
    end;

    [Test]
    procedure FailedInsert_Database_TrueTrue()
    var
        H: Codeunit "NRP Helpers";
        Row: Record "NRP Row";
        Second: Record "NRP Row";
        Assigned: Guid;
    begin
        Row."No." := 'K28';
        Row.Insert();
        Second."No." := 'K28';
        Assigned := CreateGuid();
        Second.SystemId := Assigned;
        H.Check(not Second.Insert(true, true), 'fails');
    end;
}
