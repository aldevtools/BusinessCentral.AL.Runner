//! al-runner issue 9803: Field.RelationFieldNo of a TableRelation that names a table and no field, for the source-field classes,
//! lengths and types and the target keys corpus PR 1750 measured (FieldRelationFieldNoSourceLengths.al at 409a8101): 0 through
//! the assumption `relation-field-no-source-lengths`, a flagged pass. The shapes next to them keep main's refusal.
//!
//! Needs `System.app` of the pinned build in the artifact cache (`al_testfiles`).

use super::field_extension_package_ids::run;
use super::field_relation_field_no::{assert_assumed_by, assert_clean_pass, assert_refused};
use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppKind;

const APP_ID: &str = "9803a000-0000-4000-8000-000000009803";

const SRC: &str = r#"
table 50100 "T Code10" { fields { field(1; Code; Code[10]) { } field(2; Name; Text[50]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "T Code20" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50102 "T Text50" { fields { field(1; Name; Text[50]) { } } keys { key(PK; Name) { Clustered = true; } } }
table 50103 "T Two Code10" { fields { field(1; A; Code[10]) { } field(2; B; Code[10]) { } } keys { key(PK; A, B) { Clustered = true; } } }
table 50104 "T Integer" { fields { field(1; No; Integer) { } } keys { key(PK; No) { Clustered = true; } } }

table 50110 "Src"
{
    fields
    {
        field(1; "Primary Key"; Code[10]) { }
        field(10; FF2048NoValidate; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; ValidateTableRelation = false; }
        field(11; FF2048; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        field(12; FF250; Code[250]) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        field(13; FF30; Code[30]) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        field(14; FF10; Code[10]) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        field(15; FF20; Code[20]) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        field(16; Normal50; Code[50]) { TableRelation = "T Code10"; }
        field(17; Normal30NoValidate; Code[30]) { TableRelation = "T Code10"; ValidateTableRelation = false; }
        field(18; FF2048ToCode20; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code20"; }
        field(19; FF2048ToText50; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Text50"; }
        field(20; FFText100; Text[100]) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        field(22; FF2048ToTwoCode10; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Two Code10"; }
        field(23; FF2048Where; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10" where(Name = const('X')); }
        field(24; Normal2048; Code[2048]) { TableRelation = "T Code10"; }
        field(25; FF2048Named; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10".Code; }
        field(26; FFInteger; Integer) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        // Neighbors: not measured.
        field(30; Normal50Where; Code[50]) { TableRelation = "T Code10" where(Name = const('X')); }
        field(31; FF2048TwoWheres; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10" where(Name = const('X'), Code = const('Y')); }
        field(32; FF2048FilterWhere; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10" where(Name = filter('X*')); }
        field(33; FF40; Code[40]) { FieldClass = FlowFilter; TableRelation = "T Code10"; }
        field(34; FF2048ToInteger; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Integer"; }
        field(35; FFText100ToCode20; Text[100]) { FieldClass = FlowFilter; TableRelation = "T Code20"; }
        field(36; FFIntegerWhere; Integer) { FieldClass = FlowFilter; TableRelation = "T Code10" where(Name = const('X')); }
        field(37; Normal20; Code[20]) { TableRelation = "T Code10"; }
        field(38; Normal2048ToCode20; Code[2048]) { TableRelation = "T Code20"; }
        field(39; FF2048NotBlank; Code[2048]) { FieldClass = FlowFilter; NotBlank = true; TableRelation = "T Code10"; }
        field(40; FF2048Pending; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; ObsoleteState = Pending; ObsoleteReason = 'x'; }
        field(41; NormalText100; Text[100]) { TableRelation = "T Code10"; }
        field(42; NormalInteger; Integer) { TableRelation = "T Code10"; }
    }
    keys { key(PK; "Primary Key") { Clustered = true; } }
}

table 50111 "Src Key20"
{
    fields { field(1; K; Code[20]) { } field(10; FF2048; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; } }
    keys { key(PK; K) { Clustered = true; } }
}

table 50112 "Src Related Key"
{
    fields { field(1; K; Code[10]) { TableRelation = "T Code20"; } field(10; FF2048; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; } }
    keys { key(PK; K) { Clustered = true; } }
}

table 50113 "Src Two Key"
{
    fields { field(1; K; Code[10]) { } field(2; L; Code[10]) { } field(10; FF2048; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; } }
    keys { key(PK; K, L) { Clustered = true; } }
}

table 50114 "Src Int Key"
{
    fields { field(1; K; Integer) { } field(10; FF2048; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; } }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 50115 "Src Ext" extends Src
{
    fields { field(50115; ExtFF2048; Code[2048]) { FieldClass = FlowFilter; TableRelation = "T Code10"; } }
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

    local procedure Read(TableNo: Integer; FieldNo: Integer)
    var
        F: Record Field;
    begin
        F.Get(TableNo, FieldNo);
        if F.RelationFieldNo = 0 then;
    end;

    [Test] procedure FF2048NoValidate() begin Expect(Database::Src, 10, '50100/0'); end;
    [Test] procedure FF2048() begin Expect(Database::Src, 11, '50100/0'); end;
    [Test] procedure FF250() begin Expect(Database::Src, 12, '50100/0'); end;
    [Test] procedure FF30() begin Expect(Database::Src, 13, '50100/0'); end;
    [Test] procedure FF20() begin Expect(Database::Src, 15, '50100/0'); end;
    [Test] procedure Normal50() begin Expect(Database::Src, 16, '50100/0'); end;
    [Test] procedure Normal30NoValidate() begin Expect(Database::Src, 17, '50100/0'); end;
    [Test] procedure Normal2048() begin Expect(Database::Src, 24, '50100/0'); end;
    [Test] procedure FF2048ToCode20() begin Expect(Database::Src, 18, '50101/0'); end;
    [Test] procedure FF2048ToText50() begin Expect(Database::Src, 19, '50102/0'); end;
    [Test] procedure FF2048ToTwoCode10() begin Expect(Database::Src, 22, '50103/0'); end;
    [Test] procedure FFText100() begin Expect(Database::Src, 20, '50100/0'); end;
    [Test] procedure FFInteger() begin Expect(Database::Src, 26, '50100/0'); end;
    [Test] procedure FF2048Where() begin Expect(Database::Src, 23, '50100/0'); end;

    // Pinned before this change, the same on main: a Code[10] FlowFilter onto the Code[10] key; a named key field.
    [Test] procedure ControlFF10() begin Expect(Database::Src, 14, '50100/0'); end;
    [Test] procedure ControlNamed() begin Expect(Database::Src, 25, '50100/1'); end;

    // Not measured: a read of RelationFieldNo refuses.
    [Test] procedure Normal50Where() begin Read(Database::Src, 30); end;
    [Test] procedure FF2048TwoWheres() begin Read(Database::Src, 31); end;
    [Test] procedure FF2048FilterWhere() begin Read(Database::Src, 32); end;
    [Test] procedure FF40() begin Read(Database::Src, 33); end;
    [Test] procedure FF2048ToInteger() begin Read(Database::Src, 34); end;
    [Test] procedure FFText100ToCode20() begin Read(Database::Src, 35); end;
    [Test] procedure FFIntegerWhere() begin Read(Database::Src, 36); end;
    [Test] procedure Normal20() begin Read(Database::Src, 37); end;
    [Test] procedure Normal2048ToCode20() begin Read(Database::Src, 38); end;
    [Test] procedure FF2048NotBlank() begin Read(Database::Src, 39); end;
    [Test] procedure FF2048Pending() begin Read(Database::Src, 40); end;
    [Test] procedure NormalText100() begin Read(Database::Src, 41); end;
    [Test] procedure NormalInteger() begin Read(Database::Src, 42); end;
    [Test] procedure SourceKeyCode20() begin Read(Database::"Src Key20", 10); end;
    [Test] procedure SourceKeyRelated() begin Read(Database::"Src Related Key", 10); end;
    [Test] procedure SourceKeyTwoFields() begin Read(Database::"Src Two Key", 10); end;
    [Test] procedure SourceKeyInteger() begin Read(Database::"Src Int Key", 10); end;
    [Test] procedure ExtensionField() begin Read(Database::Src, 50115); end;
}
"#;

#[test]
fn issue_9803_source_lengths_read_field_no_zero() {
    let o = run(&[(APP_ID, AppKind::Workspace, SRC)]);
    assert_assumed_by(
        &o,
        &[
            "FF2048NoValidate",
            "FF2048",
            "FF250",
            "FF30",
            "FF20",
            "Normal50",
            "Normal30NoValidate",
            "Normal2048",
            "FF2048ToCode20",
            "FF2048ToText50",
            "FF2048ToTwoCode10",
            "FFText100",
            "FFInteger",
            "FF2048Where",
        ],
        Assumption::RelationFieldNoSourceLengths,
    );
    assert_clean_pass(&o, &["ControlFF10", "ControlNamed"]);
    assert_refused(
        &o,
        &[
            "Normal50Where",
            "FF2048TwoWheres",
            "FF2048FilterWhere",
            "FF40",
            "FF2048ToInteger",
            "FFText100ToCode20",
            "FFIntegerWhere",
            "Normal20",
            "Normal2048ToCode20",
            "FF2048NotBlank",
            "FF2048Pending",
            "NormalText100",
            "NormalInteger",
            "SourceKeyCode20",
            "SourceKeyRelated",
            "SourceKeyTwoFields",
            "SourceKeyInteger",
            "ExtensionField",
        ],
    );
}
