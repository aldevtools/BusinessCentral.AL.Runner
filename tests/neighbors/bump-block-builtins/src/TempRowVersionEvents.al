// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-systemrowversion-method
// Scope: in-scope
// local object: ids 79192 to 79195 are free in the whole tree (check-object-ids).
// Probe (al-runner PR 10804, follow-up of TempRowVersionCopies.al): what Rec.SystemRowVersion holds inside the write of a temporary
//   record, as the table trigger and an OnAfterInsertEvent / OnAfterModifyEvent subscriber read it, and what the caller reads after
//   the write returns. Kinds: `0` is zero, `P` is above zero. A fresh row reads 0 in the table trigger, in the subscriber and in
//   the caller; a row filled by TransferFields from a database row keeps that row's version in all three (same-as-db). A persistent
//   control reads 0 in the trigger (before the write) and above zero in the subscriber and in the caller. ModifyAll on a temporary
//   table runs the trigger and the subscriber once per row, with 0, and the rows read back show the changed field and version 0.
//   Measured with a standalone app on local BC 28.5 (Linux, W1, en-US session) on 2026-12-15.
// BC versions: 27, 28, 29 by CI
table 79192 "PB Version Plain"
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

    trigger OnInsert()
    var
        Subs: Codeunit "PB Version Subs";
    begin
        Subs.Log('trg-ins', Rec.SystemRowVersion, Rec.IsTemporary());
    end;

    trigger OnModify()
    var
        Subs: Codeunit "PB Version Subs";
    begin
        Subs.Log('trg-mod', Rec.SystemRowVersion, Rec.IsTemporary());
    end;
}

table 79193 "PB Version Stamp"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Ts; BigInteger) { SQLTimestamp = true; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 79194 "PB Version Subs"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Log(What: Text; Version: BigInteger; Temp: Boolean)
    begin
        Lines += What + ':' + Format(Temp) + ':' + Kind(Version) + ' ';
    end;

    procedure Kind(Version: BigInteger): Text
    begin
        if Version = 0 then
            exit('0');
        exit('P');
    end;

    procedure Take(): Text
    var
        Taken: Text;
    begin
        Taken := Lines;
        Lines := '';
        exit(Taken);
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB Version Plain", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "PB Version Plain"; RunTrigger: Boolean)
    begin
        Log('after-ins', Rec.SystemRowVersion, Rec.IsTemporary());
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB Version Plain", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModify(var Rec: Record "PB Version Plain"; var xRec: Record "PB Version Plain"; RunTrigger: Boolean)
    begin
        Log('after-mod', Rec.SystemRowVersion, Rec.IsTemporary());
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB Version Stamp", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertStamp(var Rec: Record "PB Version Stamp"; RunTrigger: Boolean)
    begin
        Log('stamp-after-ins', Rec.SystemRowVersion, Rec.IsTemporary());
    end;
}

table 79196 "PB Version Quiet"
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

codeunit 79197 "PB Version Quiet Subs"
{
    SingleInstance = true;

    var
        Mode: Integer;
        Seen: BigInteger;

    procedure Run(M: Integer): BigInteger
    var
        Tmp: Record "PB Version Quiet" temporary;
    begin
        Mode := M;
        Seen := -1;
        Tmp.Id := 1;
        Tmp.Insert(true);
        exit(Seen);
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB Version Quiet", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "PB Version Quiet"; RunTrigger: Boolean)
    var
        Other: Record "PB Version Quiet";
        Ref: RecordRef;
    begin
        case Mode of
            0:
                Seen := StrLen(Rec.Name);
            1:
                Seen := Rec.SystemRowVersion;
            2:
                begin
                    Other := Rec;
                    Seen := Other.SystemRowVersion;
                end;
            3:
                begin
                    Ref.GetTable(Rec);
                    Seen := Ref.Field(Rec.FieldNo(SystemRowVersion)).Value;
                end;
        end;
    end;
}

codeunit 79195 "PB Version Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seen(Name: Text; Rec: Record "PB Version Plain"): Text
    var
        Subs: Codeunit "PB Version Subs";
    begin
        exit(Name + ' => ' + Subs.Take() + 'caller:' + Subs.Kind(Rec.SystemRowVersion));
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    [Test]
    procedure Persistent_Control()
    var
        Db: Record "PB Version Plain";
        Subs: Codeunit "PB Version Subs";
    begin
        Db.DeleteAll();
        Subs.Take();
        Db.Id := 1;
        Db.Insert(true);
        Check(Seen('persistent-insert(true)', Db), 'persistent-insert(true) => trg-ins:No:0 after-ins:No:P caller:P');
        Db.Name := 'x';
        Db.Modify(true);
        Check(Seen('persistent-modify(true)', Db), 'persistent-modify(true) => trg-mod:No:P after-mod:No:P caller:P');
        Db.Id := 2;
        Db.Insert(false);
        Check(Seen('persistent-insert(false)', Db), 'persistent-insert(false) => after-ins:No:P caller:P');
    end;

    [Test]
    procedure TempFresh_InsertAndModify()
    var
        Tmp: Record "PB Version Plain" temporary;
        Subs: Codeunit "PB Version Subs";
    begin
        Subs.Take();
        Tmp.Id := 1;
        Tmp.Insert(true);
        Check(Seen('temp-fresh-insert(true)', Tmp), 'temp-fresh-insert(true) => trg-ins:Yes:0 after-ins:Yes:0 caller:0');
        Tmp.Name := 'x';
        Tmp.Modify(true);
        Check(Seen('temp-fresh-modify(true)', Tmp), 'temp-fresh-modify(true) => trg-mod:Yes:0 after-mod:Yes:0 caller:0');
        Tmp.Id := 2;
        Tmp.Insert(false);
        Check(Seen('temp-fresh-insert(false)', Tmp), 'temp-fresh-insert(false) => after-ins:Yes:0 caller:0');
        Tmp.Id := 3;
        Tmp.Insert();
        Check(Seen('temp-fresh-insert()', Tmp), 'temp-fresh-insert() => after-ins:Yes:0 caller:0');
    end;

    [Test]
    procedure TempTransferred_InsertAndModify()
    var
        Db: Record "PB Version Plain";
        Tmp: Record "PB Version Plain" temporary;
        Subs: Codeunit "PB Version Subs";
        DbVersion: BigInteger;
    begin
        Db.DeleteAll();
        Db.Id := 1;
        Db.Insert(true);
        Db.Get(1);
        DbVersion := Db.SystemRowVersion;
        Subs.Take();
        Tmp.TransferFields(Db, true);
        Check('transferred-before-insert:' + Subs.Kind(Tmp.SystemRowVersion) + ' same-as-db:' + Format(Tmp.SystemRowVersion = DbVersion), 'transferred-before-insert:P same-as-db:Yes');
        Tmp.Id := 10;
        Tmp.Insert(true);
        Check(Seen('temp-transferred-insert(true)', Tmp) + ' same-as-db:' + Format(Tmp.SystemRowVersion = DbVersion), 'temp-transferred-insert(true) => trg-ins:Yes:P after-ins:Yes:P caller:P same-as-db:Yes');
        Tmp.Name := 'y';
        Tmp.Modify(true);
        Check(Seen('temp-transferred-modify(true)', Tmp) + ' same-as-db:' + Format(Tmp.SystemRowVersion = DbVersion), 'temp-transferred-modify(true) => trg-mod:Yes:P after-mod:Yes:P caller:P same-as-db:Yes');
    end;

    [Test]
    procedure TempModifyAll_ReloadedRows()
    var
        Tmp: Record "PB Version Plain" temporary;
        Again: Record "PB Version Plain" temporary;
        Subs: Codeunit "PB Version Subs";
    begin
        Tmp.Id := 1;
        Tmp.Insert(true);
        Tmp.Id := 2;
        Tmp.Insert(true);
        Subs.Take();
        Tmp.ModifyAll(Name, 'm', true);
        Check(Subs.Take(), 'trg-mod:Yes:0 after-mod:Yes:0 trg-mod:Yes:0 after-mod:Yes:0 ');
        Again.Copy(Tmp, true);
        Again.Get(1);
        Check('reload: name=' + Again.Name + ' version:' + Subs.Kind(Again.SystemRowVersion), 'reload: name=m version:0');
        Tmp.Get(2);
        Check('reload-orig: name=' + Tmp.Name + ' version:' + Subs.Kind(Tmp.SystemRowVersion), 'reload-orig: name=m version:0');
        Tmp.Id := 3;
        Tmp.Insert(true);
        Check(Seen('insert-after-modifyall', Tmp), 'insert-after-modifyall => trg-ins:Yes:0 after-ins:Yes:0 caller:0');
    end;

    [Test]
    procedure TempStampTable_Insert()
    var
        Stamp: Record "PB Version Stamp" temporary;
        Subs: Codeunit "PB Version Subs";
    begin
        Subs.Take();
        Stamp.Id := 1;
        Stamp.Insert(true);
        Check(Subs.Take() + 'caller:' + Subs.Kind(Stamp.SystemRowVersion) + ' ts:' + Subs.Kind(Stamp.Ts), 'stamp-after-ins:Yes:0 caller:0 ts:0');
    end;

    [Test]
    procedure Quiet_SubscriberReadsNoVersion()
    var
        Quiet: Codeunit "PB Version Quiet Subs";
    begin
        Check(Format(Quiet.Run(0)), '0');
    end;

    [Test]
    procedure Quiet_SubscriberReadsRecVersion()
    var
        Quiet: Codeunit "PB Version Quiet Subs";
    begin
        Check(Format(Quiet.Run(1)), '0');
    end;

    [Test]
    procedure Quiet_SubscriberReadsCopyVersion()
    var
        Quiet: Codeunit "PB Version Quiet Subs";
    begin
        Check(Format(Quiet.Run(2)), '0');
    end;

    [Test]
    procedure Quiet_SubscriberReadsFieldRefVersion()
    var
        Quiet: Codeunit "PB Version Quiet Subs";
    begin
        Check(Format(Quiet.Run(3)), '0');
    end;
}
