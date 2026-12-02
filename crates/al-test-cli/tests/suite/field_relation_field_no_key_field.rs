//! al-runner issue 8592: Field.RelationFieldNo of a TableRelation that names a table and no field, when the related field is
//! its table's only key field, in the shapes corpus PR 1745 measured (FieldRelationFieldNoIntKeySource.al, the key-field tests
//! of codeunit 75936) and their control: 0 through the assumption `relation-field-no-key-shapes`, a flagged pass. The shapes
//! next to them keep main's refusal.
//!
//! Needs `System.app` of the pinned build in the artifact cache (`al_testfiles`).

use super::field_extension_package_ids::run;
use super::field_relation_field_no::{assert_assumed, assert_refused};
use al_sema::workspace::AppKind;
const KEY_FIELD_ID: &str = "8592c000-0000-4000-8000-000000008592";

const KEY_FIELD_SRC: &str = r#"
table 50100 "Key Five" { fields { field(1; Desc; Text[30]) { } field(5; No; Integer) { } } keys { key(PK; No) { Clustered = true; } } }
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

// The shapes of corpus PR 1745's key-field cells: the related field is its table's only key field.
table 50110 "IntPK IntCode" { fields { field(1; KeyField; Integer) { TableRelation = "Int Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50111 "IntPK CodeInt" { fields { field(1; KeyField; Integer) { TableRelation = "Code Int"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50112 "IntPK IntCode NB" { fields { field(1; KeyField; Integer) { NotBlank = true; TableRelation = "Int Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50113 "IntPK CodeInt NB" { fields { field(1; KeyField; Integer) { NotBlank = true; TableRelation = "Code Int"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50114 "CodePK IntCode" { fields { field(1; KeyField; Code[20]) { TableRelation = "Int Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50115 "CodePK CodeInt" { fields { field(1; KeyField; Code[20]) { TableRelation = "Code Int"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }

// The probe's control.
table 50120 "IntPK KeyFive" { fields { field(1; KeyField; Integer) { TableRelation = "Key Five"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
// The neighbors.
table 50105 "Key One" { fields { field(1; No; Integer) { } field(5; Desc; Text[30]) { } } keys { key(PK; No) { Clustered = true; } } }
table 50118 "IntPK KeyOne" { fields { field(1; KeyField; Integer) { TableRelation = "Key One"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50119 "IntPK KeyFive NB" { fields { field(1; KeyField; Integer) { NotBlank = true; TableRelation = "Key Five"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50121 "BigIntPK IntCode" { fields { field(1; KeyField; BigInteger) { TableRelation = "Int Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50122 "Code10PK IntCode" { fields { field(1; KeyField; Code[10]) { TableRelation = "Int Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50123 "TextPK IntCode" { fields { field(1; KeyField; Text[30]) { TableRelation = "Int Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50124 "CodePK IntCode NB" { fields { field(1; KeyField; Code[20]) { NotBlank = true; TableRelation = "Int Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50125 "IntPK IntCode Where" { fields { field(1; KeyField; Integer) { TableRelation = "Int Code" where(K1 = const(1)); } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50126 "IntPK IntCode10" { fields { field(1; KeyField; Integer) { TableRelation = "Int Code10"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50127 "CodePK CodeCode" { fields { field(1; KeyField; Code[20]) { TableRelation = "Code Code"; } field(2; Info; Text[30]) { } } keys { key(PK; KeyField) { Clustered = true; } } }
table 50128 "IntCodePK First" { fields { field(1; KeyField; Integer) { TableRelation = "Int Code"; } field(2; Second; Code[20]) { } } keys { key(PK; KeyField, Second) { Clustered = true; } } }
table 50129 "IntIntPK First" { fields { field(1; KeyField; Integer) { TableRelation = "Int Code"; } field(2; Second; Integer) { } } keys { key(PK; KeyField, Second) { Clustered = true; } } }

codeunit 50130 T
{
    Subtype = Test;

    local procedure Expect(TableNo: Integer; Expected: Text)
    var
        F: Record Field;
    begin
        F.Get(TableNo, 1);
        if Format(F.RelationTableNo) + '/' + Format(F.RelationFieldNo) <> Expected then
            Error('row %1/%2, expected %3', F.RelationTableNo, F.RelationFieldNo, Expected);
    end;

    [Test]
    procedure IntKeyToIntCode() begin Expect(Database::"IntPK IntCode", '50101/0'); end;
    [Test]
    procedure IntKeyToCodeInt() begin Expect(Database::"IntPK CodeInt", '50102/0'); end;
    [Test]
    procedure IntKeyNotBlankToIntCode() begin Expect(Database::"IntPK IntCode NB", '50101/0'); end;
    [Test]
    procedure IntKeyNotBlankToCodeInt() begin Expect(Database::"IntPK CodeInt NB", '50102/0'); end;
    [Test]
    procedure CodeKeyToIntCode() begin Expect(Database::"CodePK IntCode", '50101/0'); end;
    [Test]
    procedure CodeKeyToCodeInt() begin Expect(Database::"CodePK CodeInt", '50102/0'); end;

    [Test]
    procedure IntKeyToKeyFive() begin Expect(Database::"IntPK KeyFive", '50100/0'); end;
    [Test]
    procedure IntKeyToKeyOne() begin Expect(Database::"IntPK KeyOne", '50105/0'); end;
    [Test]
    procedure IntKeyNotBlankToKeyFive() begin Expect(Database::"IntPK KeyFive NB", '50100/0'); end;
    [Test]
    procedure BigIntKeyToIntCode() begin Expect(Database::"BigIntPK IntCode", '50101/0'); end;
    [Test]
    procedure Code10KeyToIntCode() begin Expect(Database::"Code10PK IntCode", '50101/0'); end;
    [Test]
    procedure TextKeyToIntCode() begin Expect(Database::"TextPK IntCode", '50101/0'); end;
    [Test]
    procedure CodeKeyNotBlankToIntCode() begin Expect(Database::"CodePK IntCode NB", '50101/0'); end;
    [Test]
    procedure IntKeyConstWhereToIntCode() begin Expect(Database::"IntPK IntCode Where", '50101/0'); end;
    [Test]
    procedure IntKeyToIntCode10() begin Expect(Database::"IntPK IntCode10", '50104/0'); end;
    [Test]
    procedure CodeKeyToCodeCode() begin Expect(Database::"CodePK CodeCode", '50103/0'); end;
    [Test]
    procedure FirstOfIntCodeKeyToIntCode() begin Expect(Database::"IntCodePK First", '50101/0'); end;
    [Test]
    procedure FirstOfIntIntKeyToIntCode() begin Expect(Database::"IntIntPK First", '50101/0'); end;
}
"#;

/// The six key-field cells of corpus PR 1745 and their control (an Integer key onto one Integer key field) read 0 through
/// the assumption; every other shape next to them keeps main's refusal.
#[test]
fn issue_8592_only_key_field_reads_field_no_zero() {
    let o = run(&[(KEY_FIELD_ID, AppKind::Workspace, KEY_FIELD_SRC)]);
    assert_assumed(
        &o,
        &[
            "IntKeyToIntCode",
            "IntKeyToCodeInt",
            "IntKeyNotBlankToIntCode",
            "IntKeyNotBlankToCodeInt",
            "CodeKeyToIntCode",
            "CodeKeyToCodeInt",
            "IntKeyToKeyFive",
        ],
    );
    assert_refused(
        &o,
        &[
            "IntKeyToKeyOne",
            "IntKeyNotBlankToKeyFive",
            "BigIntKeyToIntCode",
            "Code10KeyToIntCode",
            "TextKeyToIntCode",
            "CodeKeyNotBlankToIntCode",
            "IntKeyConstWhereToIntCode",
            "IntKeyToIntCode10",
            "CodeKeyToCodeCode",
            "FirstOfIntCodeKeyToIntCode",
            "FirstOfIntIntKeyToIntCode",
        ],
    );
}
