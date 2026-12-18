//! Field.RelationTableNo and RelationFieldNo of a TableRelation with one `if` branch, a filter condition and no `else` are 0,
//! as those of every conditional relation (corpus PR 2287, merged, and corpus PR 2324, open; al-runner issue 10396).
//!
//! Needs `System.app` of the pinned build in the artifact cache (`al_testfiles`).

use super::field_extension_package_ids::run_alone;
use super::field_relation_field_no::{assert_assumed_by, assert_clean_pass, outcome};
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
        field(4; Place; Option) { OptionMembers = A," ",B; }
        field(5; Moment; DateTime) { }
        field(6; NoRelation; Code[20]) { }
        field(7; Slot; Option) { OptionMembers = " ",A,B; }
        field(8; Sort; Enum "Parcel Sort") { }
        field(9; Flag; Boolean) { }
        field(23; Tag; Code[20]) { }
        field(24; Label; Text[20]) { }
        field(10; Plain; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf; }
        field(11; Named; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf.Aisle; }
        field(12; NamedWhere; Code[20]) { TableRelation = if (Kind = filter(<> A)) Shelf.Code where(Aisle = const('X')); }
        field(13; ConstAndFilter; Code[20]) { TableRelation = if (Kind = const(A), Level = filter(1 .. 5)) Shelf; }
        field(14; OfAFlowFilter; Code[20]) { FieldClass = FlowFilter; TableRelation = if (Kind = filter(A | B)) Shelf; }
        field(15; WhereField; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf where(Aisle = field(Plain)); }
        field(16; WhereFilterOfBranch; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf where(Aisle = filter('X*')); }
        field(17; ConstBlankMember; Code[20]) { TableRelation = if (Place = const(" ")) Shelf; }
        field(18; ConstDateTime; Code[20]) { TableRelation = if (Moment = const(0DT)) Shelf; }
        field(20; ConstBranch; Code[20]) { TableRelation = if (Kind = const(A)) Shelf; }
        field(21; FilterElse; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf.Code else Parcel; }
        field(22; WhereFilter; Code[20]) { TableRelation = Shelf.Code where(Aisle = filter('X*')); }
        // Not measured (review round 1, HIGH 1 and LOW 1): a const() on a blank first Option member, an Enum, a Boolean, a Code and a Text
        // field, alone and beside a filter; three conditions. Each keeps main's answer.
        field(30; ConstBlankFirst; Code[20]) { TableRelation = if (Slot = const(" ")) Shelf; }
        field(31; ConstEnum; Code[20]) { TableRelation = if (Sort = const(Y)) Shelf; }
        field(32; ConstBoolean; Code[20]) { TableRelation = if (Flag = const(true)) Shelf; }
        field(33; ConstCode; Code[20]) { TableRelation = if (Tag = const('X')) Shelf; }
        field(34; ConstText; Code[20]) { TableRelation = if (Label = const('X')) Shelf; }
        field(35; CodeConstAndFilter; Code[20]) { TableRelation = if (Tag = const('X'), Kind = filter(A | B)) Shelf; }
        field(36; ThreeConditions; Code[20]) { TableRelation = if (Kind = filter(A | B), Level = filter(1 .. 5), Tag = filter(<> '')) Shelf; }
    }
    keys { key(PK; Id) { } }
}
enum 50102 "Parcel Sort" { value(0; X) { } value(1; Y) { } }
tableextension 50101 "Parcel Ext" extends Parcel
{
    fields
    {
        field(50101; OfAnExtension; Code[20]) { TableRelation = if (Kind = filter(A | B)) Shelf; }
        modify(NoRelation) { TableRelation = if (Kind = filter(A | B)) Shelf; }
    }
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
    [Test] procedure OfAFlowFilter() begin Expect(14, '0/0'); end;
    [Test] procedure WhereField() begin Expect(15, '0/0'); end;
    [Test] procedure WhereFilterOfBranch() begin Expect(16, '0/0'); end;
    [Test] procedure ConstBlankMember() begin Expect(17, '0/0'); end;
    [Test] procedure ConstDateTime() begin Expect(18, '0/0'); end;
    [Test] procedure OfAnExtension() begin Expect(50101, '0/0'); end;
    [Test] procedure OfAModify() begin Expect(6, '0/0'); end;
    [Test] procedure ConstBranch() begin Expect(20, '0/0'); end;
    [Test] procedure FilterElse() begin Expect(21, '0/0'); end;
    [Test] procedure WhereFilter() begin Expect(22, '50100/1'); end;
    [Test] procedure ConstBlankFirst() begin Expect(30, '0/0'); end;
    [Test] procedure ConstEnum() begin Expect(31, '0/0'); end;
    [Test] procedure ConstBoolean() begin Expect(32, '0/0'); end;
    [Test] procedure ConstCode() begin Expect(33, '0/0'); end;
    [Test] procedure ConstText() begin Expect(34, '0/0'); end;
    [Test] procedure CodeConstAndFilter() begin Expect(35, '0/0'); end;
    [Test] procedure ThreeConditions() begin Expect(36, '0/0'); end;
}
"#;

#[test]
fn issue_10396_one_filter_branch_reads_zero() {
    let o = run_alone(&[(APP_ID, AppKind::Workspace, SRC)]);
    assert_clean_pass(&o, &["ConstBranch", "FilterElse", "WhereFilter"]);
    assert_assumed_by(
        &o,
        &[
            "Plain",
            "Named",
            "NamedWhere",
            "ConstAndFilter",
            "OfAFlowFilter",
            "WhereField",
            "WhereFilterOfBranch",
            "OfAnExtension",
            "OfAModify",
            // A const() condition that the runtime does not apply.
            "ConstBlankMember",
            "ConstDateTime",
        ],
        Assumption::RelationColumnsFilterBranch,
    );
}

/// A const() of a kind no cell has, alone or beside a filter, keeps main's answer: the gate serves a filter() condition, an Option
/// const of a named member beside a filter (corpus PR 2287, ConstFilterOneBranch), and a const() on a blank Option member that is
/// not the first or on a DateTime (corpus PR 2324, ConstBranch) only (review of PR 10864, round 1, HIGH 1). Three conditions keep
/// main's answer too: the cells have one and two (LOW 1).
#[test]
fn issue_10396_a_const_of_a_kind_no_cell_has_keeps_mains_answer() {
    let o = run_alone(&[(APP_ID, AppKind::Workspace, SRC)]);
    for n in [
        "ConstBlankFirst",
        "ConstEnum",
        "ConstBoolean",
        "ConstCode",
        "ConstText",
        "CodeConstAndFilter",
        "ThreeConditions",
    ] {
        let (_, _, hits) = outcome(&o, n);
        assert!(
            !hits.contains(&Assumption::RelationColumnsFilterBranch),
            "{n}: {hits:?}"
        );
    }
}
