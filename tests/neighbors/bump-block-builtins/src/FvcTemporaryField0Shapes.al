// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/fieldref/fieldref-value-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160); own tables 79180 and 79181, helper codeunit 79180, test codeunits 79181 to 79184
// local object: ids 79180 - 79184 and the prefix "PB" are free in the whole tree (check-object-ids) and on the open corpus branches.
// Probe (al-runner PR 10804, follow-up of FvcTimestampField.al): FieldRef.Value of field 0 (the timestamp / row version field) of a
//   TEMPORARY record, on a table without a timestamp field ("PB Row": Code key and a Text field), read into a Code, a Text and a
//   BigInteger ('zero' when the text is 0, 'number' when it is a whole number) and compared with the version of the database row
//   the record came from ('equals the database row', 'other nonzero' or 'zero').
//   FvcTimestampField.al pins one shape: a new row inserted through RecordRef.Insert reads 0. This file measures the shapes
//   around it. Every cell is the same on BC 27.5, 28.5 and 29.0.
//   - A NEW row (key set by hand, never transferred) reads 0 in every cell: before Insert; after Record.Insert and RecordRef.GetTable; after
//     RecordRef.Insert; after FindFirst, FindLast, FindSet and Next, Find('-'), Find('+'), Next(-1) and Get; for one row and for three rows;
//     after Modify (also a second Modify) and after Rename, through Record and through RecordRef; passed to another procedure by var, by
//     value and as a RecordRef, also through two levels of var parameters and after FindSet and Next; Copy(Source) and Copy(Source, true) of
//     the record; RecordRef.Copy(Source) and Copy(Source, true) into a RecordRef opened temporary and (plain Copy) opened as a normal
//     table; the result of TransferFields from another temporary record and of TransferFields(Db, false) with a key set by hand;
//     the result of Clear after a transfer.
//   - A row copied from a DATABASE row by TransferFields(Db) keeps that row's version: before Insert, after Insert, after FindFirst,
//     after Modify, after Rename (also with no read between the statements), after RecordRef.GetTable and SetTable of the database row,
//     after Copy (plain and shared, before and after the Insert), Copy of a database record into a temporary one and of a temporary
//     one into a database record variable, RecordRef.Copy of it (plain and shared into a temporary RecordRef, plain into a normal
//     one), passed by var, by value and as a RecordRef. Three transferred rows read back with FindSet and Next each read their own
//     database version. In one temporary table a new row reads 0 and a transferred row reads its database version. Init() after a
//     TransferFields keeps the version; Clear() resets it to 0.
//   - RecordRef.Copy into a RecordRef that is not open raises RecordNotOpened 'The record is not open.'; Copy(Source, true) into a RecordRef
//     opened as a normal table raises Argument 'The COPY function can only be used with the shareTable argument set to true if both
//     records are temporary.'
//   - A table with an SQLTimestamp field ("PB Stamp Row"): a new row reads 0 before and after Insert and after Modify; a transferred
//     row reads a nonzero version after Insert, Copy and Copy(Source, true), by var parameter and after FindSet; after Init() and a
//     new key a row still reads the version that was transferred.
//   Measured with a standalone app on local BC 27.5, 28.5 and 29.0 (Linux, W1, en-US session) on 2026-12-14; the values are those runs'
//   readings, turned into Expect and Verify. No version number is asserted: the relation to the database row is.
// BC versions: 27, 28, 29 by CI
table 79180 "PB Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 79181 "PB Stamp Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Stamp; BigInteger) { SQLTimestamp = true; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 79180 "PB Probe"
{
    procedure Kind(T: Text): Text
    var
        B: BigInteger;
    begin
        if T = '0' then
            exit('zero');
        if (T <> '') and (DelChr(T, '=', '0123456789') = '') and Evaluate(B, T) then
            exit('number');
        exit('text ' + T);
    end;

    local procedure CodeOf(var RR: RecordRef): Code[20]
    var
        FR: FieldRef;
    begin
        FR := RR.Field(0);
        exit(FR.Value);
    end;

    local procedure TextOf(var RR: RecordRef): Text
    var
        FR: FieldRef;
    begin
        FR := RR.Field(0);
        exit(FR.Value);
    end;

    [TryFunction]
    local procedure TryRead(var RR: RecordRef; What: Text; var R: Text)
    var
        FR: FieldRef;
        B: BigInteger;
    begin
        case What of
            'code':
                R := Kind(CodeOf(RR));
            'text':
                R := Kind(TextOf(RR));
            'big':
                begin
                    FR := RR.Field(0);
                    B := FR.Value;
                    R := Kind(Format(B, 0, 9));
                end;
        end;
    end;

    local procedure One(var RR: RecordRef; What: Text): Text
    var
        R: Text;
    begin
        ClearLastError();
        if TryRead(RR, What, R) then
            exit(R);
        R := 'E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode();
        ClearLastError();
        exit(R);
    end;

    [TryFunction]
    local procedure TryBig(var RR: RecordRef; var B: BigInteger)
    var
        FR: FieldRef;
    begin
        FR := RR.Field(0);
        B := FR.Value;
    end;

    procedure Stamp(var RR: RecordRef): BigInteger
    var
        B: BigInteger;
    begin
        if TryBig(RR, B) then
            exit(B);
        ClearLastError();
        exit(-1);
    end;

    // Field 0 of RR as a Code, a Text and a BigInteger (each: zero, number or the error), and its relation to DbStamp.
    procedure Obs(var Observer: Codeunit "Probe Observer"; Name: Text; var RR: RecordRef; DbStamp: BigInteger)
    var
        S: BigInteger;
        Rel: Text;
    begin
        Observer.Observe(Name, 'code=' + One(RR, 'code') + ' text=' + One(RR, 'text') + ' big=' + One(RR, 'big'));
        S := Stamp(RR);
        if S = 0 then
            Rel := 'zero'
        else
            if (DbStamp > 0) and (S = DbStamp) then
                Rel := 'equals the database row'
            else
                Rel := 'other nonzero';
        Observer.Observe(Name + '.rel', Rel);
    end;

    procedure DbStampOf(KeyValue: Code[20]): BigInteger
    var
        Db: Record "PB Row";
        RR: RecordRef;
    begin
        Db.Get(KeyValue);
        RR.GetTable(Db);
        exit(Stamp(RR));
    end;

    procedure Seed()
    var
        Db: Record "PB Row";
    begin
        Db.DeleteAll();
        Db."No." := 'D1';
        Db.Name := 'db one';
        Db.Insert();
        Db."No." := 'D2';
        Db.Name := 'db two';
        Db.Insert();
        Db."No." := 'D3';
        Db.Name := 'db three';
        Db.Insert();
    end;

    procedure SeedStamp()
    var
        Db: Record "PB Stamp Row";
    begin
        Db.DeleteAll();
        Db."No." := 'D1';
        Db.Insert();
        Db."No." := 'D2';
        Db.Insert();
    end;

    procedure ReadVar(var Observer: Codeunit "Probe Observer"; Name: Text; var R: Record "PB Row" temporary; DbStamp: BigInteger)
    var
        RR: RecordRef;
    begin
        RR.GetTable(R);
        Obs(Observer, Name, RR, DbStamp);
    end;

    procedure ReadValue(var Observer: Codeunit "Probe Observer"; Name: Text; R: Record "PB Row" temporary; DbStamp: BigInteger)
    var
        RR: RecordRef;
    begin
        RR.GetTable(R);
        Obs(Observer, Name, RR, DbStamp);
    end;

    procedure ReadRef(var Observer: Codeunit "Probe Observer"; Name: Text; var RR: RecordRef; DbStamp: BigInteger)
    begin
        Obs(Observer, Name, RR, DbStamp);
    end;

    procedure ReadStampVar(var Observer: Codeunit "Probe Observer"; Name: Text; var R: Record "PB Stamp Row" temporary; DbStamp: BigInteger)
    var
        RR: RecordRef;
    begin
        RR.GetTable(R);
        Obs(Observer, Name, RR, DbStamp);
    end;
}

codeunit 79181 "PB Field0 New Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A new row inserted through Record.Insert and read through RecordRef.GetTable of the record, then found again.
    [Test]
    procedure New_RecordInsert_GetTable()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'before_insert', RR, 0);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_insert', RR, 0);
        Tmp.FindFirst();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_findfirst', RR, 0);
        Tmp.Get('T1');
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_get', RR, 0);
        Observer.Expect('before_insert', 'code=zero text=zero big=zero');
        Observer.Expect('before_insert.rel', 'zero');
        Observer.Expect('after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('after_insert.rel', 'zero');
        Observer.Expect('after_findfirst', 'code=zero text=zero big=zero');
        Observer.Expect('after_findfirst.rel', 'zero');
        Observer.Expect('after_get', 'code=zero text=zero big=zero');
        Observer.Expect('after_get.rel', 'zero');
        Observer.Verify();
    end;

    // A new row inserted through RecordRef.Insert (the pinned shape), read at once and after FindFirst.
    [Test]
    procedure New_RecordRefInsert()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        TempRef: RecordRef;
        FR: FieldRef;
    begin
        Probe.Seed();
        TempRef.Open(Database::"PB Row", true);
        FR := TempRef.Field(1);
        FR.Value := 'T1';
        TempRef.Insert();
        Probe.Obs(Observer, 'after_insert', TempRef, 0);
        TempRef.FindFirst();
        Probe.Obs(Observer, 'after_findfirst', TempRef, 0);
        Observer.Expect('after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('after_insert.rel', 'zero');
        Observer.Expect('after_findfirst', 'code=zero text=zero big=zero');
        Observer.Expect('after_findfirst.rel', 'zero');
        Observer.Verify();
    end;

    // Three new rows: each read right after its own insert, then read back with FindSet and Next, FindLast, Find('-'), Find('+').
    [Test]
    procedure New_ManyRows_ReadBack()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        I: Integer;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'insert1', RR, 0);
        Tmp."No." := 'T2';
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'insert2', RR, 0);
        Tmp."No." := 'T3';
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'insert3', RR, 0);
        Tmp.FindSet();
        I := 0;
        repeat
            I += 1;
            RR.GetTable(Tmp);
            Probe.Obs(Observer, 'findset_row' + Format(I), RR, 0);
        until Tmp.Next() = 0;
        Tmp.FindLast();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'findlast', RR, 0);
        Observer.Expect('insert1', 'code=zero text=zero big=zero');
        Observer.Expect('insert1.rel', 'zero');
        Observer.Expect('insert2', 'code=zero text=zero big=zero');
        Observer.Expect('insert2.rel', 'zero');
        Observer.Expect('insert3', 'code=zero text=zero big=zero');
        Observer.Expect('insert3.rel', 'zero');
        Observer.Expect('findset_row1', 'code=zero text=zero big=zero');
        Observer.Expect('findset_row1.rel', 'zero');
        Observer.Expect('findset_row2', 'code=zero text=zero big=zero');
        Observer.Expect('findset_row2.rel', 'zero');
        Observer.Expect('findset_row3', 'code=zero text=zero big=zero');
        Observer.Expect('findset_row3.rel', 'zero');
        Observer.Expect('findlast', 'code=zero text=zero big=zero');
        Observer.Expect('findlast.rel', 'zero');
        Observer.Verify();
    end;

    [Test]
    procedure New_ManyRows_ReadBackOther()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        I: Integer;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Tmp."No." := 'T2';
        Tmp.Insert();
        Tmp."No." := 'T3';
        Tmp.Insert();
        Tmp.Find('-');
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'find_minus', RR, 0);
        Tmp.Find('+');
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'find_plus', RR, 0);
        Tmp.FindFirst();
        I := 0;
        repeat
            I += 1;
            RR.GetTable(Tmp);
            Probe.Obs(Observer, 'findfirst_next_row' + Format(I), RR, 0);
        until Tmp.Next() = 0;
        Tmp.FindLast();
        repeat
            I += 1;
            RR.GetTable(Tmp);
            Probe.Obs(Observer, 'findlast_back_row' + Format(I), RR, 0);
        until Tmp.Next(-1) = 0;
        Observer.Expect('find_minus', 'code=zero text=zero big=zero');
        Observer.Expect('find_minus.rel', 'zero');
        Observer.Expect('find_plus', 'code=zero text=zero big=zero');
        Observer.Expect('find_plus.rel', 'zero');
        Observer.Expect('findfirst_next_row1', 'code=zero text=zero big=zero');
        Observer.Expect('findfirst_next_row1.rel', 'zero');
        Observer.Expect('findfirst_next_row2', 'code=zero text=zero big=zero');
        Observer.Expect('findfirst_next_row2.rel', 'zero');
        Observer.Expect('findfirst_next_row3', 'code=zero text=zero big=zero');
        Observer.Expect('findfirst_next_row3.rel', 'zero');
        Observer.Expect('findlast_back_row4', 'code=zero text=zero big=zero');
        Observer.Expect('findlast_back_row4.rel', 'zero');
        Observer.Expect('findlast_back_row5', 'code=zero text=zero big=zero');
        Observer.Expect('findlast_back_row5.rel', 'zero');
        Observer.Expect('findlast_back_row6', 'code=zero text=zero big=zero');
        Observer.Expect('findlast_back_row6.rel', 'zero');
        Observer.Verify();
    end;

    // A new row after Modify and after Rename, read at once and after FindFirst.
    [Test]
    procedure New_Modify_Rename()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Tmp.Name := 'changed';
        Tmp.Modify();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_modify', RR, 0);
        Tmp.FindFirst();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_modify_findfirst', RR, 0);
        Tmp.Modify();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_second_modify', RR, 0);
        Tmp.Rename('T9');
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_rename', RR, 0);
        Tmp.FindFirst();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_rename_findfirst', RR, 0);
        Observer.Expect('after_modify', 'code=zero text=zero big=zero');
        Observer.Expect('after_modify.rel', 'zero');
        Observer.Expect('after_modify_findfirst', 'code=zero text=zero big=zero');
        Observer.Expect('after_modify_findfirst.rel', 'zero');
        Observer.Expect('after_second_modify', 'code=zero text=zero big=zero');
        Observer.Expect('after_second_modify.rel', 'zero');
        Observer.Expect('after_rename', 'code=zero text=zero big=zero');
        Observer.Expect('after_rename.rel', 'zero');
        Observer.Expect('after_rename_findfirst', 'code=zero text=zero big=zero');
        Observer.Expect('after_rename_findfirst.rel', 'zero');
        Observer.Verify();
    end;

    // Modify and Rename of a new row through RecordRef.
    [Test]
    procedure New_RecordRef_Modify_Rename()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        TempRef: RecordRef;
        FR: FieldRef;
    begin
        Probe.Seed();
        TempRef.Open(Database::"PB Row", true);
        FR := TempRef.Field(1);
        FR.Value := 'T1';
        TempRef.Insert();
        FR := TempRef.Field(2);
        FR.Value := 'changed';
        TempRef.Modify();
        Probe.Obs(Observer, 'after_modify', TempRef, 0);
        TempRef.Rename('T9');
        Probe.Obs(Observer, 'after_rename', TempRef, 0);
        Observer.Expect('after_modify', 'code=zero text=zero big=zero');
        Observer.Expect('after_modify.rel', 'zero');
        Observer.Expect('after_rename', 'code=zero text=zero big=zero');
        Observer.Expect('after_rename.rel', 'zero');
        Observer.Verify();
    end;
}

codeunit 79182 "PB Field0 Transfer Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A database row copied by TransferFields, read before and after Insert and after FindFirst.
    [Test]
    procedure Transfer_Insert()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.TransferFields(Db);
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'before_insert', RR, S1);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_insert', RR, S1);
        Tmp.FindFirst();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_findfirst', RR, S1);
        Observer.Expect('before_insert', 'code=number text=number big=number');
        Observer.Expect('before_insert.rel', 'equals the database row');
        Observer.Expect('after_insert', 'code=number text=number big=number');
        Observer.Expect('after_insert.rel', 'equals the database row');
        Observer.Expect('after_findfirst', 'code=number text=number big=number');
        Observer.Expect('after_findfirst.rel', 'equals the database row');
        Observer.Verify();
    end;

    // The same through TransferFields(Db, false) with the key set by hand.
    [Test]
    procedure Transfer_NoKey_Insert()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.TransferFields(Db, false);
        Tmp."No." := 'T1';
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'before_insert', RR, S1);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_insert', RR, S1);
        Observer.Expect('before_insert', 'code=zero text=zero big=zero');
        Observer.Expect('before_insert.rel', 'zero');
        Observer.Expect('after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('after_insert.rel', 'zero');
        Observer.Verify();
    end;

    [Test]
    procedure Transfer_Insert_Modify_Rename()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Tmp.Insert();
        Tmp.Name := 'changed';
        Tmp.Modify();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_modify', RR, S1);
        Tmp.FindFirst();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_modify_findfirst', RR, S1);
        Tmp.Rename('T9');
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_rename', RR, S1);
        Tmp.FindFirst();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_rename_findfirst', RR, S1);
        Observer.Expect('after_modify', 'code=number text=number big=number');
        Observer.Expect('after_modify.rel', 'equals the database row');
        Observer.Expect('after_modify_findfirst', 'code=number text=number big=number');
        Observer.Expect('after_modify_findfirst.rel', 'equals the database row');
        Observer.Expect('after_rename', 'code=number text=number big=number');
        Observer.Expect('after_rename.rel', 'equals the database row');
        Observer.Expect('after_rename_findfirst', 'code=number text=number big=number');
        Observer.Expect('after_rename_findfirst.rel', 'equals the database row');
        Observer.Verify();
    end;

    // Insert of the transferred row, then Modify and Rename without any read between.
    [Test]
    procedure Transfer_Modify_Without_Read()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D2');
        Db.Get('D2');
        Tmp.TransferFields(Db);
        Tmp.Insert();
        Tmp.Rename('T9');
        Tmp.Name := 'changed';
        Tmp.Modify();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_rename_modify', RR, S1);
        Observer.Expect('after_rename_modify', 'code=number text=number big=number');
        Observer.Expect('after_rename_modify.rel', 'equals the database row');
        Observer.Verify();
    end;

    // Three transferred rows, read back with FindSet and Next.
    [Test]
    procedure Transfer_ManyRows_ReadBack()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        I: Integer;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.FindSet();
        repeat
            Tmp.TransferFields(Db);
            Tmp.Insert();
        until Db.Next() = 0;
        Tmp.FindSet();
        repeat
            I += 1;
            RR.GetTable(Tmp);
            Probe.Obs(Observer, 'findset_row' + Format(I), RR, S1);
        until Tmp.Next() = 0;
        Observer.Expect('findset_row1', 'code=number text=number big=number');
        Observer.Expect('findset_row1.rel', 'equals the database row');
        Observer.Expect('findset_row2', 'code=number text=number big=number');
        Observer.Expect('findset_row2.rel', 'other nonzero');
        Observer.Expect('findset_row3', 'code=number text=number big=number');
        Observer.Expect('findset_row3.rel', 'other nonzero');
        Observer.Verify();
    end;

    // Rows of both kinds in one temporary table: new rows and transferred rows, read back with FindSet and Next.
    [Test]
    procedure Mixed_ReadBack()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        I: Integer;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Tmp."No." := 'A new';
        Tmp.Insert();
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Tmp.Insert();
        Tmp."No." := 'Z new';
        Tmp.Insert();
        Tmp.FindSet();
        repeat
            I += 1;
            RR.GetTable(Tmp);
            Probe.Obs(Observer, 'findset_row' + Format(I), RR, S1);
        until Tmp.Next() = 0;
        Observer.Expect('findset_row1', 'code=zero text=zero big=zero');
        Observer.Expect('findset_row1.rel', 'zero');
        Observer.Expect('findset_row2', 'code=number text=number big=number');
        Observer.Expect('findset_row2.rel', 'equals the database row');
        Observer.Expect('findset_row3', 'code=number text=number big=number');
        Observer.Expect('findset_row3.rel', 'equals the database row');
        Observer.Verify();
    end;

    // A transferred row, then Init, Clear and Reset before the key is set and the row inserted.
    [Test]
    procedure Transfer_Init_Clear()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Tmp.Init();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_init', RR, S1);
        Tmp."No." := 'T1';
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_init_insert', RR, S1);
        Tmp.TransferFields(Db);
        Clear(Tmp);
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_clear', RR, S1);
        Tmp."No." := 'T2';
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_clear_insert', RR, S1);
        Observer.Expect('after_init', 'code=number text=number big=number');
        Observer.Expect('after_init.rel', 'equals the database row');
        Observer.Expect('after_init_insert', 'code=number text=number big=number');
        Observer.Expect('after_init_insert.rel', 'equals the database row');
        Observer.Expect('after_clear', 'code=zero text=zero big=zero');
        Observer.Expect('after_clear.rel', 'zero');
        Observer.Expect('after_clear_insert', 'code=zero text=zero big=zero');
        Observer.Expect('after_clear_insert.rel', 'zero');
        Observer.Verify();
    end;

    // TransferFields from one temporary record to another, then Insert.
    [Test]
    procedure Transfer_TempToTemp()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Src: Record "PB Row" temporary;
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
    begin
        Probe.Seed();
        Src."No." := 'S1';
        Src.Insert();
        Tmp.TransferFields(Src);
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'before_insert', RR, 0);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_insert', RR, 0);
        Observer.Expect('before_insert', 'code=zero text=zero big=zero');
        Observer.Expect('before_insert.rel', 'zero');
        Observer.Expect('after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('after_insert.rel', 'zero');
        Observer.Verify();
    end;

    // RecordRef.GetTable and SetTable round trips of a database row into a temporary record.
    [Test]
    procedure Db_GetTable_SetTable()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        RR.GetTable(Db);
        RR.SetTable(Tmp);
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'settable_before_insert', RR, S1);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'settable_after_insert', RR, S1);
        Observer.Expect('settable_before_insert', 'code=number text=number big=number');
        Observer.Expect('settable_before_insert.rel', 'equals the database row');
        Observer.Expect('settable_after_insert', 'code=number text=number big=number');
        Observer.Expect('settable_after_insert.rel', 'equals the database row');
        Observer.Verify();
    end;
}

codeunit 79183 "PB Field0 Copy Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Copy of a temporary record that did Record.Insert of a new row: plain Copy and Copy with ShareTable.
    [Test]
    procedure Copy_NewRow()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        Other: Record "PB Row" temporary;
        Shared: Record "PB Row" temporary;
        RR: RecordRef;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Other.Copy(Tmp);
        RR.GetTable(Other);
        Probe.Obs(Observer, 'plain_copy', RR, 0);
        Shared.Copy(Tmp, true);
        RR.GetTable(Shared);
        Probe.Obs(Observer, 'shared_copy', RR, 0);
        Shared.FindFirst();
        RR.GetTable(Shared);
        Probe.Obs(Observer, 'shared_copy_findfirst', RR, 0);
        Observer.Expect('plain_copy', 'code=zero text=zero big=zero');
        Observer.Expect('plain_copy.rel', 'zero');
        Observer.Expect('shared_copy', 'code=zero text=zero big=zero');
        Observer.Expect('shared_copy.rel', 'zero');
        Observer.Expect('shared_copy_findfirst', 'code=zero text=zero big=zero');
        Observer.Expect('shared_copy_findfirst.rel', 'zero');
        Observer.Verify();
    end;

    // Copy(Source, true) of a temporary record with three new rows: the copy before and after FindSet and Next.
    [Test]
    procedure Copy_Shared_ManyRows()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        Shared: Record "PB Row" temporary;
        RR: RecordRef;
        I: Integer;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Tmp."No." := 'T2';
        Tmp.Insert();
        Tmp."No." := 'T3';
        Tmp.Insert();
        Shared.Copy(Tmp, true);
        RR.GetTable(Shared);
        Probe.Obs(Observer, 'shared_copy_of_last', RR, 0);
        Shared.FindSet();
        repeat
            I += 1;
            RR.GetTable(Shared);
            Probe.Obs(Observer, 'shared_findset_row' + Format(I), RR, 0);
        until Shared.Next() = 0;
        Observer.Expect('shared_copy_of_last', 'code=zero text=zero big=zero');
        Observer.Expect('shared_copy_of_last.rel', 'zero');
        Observer.Expect('shared_findset_row1', 'code=zero text=zero big=zero');
        Observer.Expect('shared_findset_row1.rel', 'zero');
        Observer.Expect('shared_findset_row2', 'code=zero text=zero big=zero');
        Observer.Expect('shared_findset_row2.rel', 'zero');
        Observer.Expect('shared_findset_row3', 'code=zero text=zero big=zero');
        Observer.Expect('shared_findset_row3.rel', 'zero');
        Observer.Verify();
    end;

    // Copy of a record that holds a transferred (not inserted) database row, and of one that was inserted.
    [Test]
    procedure Copy_TransferredRow()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        Plain: Record "PB Row" temporary;
        Shared: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Plain.Copy(Tmp);
        RR.GetTable(Plain);
        Probe.Obs(Observer, 'plain_copy_not_inserted', RR, S1);
        Shared.Copy(Tmp, true);
        RR.GetTable(Shared);
        Probe.Obs(Observer, 'shared_copy_not_inserted', RR, S1);
        Tmp.Insert();
        Clear(Plain);
        Clear(Shared);
        Plain.Copy(Tmp);
        RR.GetTable(Plain);
        Probe.Obs(Observer, 'plain_copy_inserted', RR, S1);
        Shared.Copy(Tmp, true);
        RR.GetTable(Shared);
        Probe.Obs(Observer, 'shared_copy_inserted', RR, S1);
        Observer.Expect('plain_copy_not_inserted', 'code=number text=number big=number');
        Observer.Expect('plain_copy_not_inserted.rel', 'equals the database row');
        Observer.Expect('shared_copy_not_inserted', 'code=number text=number big=number');
        Observer.Expect('shared_copy_not_inserted.rel', 'equals the database row');
        Observer.Expect('plain_copy_inserted', 'code=number text=number big=number');
        Observer.Expect('plain_copy_inserted.rel', 'equals the database row');
        Observer.Expect('shared_copy_inserted', 'code=number text=number big=number');
        Observer.Expect('shared_copy_inserted.rel', 'equals the database row');
        Observer.Verify();
    end;

    // A database record copied into a temporary record, and a temporary record copied into a database record.
    [Test]
    procedure Copy_DbAndTemp_Mixed()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Db2: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.Copy(Db);
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'db_copied_into_temp', RR, S1);
        Tmp.Init();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Db2.Copy(Tmp);
        RR.GetTable(Db2);
        Probe.Obs(Observer, 'temp_copied_into_db_var', RR, S1);
        Observer.Expect('db_copied_into_temp', 'code=number text=number big=number');
        Observer.Expect('db_copied_into_temp.rel', 'equals the database row');
        Observer.Expect('temp_copied_into_db_var', 'code=number text=number big=number');
        Observer.Expect('temp_copied_into_db_var.rel', 'equals the database row');
        Observer.Verify();
    end;

    [TryFunction]
    local procedure TryRefCopy(var Dst: RecordRef; var Src: RecordRef; Share: Boolean)
    begin
        Dst.Copy(Src, Share);
    end;

    local procedure CopyRefCell(var Observer: Codeunit "Probe Observer"; Name: Text; Mode: Text; Share: Boolean; DbStamp: BigInteger; var Src: RecordRef)
    var
        Probe: Codeunit "PB Probe";
        Dst: RecordRef;
    begin
        case Mode of
            'open_temporary':
                Dst.Open(Database::"PB Row", true);
            'open_normal':
                Dst.Open(Database::"PB Row");
        end;
        ClearLastError();
        if not TryRefCopy(Dst, Src, Share) then begin
            Observer.Observe(Name, 'E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
            ClearLastError();
            exit;
        end;
        Probe.Obs(Observer, Name, Dst, DbStamp);
    end;

    // RecordRef.Copy(Source, ShareTable) of a RecordRef on a temporary record that holds a new row, into a target that is not opened,
    // opened temporary and opened as a normal table.
    [Test]
    procedure CopyRef_NewRow()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        Src: RecordRef;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Src.GetTable(Tmp);
        CopyRefCell(Observer, 'unopened_plain', 'unopened', false, 0, Src);
        CopyRefCell(Observer, 'unopened_shared', 'unopened', true, 0, Src);
        CopyRefCell(Observer, 'temporary_plain', 'open_temporary', false, 0, Src);
        CopyRefCell(Observer, 'temporary_shared', 'open_temporary', true, 0, Src);
        CopyRefCell(Observer, 'normal_plain', 'open_normal', false, 0, Src);
        CopyRefCell(Observer, 'normal_shared', 'open_normal', true, 0, Src);
        Observer.Expect('unopened_plain', 'E: The record is not open. | RecordNotOpened');
        Observer.Expect('unopened_shared', 'E: The record is not open. | RecordNotOpened');
        Observer.Expect('temporary_plain', 'code=zero text=zero big=zero');
        Observer.Expect('temporary_plain.rel', 'zero');
        Observer.Expect('temporary_shared', 'code=zero text=zero big=zero');
        Observer.Expect('temporary_shared.rel', 'zero');
        Observer.Expect('normal_plain', 'code=zero text=zero big=zero');
        Observer.Expect('normal_plain.rel', 'zero');
        Observer.Expect('normal_shared', 'E: The COPY function can only be used with the shareTable argument set to true if both records are temporary. | Argument');
        Observer.Verify();
    end;

    // The same with a record that holds a transferred row.
    [Test]
    procedure CopyRef_TransferredRow()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        Src: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Tmp.Insert();
        Src.GetTable(Tmp);
        CopyRefCell(Observer, 'unopened_plain', 'unopened', false, S1, Src);
        CopyRefCell(Observer, 'unopened_shared', 'unopened', true, S1, Src);
        CopyRefCell(Observer, 'temporary_plain', 'open_temporary', false, S1, Src);
        CopyRefCell(Observer, 'temporary_shared', 'open_temporary', true, S1, Src);
        CopyRefCell(Observer, 'normal_plain', 'open_normal', false, S1, Src);
        CopyRefCell(Observer, 'normal_shared', 'open_normal', true, S1, Src);
        Observer.Expect('unopened_plain', 'E: The record is not open. | RecordNotOpened');
        Observer.Expect('unopened_shared', 'E: The record is not open. | RecordNotOpened');
        Observer.Expect('temporary_plain', 'code=number text=number big=number');
        Observer.Expect('temporary_plain.rel', 'equals the database row');
        Observer.Expect('temporary_shared', 'code=number text=number big=number');
        Observer.Expect('temporary_shared.rel', 'equals the database row');
        Observer.Expect('normal_plain', 'code=number text=number big=number');
        Observer.Expect('normal_plain.rel', 'equals the database row');
        Observer.Expect('normal_shared', 'E: The COPY function can only be used with the shareTable argument set to true if both records are temporary. | Argument');
        Observer.Verify();
    end;

    // Copy of a temporary record of a table with an SQLTimestamp field.
    [Test]
    procedure Copy_StampTable()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Stamp Row";
        Tmp: Record "PB Stamp Row" temporary;
        Plain: Record "PB Stamp Row" temporary;
        Shared: Record "PB Stamp Row" temporary;
        RR: RecordRef;
    begin
        Probe.SeedStamp();
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'transfer_insert', RR, 0);
        Plain.Copy(Tmp);
        RR.GetTable(Plain);
        Probe.Obs(Observer, 'plain_copy', RR, 0);
        Shared.Copy(Tmp, true);
        RR.GetTable(Shared);
        Probe.Obs(Observer, 'shared_copy', RR, 0);
        Observer.Expect('transfer_insert', 'code=number text=number big=number');
        Observer.Expect('transfer_insert.rel', 'other nonzero');
        Observer.Expect('plain_copy', 'code=number text=number big=number');
        Observer.Expect('plain_copy.rel', 'other nonzero');
        Observer.Expect('shared_copy', 'code=number text=number big=number');
        Observer.Expect('shared_copy.rel', 'other nonzero');
        Observer.Verify();
    end;
}

codeunit 79184 "PB Field0 Param Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A temporary record passed by var, by value and as a RecordRef parameter after each way a row gets into it.
    [Test]
    procedure Param_NewRow()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Probe.ReadVar(Observer, 'var_after_insert', Tmp, 0);
        Probe.ReadValue(Observer, 'value_after_insert', Tmp, 0);
        RR.GetTable(Tmp);
        Probe.ReadRef(Observer, 'ref_after_insert', RR, 0);
        Tmp.FindFirst();
        Probe.ReadVar(Observer, 'var_after_findfirst', Tmp, 0);
        Probe.ReadValue(Observer, 'value_after_findfirst', Tmp, 0);
        Observer.Expect('var_after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('var_after_insert.rel', 'zero');
        Observer.Expect('value_after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('value_after_insert.rel', 'zero');
        Observer.Expect('ref_after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('ref_after_insert.rel', 'zero');
        Observer.Expect('var_after_findfirst', 'code=zero text=zero big=zero');
        Observer.Expect('var_after_findfirst.rel', 'zero');
        Observer.Expect('value_after_findfirst', 'code=zero text=zero big=zero');
        Observer.Expect('value_after_findfirst.rel', 'zero');
        Observer.Verify();
    end;

    [Test]
    procedure Param_TransferredRow()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Row";
        Tmp: Record "PB Row" temporary;
        RR: RecordRef;
        S1: BigInteger;
    begin
        Probe.Seed();
        S1 := Probe.DbStampOf('D1');
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Probe.ReadVar(Observer, 'var_before_insert', Tmp, S1);
        Probe.ReadValue(Observer, 'value_before_insert', Tmp, S1);
        Tmp.Insert();
        Probe.ReadVar(Observer, 'var_after_insert', Tmp, S1);
        Probe.ReadValue(Observer, 'value_after_insert', Tmp, S1);
        RR.GetTable(Tmp);
        Probe.ReadRef(Observer, 'ref_after_insert', RR, S1);
        Observer.Expect('var_before_insert', 'code=number text=number big=number');
        Observer.Expect('var_before_insert.rel', 'equals the database row');
        Observer.Expect('value_before_insert', 'code=number text=number big=number');
        Observer.Expect('value_before_insert.rel', 'equals the database row');
        Observer.Expect('var_after_insert', 'code=number text=number big=number');
        Observer.Expect('var_after_insert.rel', 'equals the database row');
        Observer.Expect('value_after_insert', 'code=number text=number big=number');
        Observer.Expect('value_after_insert.rel', 'equals the database row');
        Observer.Expect('ref_after_insert', 'code=number text=number big=number');
        Observer.Expect('ref_after_insert.rel', 'equals the database row');
        Observer.Verify();
    end;

    // The passed record read after FindSet and Next, three rows.
    [Test]
    procedure Param_FindSetNext()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Tmp: Record "PB Row" temporary;
        I: Integer;
    begin
        Probe.Seed();
        Tmp."No." := 'T1';
        Tmp.Insert();
        Tmp."No." := 'T2';
        Tmp.Insert();
        Tmp."No." := 'T3';
        Tmp.Insert();
        Tmp.FindSet();
        repeat
            I += 1;
            Probe.ReadVar(Observer, 'var_row' + Format(I), Tmp, 0);
            Probe.ReadValue(Observer, 'value_row' + Format(I), Tmp, 0);
        until Tmp.Next() = 0;
        Observer.Expect('var_row1', 'code=zero text=zero big=zero');
        Observer.Expect('var_row1.rel', 'zero');
        Observer.Expect('value_row1', 'code=zero text=zero big=zero');
        Observer.Expect('value_row1.rel', 'zero');
        Observer.Expect('var_row2', 'code=zero text=zero big=zero');
        Observer.Expect('var_row2.rel', 'zero');
        Observer.Expect('value_row2', 'code=zero text=zero big=zero');
        Observer.Expect('value_row2.rel', 'zero');
        Observer.Expect('var_row3', 'code=zero text=zero big=zero');
        Observer.Expect('var_row3.rel', 'zero');
        Observer.Expect('value_row3', 'code=zero text=zero big=zero');
        Observer.Expect('value_row3.rel', 'zero');
        Observer.Verify();
    end;

    // The same chain through two levels of var parameters.
    [Test]
    procedure Param_TwoLevels()
    var
        Observer: Codeunit "Probe Observer";
        Tmp: Record "PB Row" temporary;
    begin
        Tmp."No." := 'T1';
        Tmp.Insert();
        Outer(Observer, Tmp);
        Observer.Expect('two_levels', 'code=zero text=zero big=zero');
        Observer.Expect('two_levels.rel', 'zero');
        Observer.Verify();
    end;

    local procedure Outer(var Observer: Codeunit "Probe Observer"; var R: Record "PB Row" temporary)
    var
        Probe: Codeunit "PB Probe";
    begin
        Probe.ReadVar(Observer, 'two_levels', R, 0);
    end;

    // Table with an SQLTimestamp field: a temporary record passed by var and by value.
    [Test]
    procedure Param_StampTable()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Stamp Row";
        Tmp: Record "PB Stamp Row" temporary;
        RR: RecordRef;
    begin
        Probe.SeedStamp();
        Db.Get('D1');
        Tmp.TransferFields(Db);
        Tmp.Insert();
        Probe.ReadStampVar(Observer, 'var_transfer_insert', Tmp, 0);
        Tmp.Init();
        Tmp."No." := 'N1';
        Tmp.Insert();
        Probe.ReadStampVar(Observer, 'var_new_insert', Tmp, 0);
        Tmp.FindFirst();
        RR.GetTable(Tmp);
        Probe.ReadRef(Observer, 'ref_findfirst', RR, 0);
        Observer.Expect('var_transfer_insert', 'code=number text=number big=number');
        Observer.Expect('var_transfer_insert.rel', 'other nonzero');
        Observer.Expect('var_new_insert', 'code=number text=number big=number');
        Observer.Expect('var_new_insert.rel', 'other nonzero');
        Observer.Expect('ref_findfirst', 'code=number text=number big=number');
        Observer.Expect('ref_findfirst.rel', 'other nonzero');
        Observer.Verify();
    end;

    [Test]
    procedure StampTable_NewTransfer()
    var
        Observer: Codeunit "Probe Observer";
        Probe: Codeunit "PB Probe";
        Db: Record "PB Stamp Row";
        Tmp: Record "PB Stamp Row" temporary;
        RR: RecordRef;
        I: Integer;
    begin
        Probe.SeedStamp();
        Tmp."No." := 'N1';
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'new_before_insert', RR, 0);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'new_after_insert', RR, 0);
        Db.Get('D2');
        Tmp.TransferFields(Db);
        Tmp.Insert();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'transfer_after_insert', RR, 0);
        Tmp.FindSet();
        repeat
            I += 1;
            RR.GetTable(Tmp);
            Probe.Obs(Observer, 'findset_row' + Format(I), RR, 0);
        until Tmp.Next() = 0;
        Tmp.Name := 'changed';
        Tmp.Modify();
        RR.GetTable(Tmp);
        Probe.Obs(Observer, 'after_modify', RR, 0);
        Observer.Expect('new_before_insert', 'code=zero text=zero big=zero');
        Observer.Expect('new_before_insert.rel', 'zero');
        Observer.Expect('new_after_insert', 'code=zero text=zero big=zero');
        Observer.Expect('new_after_insert.rel', 'zero');
        Observer.Expect('transfer_after_insert', 'code=number text=number big=number');
        Observer.Expect('transfer_after_insert.rel', 'other nonzero');
        Observer.Expect('findset_row1', 'code=number text=number big=number');
        Observer.Expect('findset_row1.rel', 'other nonzero');
        Observer.Expect('findset_row2', 'code=zero text=zero big=zero');
        Observer.Expect('findset_row2.rel', 'zero');
        Observer.Expect('after_modify', 'code=zero text=zero big=zero');
        Observer.Expect('after_modify.rel', 'zero');
        Observer.Verify();
    end;
}
