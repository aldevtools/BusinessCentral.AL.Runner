//! Field.RelationTableNo and RelationFieldNo of a TableRelation with one `if` branch, a filter condition and no `else` are 0,
//! as those of every conditional relation (corpus PR 2287, open; al-runner issue 10396).
//!
//! Needs `System.app` of the pinned build in the artifact cache (`al_testfiles`).

use super::field_extension_package_ids::run_alone;
use super::field_relation_field_no::{assert_assumed_by, assert_clean_pass};
use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppKind;

const APP_ID: &str = "10396a00-0000-4000-8000-000000010396";

const SRC: &str = r#"
table 50100 "Shelf" { fields { field(1; Code; Code[20]) { } field(2; Aisle; Code[20]) { } } keys { key(PK; Code) { } } }
table 50101 "Parcel"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = A,B,C; }
        field(3; Level; Integer) { }
        field(10; Plain; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf; }
        field(11; Named; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf.Aisle; }
        field(12; NamedWhere; Code[20]) { TableRelation = if (Kind = filter(<> A)) Shelf.Code where(Aisle = const('X')); }
        field(13; ConstAndFilter; Code[20]) { TableRelation = if (Kind = const(A), Level = filter(1 .. 5)) Shelf; }
        field(20; ConstBranch; Code[20]) { TableRelation = if (Kind = const(A)) Shelf; }
        field(21; FilterElse; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf.Code else Parcel; }
        field(22; WhereFilter; Code[20]) { TableRelation = Shelf.Code where(Aisle = filter('X*')); }
    }
    keys { key(PK; Id) { } }
}
codeunit 50120 T
{
    Subtype = Test;

    local procedure Expect(FieldNo: Integer; Expected: Text)
    var
        F: Record Field;
        Got: Text;
    begin
        F.Get(Database::Parcel, FieldNo);
        Got := Format(F.RelationTableNo) + '/' + Format(F.RelationFieldNo);
        if Got <> Expected then
            Error('field %1: %2, expected %3', FieldNo, Got, Expected);
    end;

    [Test] procedure Plain() begin Expect(10, '0/0'); end;
    [Test] procedure Named() begin Expect(11, '0/0'); end;
    [Test] procedure NamedWhere() begin Expect(12, '0/0'); end;
    [Test] procedure ConstAndFilter() begin Expect(13, '0/0'); end;
    [Test] procedure ConstBranch() begin Expect(20, '0/0'); end;
    [Test] procedure FilterElse() begin Expect(21, '0/0'); end;
    [Test] procedure WhereFilter() begin Expect(22, '50100/1'); end;
}
"#;

#[test]
fn issue_10396_one_filter_branch_reads_zero() {
    let o = run_alone(&[(APP_ID, AppKind::Workspace, SRC)]);
    assert_clean_pass(&o, &["ConstBranch", "FilterElse", "WhereFilter"]);
    assert_assumed_by(
        &o,
        &["Plain", "Named", "NamedWhere", "ConstAndFilter"],
        Assumption::RelationColumnsFilterBranch,
    );
}
