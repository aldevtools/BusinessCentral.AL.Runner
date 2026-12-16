// Neighbor app (al-runner PR 10804, review round 7): every reader inside the write of a temporary record reads the one version
// the temporary table stores. Readers: Rec in a table extension's OnAfterInsert, OnAfterModify and OnAfterRename trigger and in
// the OnAfter subscribers, a reload of the row through a second buffer that shares the temporary table (Copy(Rec, true), Get),
// FieldError of the Record and of a FieldRef, and a database row of the same table read while the temporary write runs.
// Tags against a reference version: `0` zero, `same` equal, `up` above, `down` below.
// Measured on a local BC (27.5, 28.5 and 29.0, standalone app, 2026-12-16): the expected texts below are what BC logged.
table 50170 "RV7 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 50171 "RV7 Row Ext" extends "RV7 Row"
{
    trigger OnAfterInsert()
    var
        Log: Codeunit "RV7 Log";
    begin
        Log.Read('x-ins', Rec);
    end;

    trigger OnAfterModify()
    var
        Log: Codeunit "RV7 Log";
    begin
        Log.Read('x-mod', Rec);
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "RV7 Log";
    begin
        Log.Read('x-ren', Rec);
    end;
}

codeunit 50172 "RV7 Log"
{
    SingleInstance = true;

    var
        Line: Text;
        Ref: BigInteger;
        DbRef: BigInteger;
        Mode: Integer;

    /// Mode 1: Rec and the reload. Mode 2: the FieldError texts. Mode 3: the database row with id 900.
    procedure Start(NewMode: Integer; Reference: BigInteger; DbReference: BigInteger)
    begin
        Line := '';
        Mode := NewMode;
        Ref := Reference;
        DbRef := DbReference;
    end;

    procedure Take(): Text
    var
        Out: Text;
    begin
        Out := Line;
        Line := '';
        Mode := 0;
        exit(Out);
    end;

    local procedure Tag(Version: BigInteger; Reference: BigInteger): Text
    begin
        if Version = 0 then
            exit('0');
        if Version = Reference then
            exit('same');
        if Version > Reference then
            exit('up');
        exit('down');
    end;

    local procedure Reloaded(var Rec: Record "RV7 Row"): BigInteger
    var
        Shared: Record "RV7 Row" temporary;
        Db: Record "RV7 Row";
    begin
        if Rec.IsTemporary() then begin
            Shared.Copy(Rec, true);
            Shared.Get(Rec.Id);
            exit(Shared.SystemRowVersion);
        end;
        Db.Get(Rec.Id);
        exit(Db.SystemRowVersion);
    end;

    [TryFunction]
    local procedure TryFieldError(var Rec: Record "RV7 Row")
    begin
        Rec.FieldError(SystemRowVersion);
    end;

    [TryFunction]
    local procedure TryRefFieldError(var Rec: Record "RV7 Row")
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Rec);
        RecRef.Field(Rec.FieldNo(SystemRowVersion)).FieldError();
    end;

    local procedure ErrorText(var Rec: Record "RV7 Row"): Text
    var
        Text: Text;
    begin
        Text := GetLastErrorText();
        if Rec.SystemRowVersion <> 0 then
            Text := Text.Replace(Format(Rec.SystemRowVersion), '<' + Tag(Rec.SystemRowVersion, Ref) + '>');
        exit(Text);
    end;

    procedure Read(What: Text; var Rec: Record "RV7 Row")
    var
        Db: Record "RV7 Row";
    begin
        case Mode of
            1:
                Line += ' ' + What + '=' + Tag(Rec.SystemRowVersion, Ref) + '/' + Tag(Reloaded(Rec), Ref);
            2:
                begin
                    if not TryFieldError(Rec) then
                        Line += ' ' + What + '=[' + ErrorText(Rec) + ']';
                    if not TryRefFieldError(Rec) then
                        Line += '[' + ErrorText(Rec) + ']';
                end;
            3:
                begin
                    Db.Get(900);
                    Line += ' ' + What + '=' + Tag(Db.SystemRowVersion, DbRef);
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RV7 Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "RV7 Row"; RunTrigger: Boolean)
    begin
        Read('s-ins', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RV7 Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "RV7 Row"; var xRec: Record "RV7 Row"; RunTrigger: Boolean)
    begin
        Read('s-mod', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RV7 Row", 'OnAfterRenameEvent', '', false, false)]
    local procedure AfterRename(var Rec: Record "RV7 Row"; var xRec: Record "RV7 Row"; RunTrigger: Boolean)
    begin
        Read('s-ren', Rec);
    end;
}

codeunit 50173 "RV7 Stored Version Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RV7 Log";

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure Ops(var Rec: Record "RV7 Row"; RunTrigger: Boolean)
    begin
        Rec.Insert(RunTrigger);
        Rec.Name := 'm';
        Rec.Modify(RunTrigger);
        Rec.Rename(Rec.Id + 1000);
    end;

    local procedure MakeDb(Id: Integer; var Db: Record "RV7 Row"): BigInteger
    begin
        Db.DeleteAll();
        Db.Id := Id;
        Db.Insert();
        Db.Get(Id);
        exit(Db.SystemRowVersion);
    end;

    local procedure Transferred(var Tmp: Record "RV7 Row" temporary): BigInteger
    var
        Db: Record "RV7 Row";
        Version: BigInteger;
    begin
        Version := MakeDb(50, Db);
        Tmp.TransferFields(Db, true);
        Tmp.Id := 51;
        exit(Version);
    end;

    [Test]
    procedure Persistent_Reads()
    var
        Db: Record "RV7 Row";
    begin
        Db.DeleteAll();
        Db.Id := 1;
        Log.Start(1, 0, 0);
        Ops(Db, true);
        Check(' x-ins=up/up s-ins=up/up x-mod=up/up s-mod=up/up x-ren=up/up s-ren=up/up');
    end;

    [Test]
    procedure TempNew_Reads()
    var
        Tmp: Record "RV7 Row" temporary;
    begin
        Tmp.Id := 1;
        Log.Start(1, 0, 0);
        Ops(Tmp, true);
        Check(' x-ins=0/0 s-ins=0/0 x-mod=0/0 s-mod=0/0 x-ren=0/0 s-ren=0/0');
    end;

    [Test]
    procedure TempNew_Reads_NoRunTrigger()
    var
        Tmp: Record "RV7 Row" temporary;
    begin
        Tmp.Id := 1;
        Log.Start(1, 0, 0);
        Ops(Tmp, false);
        Check(' s-ins=0/0 s-mod=0/0 x-ren=0/0 s-ren=0/0');
    end;

    [Test]
    procedure TempTransferred_Reads()
    var
        Tmp: Record "RV7 Row" temporary;
    begin
        Log.Start(1, Transferred(Tmp), 0);
        Ops(Tmp, true);
        Check(' x-ins=same/same s-ins=same/same x-mod=same/same s-mod=same/same x-ren=same/same s-ren=same/same');
    end;

    [Test]
    procedure TempTransferred_Reads_NoRunTrigger()
    var
        Tmp: Record "RV7 Row" temporary;
    begin
        Log.Start(1, Transferred(Tmp), 0);
        Ops(Tmp, false);
        Check(' s-ins=same/same s-mod=same/same x-ren=same/same s-ren=same/same');
    end;

    [Test]
    procedure TempNew_FieldError()
    var
        Tmp: Record "RV7 Row" temporary;
    begin
        Tmp.Id := 1;
        Log.Start(2, 0, 0);
        Tmp.Insert(true);
        Check(' x-ins=[timestamp must not be 0 in RV7 Row Id=''1''.][timestamp must not be 0 in RV7 Row Id=''1''.] s-ins=[timestamp must not be 0 in RV7 Row Id=''1''.][timestamp must not be 0 in RV7 Row Id=''1''.]');
    end;

    [Test]
    procedure TempTransferred_FieldError()
    var
        Tmp: Record "RV7 Row" temporary;
    begin
        Log.Start(2, Transferred(Tmp), 0);
        Tmp.Insert(true);
        Check(' x-ins=[timestamp must not be <same> in RV7 Row Id=''51''.][timestamp must not be <same> in RV7 Row Id=''51''.] s-ins=[timestamp must not be <same> in RV7 Row Id=''51''.][timestamp must not be <same> in RV7 Row Id=''51''.]');
    end;

    [Test]
    procedure Persistent_FieldError()
    var
        Db: Record "RV7 Row";
    begin
        Db.DeleteAll();
        Db.Id := 1;
        Log.Start(2, 0, 0);
        Db.Insert(true);
        // BC: Record.FieldError in the extension's OnAfterInsert of a database row prints the largest BigInteger, the FieldRef
        // and the subscriber print the new version. The runner prints the new version there (main and head): a known gap.
        Check(' x-ins=[timestamp must not be 9223372036854775807 in RV7 Row Id=''1''.][timestamp must not be <up> in RV7 Row Id=''1''.] s-ins=[timestamp must not be <up> in RV7 Row Id=''1''.][timestamp must not be <up> in RV7 Row Id=''1''.]');
    end;

    [Test]
    procedure TempWrite_ReadsDatabaseRow()
    var
        Db: Record "RV7 Row";
        Tmp: Record "RV7 Row" temporary;
        DbVersion: BigInteger;
    begin
        DbVersion := MakeDb(900, Db);
        Tmp.Id := 1;
        Log.Start(3, 0, DbVersion);
        Ops(Tmp, true);
        Check(' x-ins=same s-ins=same x-mod=same s-mod=same x-ren=same s-ren=same');
    end;

    [Test]
    procedure TempWrite_BulkModify_ReadsDatabaseRow()
    var
        Db: Record "RV7 Row";
        Tmp: Record "RV7 Row" temporary;
        DbVersion: BigInteger;
    begin
        DbVersion := MakeDb(900, Db);
        Tmp.Id := 1;
        Tmp.Insert();
        Tmp.Id := 2;
        Tmp.Insert();
        Log.Start(3, 0, DbVersion);
        Tmp.ModifyAll(Name, 'b', true);
        Check(' x-mod=same s-mod=same x-mod=same s-mod=same');
    end;

    [Test]
    procedure TempNew_BulkModify_Reads()
    var
        Tmp: Record "RV7 Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Tmp.Id := 2;
        Tmp.Insert();
        Log.Start(1, 0, 0);
        Tmp.ModifyAll(Name, 'b', true);
        Check(' x-mod=0/0 s-mod=0/0 x-mod=0/0 s-mod=0/0');
    end;
}
