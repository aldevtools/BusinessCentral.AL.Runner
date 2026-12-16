//! A temporary record never stamps its row version, so the table holds one value and every reader inside the write reads it:
//! the subscriber's Rec, the table extension's After trigger, a reload through a shared buffer, FieldRef, TestField and
//! FieldError. No reader is marked, and a read of a database row's version during a temporary write is clean too.
//! The corpus pins the rule (`Session::temp_never_stamps`); these tests keep the readers on the one stored value.

use super::record_copy_reports::run;

const SRC: &str = r##"
table 50300 "TRV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50304 "TRV Ext" extends "TRV Row"
{
    trigger OnAfterInsert()
    var
        Subs: Codeunit "TRV Subs";
    begin
        Subs.ExtRead(Rec);
    end;

    trigger OnAfterModify()
    var
        Subs: Codeunit "TRV Subs";
    begin
        Subs.ExtRead(Rec);
    end;

    trigger OnAfterRename()
    var
        Subs: Codeunit "TRV Subs";
    begin
        Subs.ExtRead(Rec);
    end;
}

codeunit 50301 "TRV Subs"
{
    SingleInstance = true;
    var
        Seen: BigInteger;
        ExtSeen: BigInteger;
        ExtReloaded: BigInteger;
        SeenText: Text;
        Mode: Integer;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
        Seen := -1;
        ExtSeen := -1;
        ExtReloaded := -1;
        SeenText := '';
    end;

    procedure ExtRead(var R: Record "TRV Row")
    var
        Shared: Record "TRV Row" temporary;
    begin
        if Mode <> 4 then
            exit;
        ExtSeen := R.SystemRowVersion;
        Shared.Copy(R, true);
        Shared.Get(R.Id);
        ExtReloaded := Shared.SystemRowVersion;
    end;

    procedure ExtLastSeen(): BigInteger begin exit(ExtSeen); end;
    procedure ExtLastReloaded(): BigInteger begin exit(ExtReloaded); end;
    procedure LastSeen(): BigInteger begin exit(Seen); end;
    procedure LastText(): Text begin exit(SeenText); end;

    [TryFunction]
    local procedure TryFieldError(var R: Record "TRV Row")
    begin
        R.FieldError(SystemRowVersion);
    end;

    [TryFunction]
    local procedure TryRefFieldError(var R: Record "TRV Row")
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(R);
        Ref.Field(R.FieldNo(SystemRowVersion)).FieldError();
    end;

    [EventSubscriber(ObjectType::Table, Database::"TRV Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "TRV Row"; RunTrigger: Boolean)
    var
        Other: Record "TRV Row";
        Shared: Record "TRV Row" temporary;
        Ref: RecordRef;
    begin
        if not Rec.IsTemporary() then
            exit;
        case Mode of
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
            5:
                Rec.TestField(SystemRowVersion, 0);
            6:
                begin
                    Ref.GetTable(Rec);
                    Ref.Field(Rec.FieldNo(SystemRowVersion)).TestField(0);
                end;
            9:
                begin
                    Other.Get(100);
                    Seen := Other.SystemRowVersion;
                end;
            10:
                begin
                    Shared.Copy(Rec, true);
                    Shared.Get(Rec.Id);
                    Seen := Shared.SystemRowVersion;
                end;
            11:
                if not TryFieldError(Rec) then
                    SeenText := GetLastErrorText();
            12:
                if not TryRefFieldError(Rec) then
                    SeenText := GetLastErrorText();
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"TRV Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModify(var Rec: Record "TRV Row"; var xRec: Record "TRV Row"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() and (Mode = 7) then
            Seen := Rec.SystemRowVersion;
    end;

    [EventSubscriber(ObjectType::Table, Database::"TRV Row", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnAfterRename(var Rec: Record "TRV Row"; var xRec: Record "TRV Row"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() and (Mode = 8) then
            Seen := Rec.SystemRowVersion;
    end;
}

codeunit 50302 "TRV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Subs: Codeunit "TRV Subs";

    local procedure Expect(Got: BigInteger; Want: BigInteger)
    begin
        if Got <> Want then
            Error('version %1, expected %2', Got, Want);
    end;

    local procedure InsertTemp(Mode: Integer)
    var
        Tmp: Record "TRV Row" temporary;
    begin
        Subs.SetMode(Mode);
        Tmp.Id := 1;
        Tmp.Insert(true);
    end;

    local procedure MakeDb(Id: Integer): BigInteger
    var
        Db: Record "TRV Row";
    begin
        Subs.SetMode(0);
        Db.Id := Id;
        Db.Insert();
        if Db.SystemRowVersion = 0 then
            Error('the database row has no version');
        exit(Db.SystemRowVersion);
    end;

    [Test]
    procedure Subscriber_ReadsVersion() begin InsertTemp(1); Expect(Subs.LastSeen(), 0); end;

    [Test]
    procedure Subscriber_ReadsVersionOfCopy() begin InsertTemp(2); Expect(Subs.LastSeen(), 0); end;

    [Test]
    procedure Subscriber_ReadsVersionThroughFieldRef() begin InsertTemp(3); Expect(Subs.LastSeen(), 0); end;

    [Test]
    procedure Subscriber_TestFieldOfVersion() begin InsertTemp(5); end;

    [Test]
    procedure Subscriber_FieldRefTestFieldOfVersion() begin InsertTemp(6); end;

    [Test]
    procedure Subscriber_ReloadThroughSharedBuffer() begin InsertTemp(10); Expect(Subs.LastSeen(), 0); end;

    [Test]
    procedure Subscriber_ReadsDatabaseRowOfTheTable()
    var
        DbV: BigInteger;
    begin
        DbV := MakeDb(100);
        InsertTemp(9);
        Expect(Subs.LastSeen(), DbV);
    end;

    [Test]
    procedure Subscriber_FieldErrorOfVersion()
    var
        Tmp: Record "TRV Row" temporary;
        After: Text;
    begin
        InsertTemp(11);
        Tmp.Id := 1;
        asserterror Tmp.FieldError(SystemRowVersion);
        After := GetLastErrorText();
        if Subs.LastText() <> After then
            Error('in the write: %1, after it: %2', Subs.LastText(), After);
        InsertTemp(12);
        if Subs.LastText() <> After then
            Error('FieldRef in the write: %1, after it: %2', Subs.LastText(), After);
    end;

    [Test]
    procedure Subscriber_ModifyAndRename()
    var
        Tmp: Record "TRV Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Subs.SetMode(7);
        Tmp.Name := 'm';
        Tmp.Modify(true);
        Expect(Subs.LastSeen(), 0);
        Subs.SetMode(8);
        Tmp.Rename(2);
        Expect(Subs.LastSeen(), 0);
    end;

    [Test]
    procedure ExtensionAfterTriggers_New()
    var
        Tmp: Record "TRV Row" temporary;
    begin
        Subs.SetMode(4);
        Tmp.Id := 1;
        Tmp.Insert(true);
        Expect(Subs.ExtLastSeen(), 0);
        Expect(Subs.ExtLastReloaded(), 0);
        Subs.SetMode(4);
        Tmp.Name := 'm';
        Tmp.Modify(true);
        Expect(Subs.ExtLastSeen(), 0);
        Expect(Subs.ExtLastReloaded(), 0);
        Subs.SetMode(4);
        Tmp.Rename(2);
        Expect(Subs.ExtLastSeen(), 0);
        Expect(Subs.ExtLastReloaded(), 0);
        Expect(Tmp.SystemRowVersion, 0);
    end;

    [Test]
    procedure ExtensionAfterTriggers_Transferred()
    var
        Db: Record "TRV Row";
        Tmp: Record "TRV Row" temporary;
        DbV: BigInteger;
    begin
        DbV := MakeDb(1);
        Db.Get(1);
        Tmp.TransferFields(Db);
        Subs.SetMode(4);
        Tmp.Insert(true);
        Expect(Subs.ExtLastSeen(), DbV);
        Expect(Subs.ExtLastReloaded(), DbV);
        Subs.SetMode(4);
        Tmp.Name := 'm';
        Tmp.Modify(true);
        Expect(Subs.ExtLastSeen(), DbV);
        Expect(Subs.ExtLastReloaded(), DbV);
        Subs.SetMode(4);
        Tmp.Rename(2);
        Expect(Subs.ExtLastSeen(), DbV);
        Expect(Subs.ExtLastReloaded(), DbV);
        Expect(Tmp.SystemRowVersion, DbV);
    end;

    [Test]
    procedure CallerReadAfterTheWrite()
    var
        Tmp: Record "TRV Row" temporary;
    begin
        Subs.SetMode(0);
        Tmp.Id := 1;
        Tmp.Insert(true);
        Expect(Tmp.SystemRowVersion, 0);
        Tmp.TestField(SystemRowVersion, 0);
    end;

    [Test]
    procedure TestField_ErrorNamesTimestamp()
    var
        Tmp: Record "TRV Row" temporary;
    begin
        Subs.SetMode(0);
        Tmp.Id := 1;
        Tmp.Insert(true);
        asserterror Tmp.TestField(SystemRowVersion);
        if GetLastErrorText() <> 'timestamp must have a value in TRV Row: Id=1. It cannot be zero or empty.' then
            Error(GetLastErrorText());
        ClearLastError();
        asserterror Tmp.TestField(SystemRowVersion, 7);
        if GetLastErrorText() <> 'timestamp must be equal to ''7''  in TRV Row: Id=1. Current value is ''0''.' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure TestField_DatabaseRecordErrorNamesTimestamp()
    var
        Db: Record "TRV Row";
    begin
        Subs.SetMode(0);
        Db.Id := 1;
        asserterror Db.TestField(SystemRowVersion);
        if GetLastErrorText() <> 'timestamp must have a value in TRV Row: Id=1. It cannot be zero or empty.' then
            Error(GetLastErrorText());
        ClearLastError();
        asserterror Db.TestField(SystemRowVersion, 7);
        if GetLastErrorText() <> 'timestamp must be equal to ''7''  in TRV Row: Id=1. Current value is ''0''.' then
            Error(GetLastErrorText());
    end;
}
"##;

#[test]
fn every_reader_in_a_temporary_write_reads_the_stored_version_unmarked() {
    let o = run(SRC, "TRV Tests");
    assert_eq!(o.len(), 14);
    let wrong: Vec<String> = o
        .iter()
        .filter(|(_, outcome, flagged)| outcome != "Pass" || *flagged)
        .map(|(n, outcome, flagged)| format!("{n}: {outcome}{}", if *flagged { ", marked" } else { "" }))
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}
