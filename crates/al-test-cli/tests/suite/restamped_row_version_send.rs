//! A read or a Modify of another table sends that table's inserted rows first; the row inserted before them is sent later and
//! gets a row version above theirs (al-vm records/row_version_send.rs, assumption `restamped-row-version-at-send`, corpus PR
//! 1740 open; corpus PR 1613 RowVersionReReadShapes.al `Unbuffered` cells :902, :915, :958). Every re-read and every send next
//! to those cells gives the same order. A buffer that holds the Insert's value writes as it did on main, also after another
//! buffer modified the sent row: rows and buffers keep main's numbering (`Session::observed_row_version`).

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69990 "RN Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69991 "RN Other"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69992 "RN Trig"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    begin
        Name := 'deleted';
    end;
}
table 69993 "RN Third"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 69994 T
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var Row: Record "RN Row"; Other: Record "RN Other"; Trig: Record "RN Trig"; Third: Record "RN Third";
    begin
        Row.DeleteAll(); Other.DeleteAll(); Trig.DeleteAll(); Third.DeleteAll(); Commit();
    end;

    local procedure Raise(Send: Text)
    var Other: Record "RN Other"; RecRef: RecordRef;
    begin
        Other.Id := 1; Other.Insert();
        case Send of
            'modify': begin Other.Name := 'x'; Other.Modify(); end;
            'get': Other.Get(1);
            'findfirst': Other.FindFirst();
            'findset': Other.FindSet();
            'recref': begin RecRef.Open(Database::"RN Other"); RecRef.FindFirst(); end;
        end;
    end;

    local procedure ReRow(Read: Text): BigInteger
    var Rd: Record "RN Row";
    begin
        case Read of
            'get': Rd.Get(1);
            'findfirst': Rd.FindFirst();
            'findset': Rd.FindSet();
            'findminus': Rd.Find('-');
        end;
        exit(Rd.SystemRowVersion);
    end;

    local procedure AboveOther(V: BigInteger)
    var Other2: Record "RN Other";
    begin
        Other2.Get(1);
        if V <= Other2.SystemRowVersion then Error('not above other');
    end;

    local procedure Shape(Send: Text; Read: Text)
    var Row: Record "RN Row";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise(Send);
        AboveOther(ReRow(Read));
    end;

    [Test]
    procedure Cell902() begin Shape('modify', 'get'); end;
    [Test]
    procedure Cell915() begin Shape('modify', 'findfirst'); end;
    [Test]
    procedure Cell958() begin Shape('get', 'get'); end;
    [Test]
    procedure ModifyRaise_FindSet() begin Shape('modify', 'findset'); end;
    [Test]
    procedure ModifyRaise_FindMinus() begin Shape('modify', 'findminus'); end;
    [Test]
    procedure FindFirstRaise_Get() begin Shape('findfirst', 'get'); end;
    [Test]
    procedure FindSetRaise_Get() begin Shape('findset', 'get'); end;
    [Test]
    procedure RecRefRaise_Get() begin Shape('recref', 'get'); end;
    [Test]
    procedure GetRaise_FindFirst() begin Shape('get', 'findfirst'); end;

    [Test]
    procedure RowInsertedAfterOther()
    var Row: Record "RN Row"; Other: Record "RN Other";
    begin
        Clean();
        Other.Id := 1; Other.Insert();
        Row.Id := 1; Row.Insert();
        Other.Name := 'x'; Other.Modify();
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure ThirdInsertBetween()
    var Row: Record "RN Row"; Third: Record "RN Third";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Third.Id := 1; Third.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure RowTableHoldsCommittedRow()
    var Row: Record "RN Row";
    begin
        Clean();
        Row.Id := 2; Row.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure RowTableRowDeletedBefore()
    var Row: Record "RN Row";
    begin
        Clean();
        Row.Id := 2; Row.Insert(); Commit();
        Row.Delete();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure OtherTableHoldsCommittedRow()
    var Row: Record "RN Row"; Other: Record "RN Other";
    begin
        Clean();
        Other.Id := 2; Other.Insert(); Commit();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        AboveOther(ReRow('get'));
    end;

    [Test]
    procedure TrigDeleteAfterOtherModify()
    var Row: Record "RN Trig"; Rd: Record "RN Trig";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y'; Rd.Modify();
        Row.Delete(true);
    end;

    [Test]
    procedure InsertBufferModifyAfterOtherModify()
    var Row: Record "RN Row"; Rd: Record "RN Row";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y'; Rd.Modify();
        Row.Name := 'z'; Row.Modify(true);
    end;

    [Test]
    procedure InsertBufferDeleteAfterOtherModify()
    var Row: Record "RN Row"; Rd: Record "RN Row";
    begin
        Clean();
        Row.Id := 1; Row.Insert();
        Raise('modify');
        Rd.Get(1);
        Commit();
        Rd.Name := 'y'; Rd.Modify();
        Row.Delete();
    end;
}
"#;

#[test]
fn every_send_gives_the_row_a_row_version_above_the_rows_sent_before() {
    let out = outcomes_in(SRC, "T");
    let wrong: Vec<_> = out.iter().filter(|(_, o)| !matches!(o, Outcome::Pass)).collect();
    assert_eq!(out.len(), 17);
    assert!(wrong.is_empty(), "{wrong:#?}");
}
