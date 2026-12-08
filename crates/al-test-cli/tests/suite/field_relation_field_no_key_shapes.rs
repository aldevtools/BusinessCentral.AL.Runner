//! al-runner issue 8592: Field.RelationFieldNo of a TableRelation that names a table and no field, for a source field inside
//! its own primary key in the shapes corpus PR 1688 measured (corpus:"RFN Relation Field No Tests", the five tests at the end of codeunit
//! 75930): 0 through the assumption `relation-field-no-key-shapes`, a flagged pass. The shapes next to them keep main's
//! refusal; a NotBlank field in a shape of corpus PR 1546 keeps main's answer through the assumption.
//! A source table keyed by one Integer field, in the shapes corpus PR 1745 measured (FieldRelationFieldNoIntKeySource.al,
//! codeunit 75936): 0 through the same assumption; the shapes next to them keep main's answer or refusal.
//!
//! Needs `System.app` of the pinned build in the artifact cache (`al_testfiles`).

use super::field_extension_package_ids::run_alone;
use super::field_relation_field_no::{assert_assumed, assert_clean_pass, assert_refused};
use al_sema::workspace::AppKind;

const APP_ID: &str = "8592a000-0000-4000-8000-000000008592";

const SRC: &str = r#"
table 50100 "One Code" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "One Int" { fields { field(1; Desc; Text[30]) { } field(5; No; Integer) { } } keys { key(PK; No) { Clustered = true; } } }
table 50102 "One Code10" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50103 "Int Code"
{
    fields { field(1; K1; Integer) { } field(2; K2; Code[20]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

// The shape of issue 8592 ("No. Series Line"."Series Code"): primary key (Code[20], Integer).
table 50110 "Code Int Src"
{
    fields
    {
        field(1; KeyCode; Code[20]) { TableRelation = "One Code"; }
        field(2; KeyLine; Integer) { TableRelation = "One Int"; }
        field(10; Control; Code[20]) { TableRelation = "One Code"; }
    }
    keys { key(PK; KeyCode, KeyLine) { Clustered = true; } }
}

table 50111 "Code Int NB Src"
{
    fields
    {
        field(1; KeyCode; Code[20]) { NotBlank = true; TableRelation = "One Code"; }
        field(2; KeyLine; Integer) { NotBlank = true; TableRelation = "One Int"; }
    }
    keys { key(PK; KeyCode, KeyLine) { Clustered = true; } }
}

table 50112 "Code Src"
{
    fields { field(1; KeyCode; Code[20]) { TableRelation = "One Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyCode) { Clustered = true; } }
}

// Neighbors: a (Code[20], Code[20]) key, a third key field, a Code[10] key field, the first field onto a two-field key.
table 50113 "Code Code Src"
{
    fields { field(1; KeyCode; Code[20]) { TableRelation = "One Code"; } field(2; Second; Code[20]) { } }
    keys { key(PK; KeyCode, Second) { Clustered = true; } }
}

table 50114 "Code Int Int Src"
{
    fields { field(1; KeyCode; Code[20]) { TableRelation = "One Code"; } field(2; L1; Integer) { } field(3; L2; Integer) { } }
    keys { key(PK; KeyCode, L1, L2) { Clustered = true; } }
}

table 50115 "Code10 Int Src"
{
    fields { field(1; KeyCode; Code[10]) { TableRelation = "One Code10"; } field(2; KeyLine; Integer) { } }
    keys { key(PK; KeyCode, KeyLine) { Clustered = true; } }
}

table 50116 "Code Int Two Src"
{
    fields { field(1; KeyCode; Code[20]) { TableRelation = "Int Code"; } field(2; KeyLine; Integer) { } }
    keys { key(PK; KeyCode, KeyLine) { Clustered = true; } }
}

// A shape corpus PR 1546 measured (FieldRelationFieldNo.al:415), with NotBlank = true: main's answer, through the assumption.
table 50117 "Int Code NB Src"
{
    fields { field(1; Id; Integer) { } field(2; KeyCode; Code[20]) { } field(13; Rel; Code[20]) { NotBlank = true; TableRelation = "Int Code"; } }
    keys { key(PK; Id, KeyCode) { Clustered = true; } }
}

codeunit 50120 T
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

    [Test]
    procedure FirstOfCodeIntKey() begin Expect(Database::"Code Int Src", 1, '50100/0'); end;
    [Test]
    procedure FirstOfCodeIntKeyNotBlank() begin Expect(Database::"Code Int NB Src", 1, '50100/0'); end;
    [Test]
    procedure SecondOfCodeIntKey() begin Expect(Database::"Code Int Src", 2, '50101/0'); end;
    [Test]
    procedure WholeCodeKey() begin Expect(Database::"Code Src", 1, '50100/0'); end;
    [Test]
    procedure ControlOutsideCodeIntKey() begin Expect(Database::"Code Int Src", 10, '50100/0'); end;

    [Test]
    procedure SecondOfCodeIntKeyNotBlank() begin Expect(Database::"Code Int NB Src", 2, '50101/0'); end;
    [Test]
    procedure FirstOfCodeCodeKey() begin Expect(Database::"Code Code Src", 1, '50100/0'); end;
    [Test]
    procedure FirstOfThreeFieldKey() begin Expect(Database::"Code Int Int Src", 1, '50100/0'); end;
    [Test]
    procedure FirstOfCode10IntKey() begin Expect(Database::"Code10 Int Src", 1, '50102/0'); end;
    [Test]
    procedure FirstOfCodeIntKeyOntoTwoFieldKey() begin Expect(Database::"Code Int Two Src", 1, '50103/0'); end;
    [Test]
    procedure MeasuredShapeNotBlank() begin Expect(Database::"Int Code NB Src", 13, '50103/0'); end;
}
"#;

/// The four inside-key cells of corpus PR 1688 read 0 through the assumption; the control keeps main's clean pass; the
/// neighbors keep main's refusal; a NotBlank field in a shape of corpus PR 1546 keeps main's flagged pass.
#[test]
fn issue_8592_inside_key_shapes_read_field_no_zero() {
    let o = run_alone(&[(APP_ID, AppKind::Workspace, SRC)]);
    assert_assumed(
        &o,
        &[
            "FirstOfCodeIntKey",
            "FirstOfCodeIntKeyNotBlank",
            "SecondOfCodeIntKey",
            "WholeCodeKey",
            "MeasuredShapeNotBlank",
        ],
    );
    assert_clean_pass(&o, &["ControlOutsideCodeIntKey"]);
    assert_refused(
        &o,
        &[
            "SecondOfCodeIntKeyNotBlank",
            "FirstOfCodeCodeKey",
            "FirstOfThreeFieldKey",
            "FirstOfCode10IntKey",
            "FirstOfCodeIntKeyOntoTwoFieldKey",
        ],
    );
}

const INT_KEY_ID: &str = "8592b000-0000-4000-8000-000000008592";

const INT_KEY_SRC: &str = r#"
table 50100 "One Code" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "Int Code"
{
    fields { field(1; K1; Integer) { } field(2; K2; Code[20]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}
table 50102 "Code Int"
{
    fields { field(1; K1; Code[20]) { } field(2; K2; Integer) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}
table 50103 "Code Code"
{
    fields { field(1; K1; Code[20]) { } field(2; K2; Code[20]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}
table 50104 "Int Code10"
{
    fields { field(1; K1; Integer) { } field(2; K2; Code[10]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}
table 50105 "Int Int"
{
    fields { field(1; K1; Integer) { } field(2; K2; Integer) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

// The source of corpus PR 1745: primary key one Integer field.
table 50110 "Int Src"
{
    fields
    {
        field(1; Id; Integer) { TableRelation = "Int Code"; }
        field(10; CodeToIntCode; Code[20]) { TableRelation = "Int Code"; }
        field(11; CodeToCodeInt; Code[20]) { TableRelation = "Code Int"; }
        field(12; IntToIntCode; Integer) { TableRelation = "Int Code"; }
        field(13; IntToCodeInt; Integer) { TableRelation = "Code Int"; }
        field(14; Code10ToIntCode; Code[10]) { TableRelation = "Int Code"; }
        field(15; Code10ToCodeInt; Code[10]) { TableRelation = "Code Int"; }
        field(20; ControlOneCode; Code[20]) { TableRelation = "One Code"; }
        field(21; NamedK2; Code[20]) { TableRelation = "Int Code".K2; }
        field(22; CodeToCodeCode; Code[20]) { TableRelation = "Code Code"; }
        field(30; TextToIntCode; Text[30]) { TableRelation = "Int Code"; }
        field(31; Code30ToIntCode; Code[30]) { TableRelation = "Int Code"; }
        field(32; NotBlankCodeToIntCode; Code[20]) { NotBlank = true; TableRelation = "Int Code"; }
        field(33; CodeToIntCode10; Code[20]) { TableRelation = "Int Code10"; }
        field(34; IntToIntInt; Integer) { TableRelation = "Int Int"; }
        field(35; ConstWhereCodeToIntCode; Code[20]) { TableRelation = "Int Code" where(K1 = const(1)); }
        field(36; BigIntToIntCode; BigInteger) { TableRelation = "Int Code"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// Neighbors of the source key: one BigInteger field, two Integer fields, (Integer, Code[20]) with the field in its own key.
table 50111 "BigInt Src"
{
    fields { field(1; Id; BigInteger) { } field(10; CodeToIntCode; Code[20]) { TableRelation = "Int Code"; } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 50112 "Int Int Src"
{
    fields { field(1; Id; Integer) { } field(2; Line; Integer) { } field(10; CodeToIntCode; Code[20]) { TableRelation = "Int Code"; } }
    keys { key(PK; Id, Line) { Clustered = true; } }
}

codeunit 50120 T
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

    [Test]
    procedure CodeToIntCode() begin Expect(Database::"Int Src", 10, '50101/0'); end;
    [Test]
    procedure CodeToCodeInt() begin Expect(Database::"Int Src", 11, '50102/0'); end;
    [Test]
    procedure IntToIntCode() begin Expect(Database::"Int Src", 12, '50101/0'); end;
    [Test]
    procedure IntToCodeInt() begin Expect(Database::"Int Src", 13, '50102/0'); end;
    [Test]
    procedure Code10ToIntCode() begin Expect(Database::"Int Src", 14, '50101/0'); end;
    [Test]
    procedure Code10ToCodeInt() begin Expect(Database::"Int Src", 15, '50102/0'); end;

    [Test]
    procedure ControlOneCode() begin Expect(Database::"Int Src", 20, '50100/0'); end;
    [Test]
    procedure NamedK2() begin Expect(Database::"Int Src", 21, '50101/2'); end;
    [Test]
    procedure CodeToCodeCode() begin Expect(Database::"Int Src", 22, '50103/0'); end;

    [Test]
    procedure KeyFieldToIntCode() begin Expect(Database::"Int Src", 1, '50101/0'); end;
    [Test]
    procedure TextToIntCode() begin Expect(Database::"Int Src", 30, '50101/0'); end;
    [Test]
    procedure Code30ToIntCode() begin Expect(Database::"Int Src", 31, '50101/0'); end;
    [Test]
    procedure NotBlankCodeToIntCode() begin Expect(Database::"Int Src", 32, '50101/0'); end;
    [Test]
    procedure CodeToIntCode10() begin Expect(Database::"Int Src", 33, '50104/0'); end;
    [Test]
    procedure IntToIntInt() begin Expect(Database::"Int Src", 34, '50105/0'); end;
    [Test]
    procedure ConstWhereCodeToIntCode() begin Expect(Database::"Int Src", 35, '50101/0'); end;
    [Test]
    procedure BigIntToIntCode() begin Expect(Database::"Int Src", 36, '50101/0'); end;
    [Test]
    procedure BigIntKeySource() begin Expect(Database::"BigInt Src", 10, '50101/0'); end;
    [Test]
    procedure IntIntKeySource() begin Expect(Database::"Int Int Src", 10, '50101/0'); end;
}
"#;

/// The six no-field cells of corpus PR 1745, and its key-field cell of the Integer key onto (Integer, Code[20]), read 0
/// through the assumption; its controls and an Integer-keyed source onto a (Code[20], Code[20]) key keep main's clean
/// pass; every other shape next to them keeps main's refusal.
#[test]
fn issue_8592_integer_keyed_source_reads_field_no_zero() {
    let o = run_alone(&[(INT_KEY_ID, AppKind::Workspace, INT_KEY_SRC)]);
    assert_assumed(
        &o,
        &[
            "CodeToIntCode",
            "CodeToCodeInt",
            "IntToIntCode",
            "IntToCodeInt",
            "Code10ToIntCode",
            "Code10ToCodeInt",
            // The key field itself: a key-field cell of corpus PR 1745 (FieldTable_KeyField_Integer_NoField_ToIntegerCodeKey).
            "KeyFieldToIntCode",
        ],
    );
    assert_clean_pass(&o, &["ControlOneCode", "NamedK2", "CodeToCodeCode"]);
    assert_refused(
        &o,
        &[
            "TextToIntCode",
            "Code30ToIntCode",
            "NotBlankCodeToIntCode",
            "CodeToIntCode10",
            "IntToIntInt",
            "ConstWhereCodeToIntCode",
            "BigIntToIntCode",
            "BigIntKeySource",
            "IntIntKeySource",
        ],
    );
}
