//! Assumption `temp-row-version-in-write-events` marks a test only when AL code reads the row version of the record an
//! After event of a temporary record hands its subscriber (`Rec.SystemRowVersion`, `FieldRef.Value`, a copy of the record);
//! a subscriber that runs without reading it is a clean pass (owner, 2026-12-15: a mark needs an observable use, ADR-080).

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

codeunit 50301 "TRV Subs"
{
    SingleInstance = true;
    var
        Seen: BigInteger;
        Mode: Integer;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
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
        end;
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

    [Test]
    procedure Subscriber_DoesNotReadVersion() begin InsertTemp(0); end;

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
}
