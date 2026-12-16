//! Assumption `temp-row-version-in-write-events` marks a test only when AL code reads the row version of a temporary record
//! while the write of a record of its table runs (`Rec.SystemRowVersion`, `FieldRef.Value`, `TestField`, in a subscriber or
//! on a copy of the record); a table extension's After trigger keeps main's stamped answer and marks nothing; code that runs without reading it, a TestField of another field and
//! a read after the write returns are clean passes (owner, 2026-12-15: a mark needs an observable use, ADR-080).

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
    trigger OnAfterModify()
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
        Mode: Integer;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
    end;

    procedure ExtRead(var R: Record "TRV Row")
    begin
        if Mode = 4 then
            ExtSeen := R.SystemRowVersion;
    end;

    procedure ExtLastSeen(): BigInteger
    begin
        exit(ExtSeen);
    end;

    procedure LastSeen(): BigInteger
    begin
        exit(Seen);
    end;

    [EventSubscriber(ObjectType::Table, Database::"TRV Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "TRV Row"; RunTrigger: Boolean)
    var
        Other: Record "TRV Row";
        Ref: RecordRef;
    begin
        case Mode of
            0:
                if Rec.Name = '' then
                    Seen := 0;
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
            7:
                Rec.TestField(Id);
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"TRV Row", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnAfterRename(var Rec: Record "TRV Row"; var xRec: Record "TRV Row"; RunTrigger: Boolean)
    begin
        if Mode = 8 then
            Seen := Rec.SystemRowVersion;
    end;
}

codeunit 50302 "TRV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure InsertTemp(Mode: Integer)
    var
        Subs: Codeunit "TRV Subs";
        Tmp: Record "TRV Row" temporary;
    begin
        Subs.SetMode(Mode);
        Tmp.Id := 1;
        Tmp.Insert();
        if Subs.LastSeen() <> 0 then
            Error('version %1', Subs.LastSeen());
    end;

    local procedure ModifyTemp(Mode: Integer)
    var
        Subs: Codeunit "TRV Subs";
        Tmp: Record "TRV Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Subs.SetMode(Mode);
        Tmp.Name := 'm';
        Tmp.Modify(true);
        if Subs.LastSeen() <> 0 then
            Error('version %1', Subs.LastSeen());
    end;

    local procedure RenameTemp(Mode: Integer)
    var
        Subs: Codeunit "TRV Subs";
        Tmp: Record "TRV Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Subs.SetMode(Mode);
        Tmp.Rename(2);
        if Subs.LastSeen() <> 0 then
            Error('version %1', Subs.LastSeen());
    end;

    [Test]
    procedure Subscriber_DoesNotReadVersion() begin InsertTemp(0); end;

    // No cell measures a table extension's After trigger: it reads the version main stamped, and the read marks nothing.
    [Test]
    procedure ExtensionAfterTrigger_KeepsMain()
    var
        Subs: Codeunit "TRV Subs";
    begin
        ModifyTemp(4);
        if Subs.ExtLastSeen() = 0 then
            Error('the extension trigger read 0');
    end;

    [Test]
    procedure Subscriber_RenameReadsVersion() begin RenameTemp(8); end;

    [Test]
    procedure Subscriber_TestFieldOfVersion() begin InsertTemp(5); end;

    [Test]
    procedure Subscriber_FieldRefTestFieldOfVersion() begin InsertTemp(6); end;

    [Test]
    procedure Subscriber_TestFieldOfOtherField() begin InsertTemp(7); end;

    [Test]
    procedure CallerReadAfterTheWrite()
    var
        Tmp: Record "TRV Row" temporary;
    begin
        Tmp.Id := 1;
        Tmp.Insert(true);
        if Tmp.SystemRowVersion <> 0 then
            Error('version %1', Tmp.SystemRowVersion);
        Tmp.TestField(SystemRowVersion, 0);
    end;

    [Test]
    procedure TestField_ErrorNamesTimestamp()
    var
        Tmp: Record "TRV Row" temporary;
    begin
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
    procedure TestField_PersistentErrorNamesTimestamp()
    var
        Tmp: Record "TRV Row";
    begin
        Tmp.Id := 1;
        asserterror Tmp.TestField(SystemRowVersion);
        if GetLastErrorText() <> 'timestamp must have a value in TRV Row: Id=1. It cannot be zero or empty.' then
            Error(GetLastErrorText());
        ClearLastError();
        asserterror Tmp.TestField(SystemRowVersion, 7);
        if GetLastErrorText() <> 'timestamp must be equal to ''7''  in TRV Row: Id=1. Current value is ''0''.' then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Subscriber_ReadsVersion() begin InsertTemp(1); end;

    [Test]
    procedure Subscriber_ReadsVersionOfCopy() begin InsertTemp(2); end;

    [Test]
    procedure Subscriber_ReadsVersionThroughFieldRef() begin InsertTemp(3); end;
}
"##;

#[test]
fn only_a_read_of_the_version_marks_the_test() {
    let o = run(SRC, "TRV Tests");
    let flagged = |n: &str| o.iter().find(|(name, ..)| name == n).unwrap_or_else(|| panic!("{n}")).2;
    for (n, outcome, _) in &o {
        assert!(outcome == "Pass", "{n}: {outcome}");
    }
    assert!(!flagged("Subscriber_DoesNotReadVersion"));
    assert!(flagged("Subscriber_ReadsVersion"));
    assert!(flagged("Subscriber_ReadsVersionOfCopy"));
    assert!(flagged("Subscriber_ReadsVersionThroughFieldRef"));
    assert!(!flagged("ExtensionAfterTrigger_KeepsMain"));
    assert!(flagged("Subscriber_RenameReadsVersion"));
    assert!(flagged("Subscriber_TestFieldOfVersion"));
    assert!(flagged("Subscriber_FieldRefTestFieldOfVersion"));
    assert!(!flagged("Subscriber_TestFieldOfOtherField"));
    assert!(!flagged("CallerReadAfterTheWrite"));
    assert!(!flagged("TestField_ErrorNamesTimestamp"));
    assert!(flagged("TestField_PersistentErrorNamesTimestamp"));
}
