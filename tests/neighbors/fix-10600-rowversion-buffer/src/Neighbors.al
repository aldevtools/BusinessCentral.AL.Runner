// The shapes next to the cells of corpus PR 2152 (session-system/row-version-writes/RowVersionJournalBatch.al): a read of the
// SystemRowVersion of the Record variable that ran a plain Insert sends the table's waiting rows (assumption
// insert-buffer-version-read). Each test asserts what BC shows where the cells measure it (Database.LastUsedRowVersion()
// equals the version the read gave); the neighbors the cells do not measure keep main's answer and assert the same relation,
// so a neighbor that fails on both runs is main's answer kept.
// - Own*: the read of the Insert's own variable (the cells' `own`), one and several waiting rows;
// - Get, Copy, Param, FieldRef: another buffer reads (the cells' `get`, `findfirst`, `recref`);
// - Blob, Wide, Ext: a table with a Blob field, with 61 fields, with a table extension (the cells measure none);
// - Sixth: six waiting rows of a narrow table (the buffer holds 5);
// - Full*: five waiting rows of a narrow table fill the buffer (the cells' `Batch5`): the full buffer sends by itself;
// - Temp: a temporary Record;
// - LineAhead: a row of another table inserted after the Insert and before the read (the cells' `lineget` NoBefore);
// - OtherWaits: a row of another table waits with a lower row version (the cells' `notrig`).
table 50100 "NB RV Narrow"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "NB RV Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50102 "NB RV Blob"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50103 "NB RV Wide"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; F002; Text[30]) { }
        field(3; F003; Integer) { }
        field(4; F004; Text[30]) { }
        field(5; F005; Integer) { }
        field(6; F006; Text[30]) { }
        field(7; F007; Integer) { }
        field(8; F008; Text[30]) { }
        field(9; F009; Integer) { }
        field(10; F010; Text[30]) { }
        field(11; F011; Integer) { }
        field(12; F012; Text[30]) { }
        field(13; F013; Integer) { }
        field(14; F014; Text[30]) { }
        field(15; F015; Integer) { }
        field(16; F016; Text[30]) { }
        field(17; F017; Integer) { }
        field(18; F018; Text[30]) { }
        field(19; F019; Integer) { }
        field(20; F020; Text[30]) { }
        field(21; F021; Integer) { }
        field(22; F022; Text[30]) { }
        field(23; F023; Integer) { }
        field(24; F024; Text[30]) { }
        field(25; F025; Integer) { }
        field(26; F026; Text[30]) { }
        field(27; F027; Integer) { }
        field(28; F028; Text[30]) { }
        field(29; F029; Integer) { }
        field(30; F030; Text[30]) { }
        field(31; F031; Integer) { }
        field(32; F032; Text[30]) { }
        field(33; F033; Integer) { }
        field(34; F034; Text[30]) { }
        field(35; F035; Integer) { }
        field(36; F036; Text[30]) { }
        field(37; F037; Integer) { }
        field(38; F038; Text[30]) { }
        field(39; F039; Integer) { }
        field(40; F040; Text[30]) { }
        field(41; F041; Integer) { }
        field(42; F042; Text[30]) { }
        field(43; F043; Integer) { }
        field(44; F044; Text[30]) { }
        field(45; F045; Integer) { }
        field(46; F046; Text[30]) { }
        field(47; F047; Integer) { }
        field(48; F048; Text[30]) { }
        field(49; F049; Integer) { }
        field(50; F050; Text[30]) { }
        field(51; F051; Integer) { }
        field(52; F052; Text[30]) { }
        field(53; F053; Integer) { }
        field(54; F054; Text[30]) { }
        field(55; F055; Integer) { }
        field(56; F056; Text[30]) { }
        field(57; F057; Integer) { }
        field(58; F058; Text[30]) { }
        field(59; F059; Integer) { }
        field(60; F060; Text[30]) { }
        field(61; F061; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50104 "NB RV Ext"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50105 "NB RV Ext Ext" extends "NB RV Ext"
{
    fields { field(50105; Extra; Text[30]) { } }
}

table 50107 "NB RV Stale"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } field(3; Qty; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete() begin end;
}

codeunit 50106 "NB RV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var
        N: Record "NB RV Narrow";
        O: Record "NB RV Other";
        B: Record "NB RV Blob";
        W: Record "NB RV Wide";
        E: Record "NB RV Ext";
    begin
        N.DeleteAll();
        O.DeleteAll();
        B.DeleteAll();
        W.DeleteAll();
        E.DeleteAll();
        Commit();
    end;

    local procedure Check(Version: BigInteger)
    begin
        if Database.LastUsedRowVersion() <> Version then
            Error('Database.LastUsedRowVersion() is not the row version read');
    end;

    [Test]
    procedure Own_Single()
    var
        N: Record "NB RV Narrow";
    begin
        Clean();
        N.Id := 1;
        N.Insert();
        Check(N.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Own_Multi()
    var
        N: Record "NB RV Narrow";
        I: Integer;
    begin
        Clean();
        for I := 1 to 3 do begin
            N.Id := I;
            N.Insert();
        end;
        Check(N.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Own_Reread()
    var
        N: Record "NB RV Narrow";
        First: BigInteger;
    begin
        Clean();
        N.Id := 1;
        N.Insert();
        First := N.SystemRowVersion;
        Check(N.SystemRowVersion);
        Check(First);
        Clean();
    end;

    [Test]
    procedure Get_Buffer()
    var
        N: Record "NB RV Narrow";
        Fresh: Record "NB RV Narrow";
    begin
        Clean();
        N.Id := 1;
        N.Insert();
        Fresh.Get(1);
        Check(Fresh.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Copy_Buffer()
    var
        N: Record "NB RV Narrow";
        Copy: Record "NB RV Narrow";
    begin
        Clean();
        N.Id := 1;
        N.Insert();
        Copy := N;
        Check(Copy.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Param_Buffer()
    var
        N: Record "NB RV Narrow";
    begin
        Clean();
        N.Id := 1;
        N.Insert();
        ReadParam(N);
        Clean();
    end;

    local procedure ReadParam(P: Record "NB RV Narrow")
    begin
        Check(P.SystemRowVersion);
    end;

    [Test]
    procedure FieldRef_Read()
    var
        N: Record "NB RV Narrow";
        RecRef: RecordRef;
    begin
        Clean();
        N.Id := 1;
        N.Insert();
        RecRef.GetTable(N);
        Check(RecRef.Field(0).Value);
        Clean();
    end;

    [Test]
    procedure Blob_Own()
    var
        B: Record "NB RV Blob";
    begin
        Clean();
        B.Id := 1;
        B.Insert();
        Check(B.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Wide_Own()
    var
        W: Record "NB RV Wide";
    begin
        Clean();
        W.Id := 1;
        W.Insert();
        Check(W.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Ext_Own()
    var
        E: Record "NB RV Ext";
    begin
        Clean();
        E.Id := 1;
        E.Insert();
        Check(E.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Sixth_Own()
    var
        N: Record "NB RV Narrow";
        I: Integer;
    begin
        Clean();
        for I := 1 to 6 do begin
            N.Id := I;
            N.Insert();
        end;
        Check(N.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Temp_Own()
    var
        T: Record "NB RV Narrow" temporary;
    begin
        Clean();
        T.Id := 1;
        T.Insert();
        if T.SystemRowVersion = 0 then
            exit;
        Clean();
    end;

    [Test]
    procedure LineAhead_Own()
    var
        N: Record "NB RV Narrow";
        O: Record "NB RV Other";
    begin
        Clean();
        N.Id := 1;
        N.Insert();
        O.Id := 1;
        O.Insert();
        O.Get(1);
        Check(N.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure OtherWaits_Own()
    var
        N: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Before: BigInteger;
    begin
        Clean();
        O.Id := 1;
        O.Insert();
        N.Id := 1;
        N.Insert(false);
        Before := N.SystemRowVersion;
        Commit();
        Check(Before);
        O.Get(1);
        if O.SystemRowVersion > Before then
            exit;
        Clean();
    end;

    [Test]
    procedure Full_NoRead()
    var
        N: Record "NB RV Narrow";
        I: Integer;
    begin
        Clean();
        for I := 1 to 5 do begin
            N.Id := I;
            N.Insert();
        end;
        Clean();
    end;

    [Test]
    procedure Full_LastUsed()
    var
        N: Record "NB RV Narrow";
        I: Integer;
    begin
        Clean();
        for I := 1 to 5 do begin
            N.Id := I;
            N.Insert();
        end;
        if Database.LastUsedRowVersion() = 0 then
            Error('Database.LastUsedRowVersion() is 0');
        Clean();
    end;

    [Test]
    procedure Full_OwnRead()
    var
        N: Record "NB RV Narrow";
        I: Integer;
    begin
        Clean();
        for I := 1 to 5 do begin
            N.Id := I;
            N.Insert();
        end;
        Check(N.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure TwoVars_SecondThenFirst()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        if N1.SystemRowVersion <> V then
            Error('the two versions differ');
        Clean();
    end;

    [Test]
    procedure TwoVars_GetThenOwn()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        G.Get(2);
        if N1.SystemRowVersion <> G.SystemRowVersion then
            Error('the two versions differ');
        Clean();
    end;

    [Test]
    procedure TwoVars_FreshGetOfFirst()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        G.Get(1);
        if G.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    [Test]
    procedure TwoVars_CopyAfterSend()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        G := N1;
        if G.SystemRowVersion <> V then
            Error('the two versions differ');
        Clean();
    end;

    [Test]
    procedure OneRef_Own()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        Ref.Open(Database::"NB RV Narrow");
        Ref.Init();
        Ref.Field(1).Value := 1;
        Ref.Insert();
        V := Ref.Field(0).Value();
        Check(V);
        Clean();
    end;

    [Test]
    procedure RefAndRec_ReadRec()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        Ref.Open(Database::"NB RV Narrow");
        Ref.Init();
        Ref.Field(1).Value := 1;
        Ref.Insert();
        N1.Id := 2;
        N1.Insert();
        V := N1.SystemRowVersion;
        if Format(Ref.Field(0).Value()) <> Format(V) then
            Error('the two versions differ');
        Clean();
    end;

    [Test]
    procedure OwnModifyAhead_Own()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        G.Id := 9;
        G.Insert();
        Commit();
        G.Get(9);
        G.Modify();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        if N1.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    [Test]
    procedure Full_TwoVars()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        for I := 2 to 5 do begin
            N2.Id := I;
            N2.Insert();
        end;
        Check(N1.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Full_ThenOtherCommittedRead()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        O.Id := 1;
        O.Insert();
        Commit();
        N1.Id := 1;
        N1.Insert();
        for I := 2 to 5 do begin
            N2.Id := I;
            N2.Insert();
        end;
        O.Get(1);
        if O.SystemRowVersion = 0 then
            Error('no version');
        Clean();
    end;

    [Test]
    procedure Full_ThenOwnCommittedRead()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        G.Id := 9;
        G.Insert();
        Commit();
        N1.Id := 1;
        N1.Insert();
        for I := 2 to 5 do begin
            N2.Id := I;
            N2.Insert();
        end;
        G.Get(9);
        if G.SystemRowVersion = 0 then
            Error('no version');
        Clean();
    end;

    [Test]
    procedure TwoTables_OtherWaitsLower()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        O.Id := 1;
        O.Insert();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        if N1.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    // Round 4: a version read sends its table's rows only while no other table's row waits. The three tests below are
    // cells of the state table where rows of two tables wait; each keeps main's answer.
    [Test]
    procedure TwoTables_OtherLower_OwnThenOtherRead()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        V: BigInteger;
    begin
        Clean();
        O.Id := 1;
        O.Insert();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N1.SystemRowVersion;
        V := O.SystemRowVersion;
        G.Get(1);
        O.Get(1);
        if O.SystemRowVersion < G.SystemRowVersion then
            Error('the other table''s row is below the row sent first');
        Clean();
    end;

    [Test]
    procedure TwoTables_OtherLower_OtherReadFirst()
    var
        N1: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        V: BigInteger;
    begin
        Clean();
        O.Id := 1;
        O.Insert();
        N1.Id := 1;
        N1.Insert();
        V := O.SystemRowVersion;
        G.Get(1);
        O.Get(1);
        if O.SystemRowVersion <> V then
            Error('the other table''s row changed its version');
        Clean();
    end;

    [Test]
    procedure TwoTables_OtherHigher_OwnRead()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        O: Record "NB RV Other";
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        O.Id := 1;
        O.Insert();
        Check(N1.SystemRowVersion);
        Clean();
    end;

    [Test]
    procedure Wide_TwoVars()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        O: Record "NB RV Other";
        Ref: RecordRef;
        Ref2: RecordRef;
        V: BigInteger;
        I: Integer;
        W1: Record "NB RV Wide";
        W2: Record "NB RV Wide";
    begin
        Clean();
        W1.Id := 1;
        W1.Insert();
        W2.Id := 2;
        W2.Insert();
        V := W2.SystemRowVersion;
        if W1.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    // A Get sent the batch; the first variable then writes its own row.
    [Test]
    procedure GetSend_WriteFirst()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        G.Get(2);
        N1.Modify();
        N1.Delete(true);
        if G.Get(1) then
            Error('the first row is still there');
        Clean();
    end;

    // The second variable's own read sent the batch; the first variable then writes its own row.
    [Test]
    procedure OwnReadSend_WriteFirst()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        N1.Modify();
        N1.Delete(true);
        if G.Get(1) then
            Error('the first row is still there');
        Clean();
    end;

    // The full buffer sent the batch; the first variable then writes its own row.
    [Test]
    procedure FullSend_WriteFirst()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        for I := 2 to 5 do begin
            N2.Id := I;
            N2.Insert();
        end;
        N1.Modify();
        N1.Delete(true);
        if G.Get(1) then
            Error('the first row is still there');
        Clean();
    end;

    // The first variable showed the batch's last version, then writes its own row.
    [Test]
    procedure ShownThenWriteFirst()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        if N1.SystemRowVersion <> V then
            Error('the two versions differ');
        N1.Modify();
        N1.Delete(true);
        if G.Get(1) then
            Error('the first row is still there');
        Clean();
    end;

    // The first variable reads its own row again: the shown version ends.
    [Test]
    procedure AfterSend_GetSameRow()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        N1.Get(1);
        if N1.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    // The first variable's key field is assigned: the shown version ends.
    [Test]
    procedure AfterSend_KeyChanged()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        N1.Id := 9;
        if N1.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    // A Commit after the send: the shown version ends.
    [Test]
    procedure AfterSend_Commit()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        Commit();
        if N1.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    // The first variable's Modify gives it a new version.
    [Test]
    procedure AfterSend_ModifyThenRead()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        N1.Modify();
        if N1.SystemRowVersion = V then
            Error('the two versions are the same');
        Clean();
    end;

    // Two reads of the first variable show the same version.
    [Test]
    procedure AfterSend_ShownTwice()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
        V: BigInteger;
        I: Integer;
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        V := N2.SystemRowVersion;
        if N1.SystemRowVersion <> V then
            Error('the two versions differ');
        if N1.SystemRowVersion <> V then
            Error('the two versions differ');
        Clean();
    end;

    // A Get sent the batch, another variable modified the first row and a Commit followed: the first variable's stale Modify.
    [Test]
    procedure StaleAfterSend_Modify()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        G.Get(1);
        G.Modify();
        Commit();
        N1.Modify();
        Clean();
    end;

    // The same, with the first variable's stale Delete(true).
    [Test]
    procedure StaleAfterSend_Delete()
    var
        N1: Record "NB RV Narrow";
        N2: Record "NB RV Narrow";
        G: Record "NB RV Narrow";
    begin
        Clean();
        N1.Id := 1;
        N1.Insert();
        N2.Id := 2;
        N2.Insert();
        G.Get(1);
        G.Modify();
        Commit();
        N1.Delete(true);
        Clean();
    end;

    // A Get sent the batch of two own Inserts; seven Commits and writes of other variables later, the first variable is a
    // stale own-Insert buffer (the shape of corpus:"LT WB P5 Stale Delete"): its Delete(true) after a Delete of the other row.
    [Test]
    procedure StaleOwnInsert_DeleteTrue()
    var
        Row: Record "NB RV Stale";
        Another: Record "NB RV Stale";
    begin
        PrepareStale(Row);
        Another.Get(2);
        Another.Delete(false);
        Row.Delete(true);
        if Row.Get(1) then
            Error('the first row is still there');
    end;

    // The same buffer, with a Delete(false).
    [Test]
    procedure StaleOwnInsert_DeleteFalse()
    var
        Row: Record "NB RV Stale";
        Another: Record "NB RV Stale";
    begin
        PrepareStale(Row);
        Another.Get(2);
        Another.Delete(false);
        Row.Delete(false);
        if Row.Get(1) then
            Error('the first row is still there');
    end;

    // The same buffer, with a Modify.
    [Test]
    procedure StaleOwnInsert_Modify()
    var
        Row: Record "NB RV Stale";
    begin
        PrepareStale(Row);
        Row.Note := 'mine';
        Row.Modify();
    end;

    local procedure PrepareStale(var Row: Record "NB RV Stale")
    var
        Another: Record "NB RV Stale";
        Changer: Record "NB RV Stale";
        Reader: Record "NB RV Stale";
        I: Integer;
    begin
        Row.DeleteAll();
        Commit();
        Row.Id := 1;
        Row.Note := 'start';
        Row.Insert(true);
        Another.Id := 2;
        Another.Insert(true);
        Changer.Get(1);
        Changer.Note := 'other';
        Changer.Modify(false);
        Commit();
        Commit();
        Commit();
        Reader.LockTable();
        Reader.FindSet();
        Another.Get(2);
        Another.Qty := 3;
        Another.Modify(false);
        for I := 4 to 7 do
            Commit();
    end;
}
