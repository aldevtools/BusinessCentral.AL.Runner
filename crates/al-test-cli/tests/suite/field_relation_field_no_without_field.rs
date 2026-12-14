//! al-runner issue 10396: the rule of Field.RelationFieldNo for a TableRelation that names a table and no field
//! (`relation_without_field`): 0 through the assumption `relation-field-no-without-field`, whatever the keys, the source
//! field's length and the apps are. One test per fact the rule requires keeps main's refusal, and one per shape main served
//! within one app keeps main's answer. The measured cells are the awaited cases of the entry.
//!
//! Needs `System.app` of the pinned build in the artifact cache (`al_testfiles`).

use super::field_extension_package_ids::run_alone;
use super::field_relation_field_no::{assert_assumed, assert_clean_pass, assert_refused};
use al_sema::workspace::AppKind;

const APP_ID: &str = "10396a00-0000-4000-8000-000000010396";
const OTHER_ID: &str = "10396b00-0000-4000-8000-000000010396";

const OTHER: &str = r#"
table 50100 "Bin" { fields { field(1; Code; Code[20]) { } field(2; Name; Text[50]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "Old Bin" { ObsoleteState = Pending; ObsoleteReason = 'x'; fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50102 "Hidden Bin" { Access = Internal; fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50103 "Shelf"
{
    fields { field(1; No; Code[20]) { } field(2; NoRelation; Code[20]) { } field(3; BinCode; Code[20]) { TableRelation = Bin; } }
    keys { key(PK; No) { Clustered = true; } }
}
table 50104 "Old Shelf" { ObsoleteState = Pending; ObsoleteReason = 'x'; fields { field(1; No; Code[20]) { } } keys { key(PK; No) { Clustered = true; } } }
table 50105 "Own Shelf" { fields { field(1; No; Code[20]) { } field(2; HiddenRef; Code[10]) { TableRelation = "Hidden Bin"; } } keys { key(PK; No) { Clustered = true; } } }
"#;

const SRC: &str = r#"
table 50120 "Box" { fields { field(1; Code; Code[20]) { } field(2; Name; Text[50]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50121 "Old Box" { ObsoleteState = Pending; ObsoleteReason = 'x'; fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50122 "Set Entry" { fields { field(1; SetId; Integer) { } field(2; Dim; Code[20]) { } field(3; Line; Integer) { } } keys { key(PK; SetId, Dim, Line) { Clustered = true; } } }

table 50130 "Parcel"
{
    fields
    {
        field(1; No; Code[20]) { NotBlank = true; TableRelation = "Set Entry"; }
        field(2; Line; Integer) { NotBlank = true; TableRelation = "Set Entry" where(Dim = filter('X|Y')); }
        field(3; Kind; Option) { OptionMembers = A,B; }
        field(10; LongFilter; Code[2048]) { FieldClass = FlowFilter; TableRelation = Bin where(Name = field(No)); }
        field(11; TextToBin; Text[100]) { TableRelation = Bin; NotBlank = true; TestTableRelation = false; }
        field(12; NamedBin; Code[20]) { TableRelation = Bin.Name; }
        field(13; CondBin; Code[20]) { TableRelation = if (Kind = const(A)) Bin where(Name = const('X')) else Box; }
        field(20; TwoWheres; Code[20]) { TableRelation = Bin where(Name = const('X'), Code = const('Y')); }
        field(21; BigIntToBox; BigInteger) { TableRelation = Box; }
        field(22; GuidToBin; Guid) { TableRelation = Bin; }
        field(23; OldBin; Code[20]) { TableRelation = "Old Bin"; }
        field(24; HiddenBin; Code[20]) { TableRelation = "Hidden Bin"; }
        field(25; UnreadWhereBin; Code[20]) { TableRelation = Bin where(Name = filter('<>''')); }
        field(26; PendingField; Code[20]) { TableRelation = Bin; ObsoleteState = Pending; ObsoleteReason = 'x'; }
        field(27; DisabledField; Code[20]) { TableRelation = Bin; Enabled = false; }
        field(28; OwnTable; Code[10]) { TableRelation = Parcel; }
        field(30; OldBoxPinned; Code[20]) { TableRelation = "Old Box"; }
        field(31; UnreadWherePinned; Code[20]) { TableRelation = Box where(Name = filter('<>''')); }
        field(32; OldBoxLength; Code[10]) { TableRelation = "Old Box"; }
        field(33; UnreadWhereLength; Code[10]) { TableRelation = Box where(Name = filter('<>''')); }
    }
    keys { key(PK; No, Line) { Clustered = true; } }
}

tableextension 50140 "Shelf Ext" extends Shelf
{
    fields
    {
        field(50140; ExtBox; Code[10]) { TableRelation = Box; }
        modify(NoRelation) { TableRelation = Box; }
        modify(BinCode) { TableRelation = Box; }
    }
}
tableextension 50141 "Old Shelf Ext" extends "Old Shelf" { fields { field(50141; ExtBox; Code[10]) { TableRelation = Box; } } }

table 50150 "Own Parcel" { fields { field(1; No; Code[20]) { } field(2; Short; Code[10]) { } } keys { key(PK; No) { Clustered = true; } } }
tableextension 50151 "Own Parcel Ext" extends "Own Parcel" { fields { modify(Short) { TableRelation = Box; } } }

codeunit 50160 T
{
    Subtype = Test;

    local procedure Expect(TableNo: Integer; FieldNo: Integer; Expected: Text)
    var
        F: Record Field;
    begin
        F.Get(TableNo, FieldNo);
        if Format(F.RelationTableNo) + '/' + Format(F.RelationFieldNo) <> Expected then
            Error('row %1/%2, expected %3', F.RelationTableNo, F.RelationFieldNo, Expected);
    end;

    // The rule.
    [Test] procedure FirstKeyFieldOntoThreeKeys() begin Expect(Database::Parcel, 1, '50122/0'); end;
    [Test] procedure SecondKeyFieldFilterWhere() begin Expect(Database::Parcel, 2, '50122/0'); end;
    [Test] procedure FlowFilterFieldWhere() begin Expect(Database::Parcel, 10, '50100/0'); end;
    [Test] procedure TextOntoOtherApp() begin Expect(Database::Parcel, 11, '50100/0'); end;
    [Test] procedure ExtensionOfOtherAppsTable() begin Expect(Database::Shelf, 50140, '50120/0'); end;
    [Test] procedure InternalTableOfTheSameApp() begin Expect(Database::"Own Shelf", 2, '50102/0'); end;

    // Within one app, served before the rule.
    [Test] procedure OneAppObsoleteRelatedPinned() begin Expect(Database::Parcel, 30, '50121/0'); end;
    [Test] procedure OneAppUnreadWherePinned() begin Expect(Database::Parcel, 31, '50120/0'); end;
    [Test] procedure OneAppObsoleteRelated() begin Expect(Database::Parcel, 32, '50121/0'); end;
    [Test] procedure OneAppUnreadWhere() begin Expect(Database::Parcel, 33, '50120/0'); end;
    [Test] procedure OneAppModifyGivesRelation() begin Expect(Database::"Own Parcel", 2, '50120/0'); end;

    // Pinned.
    [Test] procedure NamedField() begin Expect(Database::Parcel, 12, '50100/2'); end;
    [Test] procedure Conditional() begin Expect(Database::Parcel, 13, '0/0'); end;

    // A fact without a cell.
    [Test] procedure TwoWheres() begin Expect(Database::Parcel, 20, '50100/0'); end;
    [Test] procedure BigIntegerSource() begin Expect(Database::Parcel, 21, '50120/0'); end;
    [Test] procedure GuidSource() begin Expect(Database::Parcel, 22, '50100/0'); end;
    [Test] procedure ObsoleteRelatedOfOtherApp() begin Expect(Database::Parcel, 23, '50101/0'); end;
    [Test] procedure InternalRelatedOfOtherApp() begin Expect(Database::Parcel, 24, '50102/0'); end;
    [Test] procedure UnreadWhereOntoOtherApp() begin Expect(Database::Parcel, 25, '50100/0'); end;
    [Test] procedure ObsoleteField() begin Expect(Database::Parcel, 26, '50100/0'); end;
    [Test] procedure DisabledField() begin Expect(Database::Parcel, 27, '50100/0'); end;
    [Test] procedure OwnTable() begin Expect(Database::Parcel, 28, '50130/0'); end;
    [Test] procedure ObsoleteSourceOfOtherApp() begin Expect(Database::"Old Shelf", 50141, '50120/0'); end;
    [Test] procedure ModifyGivesRelation() begin Expect(Database::Shelf, 2, '50120/0'); end;
    [Test] procedure ModifyAddsToRelation() begin Expect(Database::Shelf, 3, '50100/0'); end;
}
"#;

#[test]
fn issue_10396_relation_without_field_reads_field_no_zero() {
    let o = run_alone(&[(OTHER_ID, AppKind::Workspace, OTHER), (APP_ID, AppKind::Workspace, SRC)]);
    assert_assumed(
        &o,
        &[
            "FirstKeyFieldOntoThreeKeys",
            "SecondKeyFieldFilterWhere",
            "FlowFilterFieldWhere",
            "TextOntoOtherApp",
            "ExtensionOfOtherAppsTable",
            "InternalTableOfTheSameApp",
            "OneAppObsoleteRelated",
            "OneAppUnreadWhere",
            "OneAppModifyGivesRelation",
        ],
    );
    assert_clean_pass(
        &o,
        &[
            "OneAppObsoleteRelatedPinned",
            "OneAppUnreadWherePinned",
            "NamedField",
            "Conditional",
        ],
    );
    assert_refused(
        &o,
        &[
            "TwoWheres",
            "BigIntegerSource",
            "GuidSource",
            "ObsoleteRelatedOfOtherApp",
            "InternalRelatedOfOtherApp",
            "UnreadWhereOntoOtherApp",
            "ObsoleteField",
            "DisabledField",
            "OwnTable",
            "ObsoleteSourceOfOtherApp",
            "ModifyGivesRelation",
            "ModifyAddsToRelation",
        ],
    );
}
