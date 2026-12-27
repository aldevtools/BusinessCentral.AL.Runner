//! Field.RelationTableNo and RelationFieldNo of a TableRelation with one `if` branch, a filter condition and no `else` are 0,
//! as those of every conditional relation (corpus PRs 2287, 2324 and 2370; al-runner issue 10396).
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
        field(25; First; Enum "Parcel First") { }
        field(26; Later; Enum "Parcel Later") { }
        field(27; Amount; Decimal) { }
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
        // One const() the runtime applies: 0/0 as on main (corpus PR 2370, FieldTable_ConstKinds).
        field(30; ConstBlankFirst; Code[20]) { TableRelation = if (Slot = const(" ")) Shelf; }
        field(31; ConstEnum; Code[20]) { TableRelation = if (Sort = const(Y)) Shelf; }
        field(32; ConstBoolean; Code[20]) { TableRelation = if (Flag = const(true)) Shelf; }
        field(33; ConstCode; Code[20]) { TableRelation = if (Tag = const('X')) Shelf; }
        field(34; ConstText; Code[20]) { TableRelation = if (Label = const('X')) Shelf; }
        // Beside a filter, and three or more conditions (corpus PR 2370, FieldTable_ConstFilter and FieldTable_Conditions).
        field(35; CodeConstAndFilter; Code[20]) { TableRelation = if (Tag = const('X'), Kind = filter(A | B)) Shelf; }
        field(36; ThreeConditions; Code[20]) { TableRelation = if (Kind = filter(A | B), Level = filter(1 .. 5), Tag = filter(<> '')) Shelf; }
        field(37; EnumConstAndFilter; Code[20]) { TableRelation = if (Sort = const(Y), Kind = filter(A | B)) Shelf; }
        field(38; ConstAndTwoFilters; Code[20]) { TableRelation = if (Kind = const(A), Level = filter(1 .. 5), Tag = filter(<> '')) Shelf; }
        field(39; FourConditions; Code[20]) { TableRelation = if (Kind = filter(A | B), Level = filter(1 .. 5), Tag = filter(<> ''), Label = filter(<> '')) Shelf; }
        // The other kinds and the blank values beside a filter (corpus PR 2453).
        field(40; BooleanConstAndFilter; Code[20]) { TableRelation = if (Flag = const(true), Kind = filter(A | B)) Shelf; }
        field(41; TextConstAndFilter; Code[20]) { TableRelation = if (Label = const('X'), Kind = filter(A | B)) Shelf; }
        field(42; BlankFirstConstAndFilter; Code[20]) { TableRelation = if (Slot = const(" "), Kind = filter(A | B)) Shelf; }
        field(43; CodeBlankAndFilter; Code[20]) { TableRelation = if (Tag = const(''), Kind = filter(A | B)) Shelf; }
        field(44; EnumBlankFirstAndFilter; Code[20]) { TableRelation = if (First = const(" "), Kind = filter(A | B)) Shelf; }
        field(45; EnumBlankLaterAndFilter; Code[20]) { TableRelation = if (Later = const(" "), Kind = filter(A | B)) Shelf; }
        field(46; BlankLaterConstAndFilter; Code[20]) { TableRelation = if (Place = const(" "), Kind = filter(A | B)) Shelf; }
        field(47; BooleanFalseAndFilter; Code[20]) { TableRelation = if (Flag = const(false), Kind = filter(A | B)) Shelf; }
        field(48; TextBlankAndFilter; Code[20]) { TableRelation = if (Label = const(''), Kind = filter(A | B)) Shelf; }
        field(49; DateTimeAndFilter; Code[20]) { TableRelation = if (Moment = const(0DT), Kind = filter(A | B)) Shelf; }
        field(50; IntegerZeroAndFilter; Code[20]) { TableRelation = if (Level = const(0), Kind = filter(A | B)) Shelf; }
        field(51; IntegerFiveAndFilter; Code[20]) { TableRelation = if (Level = const(5), Kind = filter(A | B)) Shelf; }
        field(52; FilterThenCode; Code[20]) { TableRelation = if (Kind = filter(A | B), Tag = const('X')) Shelf; }
        field(53; TwoConstsAndFilter; Code[20]) { TableRelation = if (Tag = const('X'), Sort = const(Y), Kind = filter(A | B)) Shelf; }
        // Measured only with the empty value, which the gate does not see: main's answer, the related table.
        field(54; DecimalAndFilter; Code[20]) { TableRelation = if (Amount = const(5), Kind = filter(A | B)) Shelf; }
    }
    keys { key(PK; Id) { } }
}
enum 50103 "Parcel First" { value(0; " ") { } value(1; A) { } }
enum 50104 "Parcel Later" { value(0; A) { } value(1; " ") { } }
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

    // A scan that filters on RelationTableNo leaves the rows out whose value rests on the entry.
    [Test] procedure ScanByRelationTableNo() var F: Record Field; begin F.SetRange(TableNo, Database::Parcel); F.SetRange("No.", 10); F.SetRange(RelationTableNo, 50100); if not F.IsEmpty() then Error('found'); end;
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
    [Test] procedure EnumConstAndFilter() begin Expect(37, '0/0'); end;
    [Test] procedure ConstAndTwoFilters() begin Expect(38, '0/0'); end;
    [Test] procedure FourConditions() begin Expect(39, '0/0'); end;
    [Test] procedure BooleanConstAndFilter() begin Expect(40, '0/0'); end;
    [Test] procedure TextConstAndFilter() begin Expect(41, '0/0'); end;
    [Test] procedure BlankFirstConstAndFilter() begin Expect(42, '0/0'); end;
    [Test] procedure CodeBlankAndFilter() begin Expect(43, '0/0'); end;
    [Test] procedure EnumBlankFirstAndFilter() begin Expect(44, '0/0'); end;
    [Test] procedure EnumBlankLaterAndFilter() begin Expect(45, '0/0'); end;
    [Test] procedure BlankLaterConstAndFilter() begin Expect(46, '0/0'); end;
    [Test] procedure BooleanFalseAndFilter() begin Expect(47, '0/0'); end;
    [Test] procedure TextBlankAndFilter() begin Expect(48, '0/0'); end;
    [Test] procedure DateTimeAndFilter() begin Expect(49, '0/0'); end;
    [Test] procedure IntegerZeroAndFilter() begin Expect(50, '0/0'); end;
    [Test] procedure IntegerFiveAndFilter() begin Expect(51, '0/0'); end;
    [Test] procedure FilterThenCode() begin Expect(52, '0/0'); end;
    [Test] procedure TwoConstsAndFilter() begin Expect(53, '0/0'); end;
    [Test] procedure DecimalAndFilter() begin Expect(54, '0/0'); end;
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
            "ScanByRelationTableNo",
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
            // Corpus PR 2370: a Code and an Enum const() beside a filter, and any number of conditions.
            "CodeConstAndFilter",
            "EnumConstAndFilter",
            "ThreeConditions",
            "ConstAndTwoFilters",
            "FourConditions",
            // Corpus PR 2453: the other kinds and the blank values beside a filter.
            "BooleanConstAndFilter",
            "TextConstAndFilter",
            "BlankFirstConstAndFilter",
            "CodeBlankAndFilter",
            "EnumBlankFirstAndFilter",
            "EnumBlankLaterAndFilter",
            "BlankLaterConstAndFilter",
            "BooleanFalseAndFilter",
            "TextBlankAndFilter",
            "DateTimeAndFilter",
            "IntegerZeroAndFilter",
            "IntegerFiveAndFilter",
            "FilterThenCode",
            "TwoConstsAndFilter",
        ],
        Assumption::RelationColumnsFilterBranch,
    );
}

/// The assumption is not used where the runtime applies the one const() (0/0, as on main: corpus PR 2370, FieldTable_ConstKinds)
/// and not for a Decimal const() beside a filter: measured only with 0 (corpus PR 2453), and the gate does not see the value.
#[test]
fn issue_10396_every_other_const_keeps_mains_answer() {
    let o = run_alone(&[(APP_ID, AppKind::Workspace, SRC)]);
    for n in [
        "ConstBlankFirst",
        "ConstEnum",
        "ConstBoolean",
        "ConstCode",
        "ConstText",
        "DecimalAndFilter",
    ] {
        let (_, _, hits) = outcome(&o, n);
        assert!(
            !hits.contains(&Assumption::RelationColumnsFilterBranch),
            "{n}: {hits:?}"
        );
    }
}
