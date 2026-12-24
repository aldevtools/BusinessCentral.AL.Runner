//! al-runner issue 10396: Field.RelationFieldNo of a TableRelation that names a table and no field (`WithoutField`): 0 through
//! the assumption `relation-field-no-without-field` where a measured family holds every fact of the read, main's answer
//! everywhere else (owner's decision on PR 10861, 2026-12-18). The measured cells are the awaited cases of the entry.
//!
//! Needs `System.app` of the pinned build in the artifact cache (`al_testfiles`).

use super::field_extension_package_ids::run_alone;
use super::field_relation_field_no::{assert_assumed, assert_assumed_by, assert_clean_pass, assert_refused, outcome};
use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppKind;
use al_test_cli::report::Outcome;

const APP_ID: &str = "10396a00-0000-4000-8000-000000010396";
const OTHER_ID: &str = "10396b00-0000-4000-8000-000000010396";

const OTHER: &str = r#"
table 50100 "Bin" { fields { field(1; Code; Code[20]) { } field(2; Name; Text[50]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50101 "Old Bin" { ObsoleteState = Pending; ObsoleteReason = 'x'; fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50102 "Hidden Bin" { Access = Internal; fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50103 "Shelf"
{
    fields { field(1; No; Code[20]) { } field(2; NoRelation; Code[20]) { } field(3; BinCode; Code[20]) { TableRelation = Bin; } field(4; ShortNoRelation; Code[10]) { } field(5; LongNoRelation; Code[20]) { } field(6; NoRelationWhere; Code[20]) { } field(7; BinThenCondition; Code[20]) { TableRelation = Bin; } field(8; BinTwice; Code[20]) { TableRelation = Bin; } field(9; NothingTwice; Code[20]) { } field(10; PendingMoveThenCondition; Code[20]) { ObsoleteState = PendingMove; ObsoleteReason = 'x'; TableRelation = Bin; } field(11; CrmThenCondition; Guid) { TableRelation = "Crm Bin"; } }
    keys { key(PK; No) { Clustered = true; } }
}
table 50104 "Old Shelf" { ObsoleteState = Pending; ObsoleteReason = 'x'; fields { field(1; No; Code[20]) { } } keys { key(PK; No) { Clustered = true; } } }
table 50106 "Gone Bin" { ObsoleteState = Moved; ObsoleteReason = 'x'; MovedTo = '10396c00-0000-4000-8000-000000010396'; fields { field(1; Code; Code[20]) { } field(2; BoxRef; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50107 "Crm Bin" { TableType = CRM; ExternalName = 'bin'; fields { field(1; Id; Guid) { ExternalName = 'binid'; ExternalType = 'Uniqueidentifier'; } } keys { key(PK; Id) { Clustered = true; } } }
table 50105 "Own Shelf" { fields { field(1; No; Code[20]) { } field(2; HiddenRef; Code[10]) { TableRelation = "Hidden Bin"; } } keys { key(PK; No) { Clustered = true; } } }
"#;

const SRC: &str = r#"
table 50120 "Box" { fields { field(1; Code; Code[20]) { } field(2; Name; Text[50]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50121 "Old Box" { ObsoleteState = Pending; ObsoleteReason = 'x'; fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50125 "Hidden Box" { Access = Internal; fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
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
        // The base cell of corpus PR 2274 (FieldRelationFieldNoOtherApp.al:410, a Code[20] field outside its key onto a Public
        // table of another app keyed by one Code[20] field): the readers and the mark tests read this field.
        field(14; CodeToBin; Code[20]) { TableRelation = Bin; }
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
        field(38; FilterBranch; Code[20]) { TableRelation = if (Kind = filter(A | B)) Box; }
        field(29; MediaSetToBox; MediaSet) { TableRelation = Box; }
        field(36; GoneBin; Code[20]) { TableRelation = "Gone Bin"; }
        field(37; CrmBin; Guid) { TableRelation = "Crm Bin"; }
        field(30; OldBoxPinned; Code[20]) { TableRelation = "Old Box"; }
        field(31; UnreadWherePinned; Code[20]) { TableRelation = Box where(Name = filter('<>''')); }
        field(32; OldBoxLength; Code[10]) { TableRelation = "Old Box"; }
        field(33; UnreadWhereLength; Code[10]) { TableRelation = Box where(Name = filter('<>''')); }
        field(34; TwoWheresOneUnread; Code[10]) { TableRelation = Box where(Name = filter('<>'''), Code = const('Y')); }
        field(35; TwoWheresOneUnreadPinned; Code[20]) { TableRelation = Box where(Name = filter('<>'''), Code = const('Y')); }
    }
    keys { key(PK; No, Line) { Clustered = true; } }
}

tableextension 50140 "Shelf Ext" extends Shelf
{
    fields
    {
        field(50140; ExtBox; Code[10]) { TableRelation = Box; }
        field(50143; ExtHiddenBox; Code[20]) { TableRelation = "Hidden Box"; }
        field(50144; ExtBin; Code[20]) { TableRelation = Bin; }
        modify(NoRelation) { TableRelation = Box; }
        modify(BinCode) { TableRelation = Box; }
        modify(ShortNoRelation) { TableRelation = Bin; }
        modify(LongNoRelation) { TableRelation = Bin; }
        modify(NoRelationWhere) { TableRelation = Box where(Name = const('X')); }
        modify(BinThenCondition) { TableRelation = if (No = const('A')) Box; }
        modify(BinTwice) { TableRelation = Box; }
        modify(NothingTwice) { TableRelation = Box; }
        modify(PendingMoveThenCondition) { TableRelation = if (No = const('A')) Box; }
        modify(CrmThenCondition) { TableRelation = if (No = const('A')) "Crm Bin"; }
    }
}
tableextension 50142 "Shelf Ext Two" extends Shelf { fields { modify(BinTwice) { TableRelation = Box; } modify(NothingTwice) { TableRelation = Box; } } }
tableextension 50141 "Old Shelf Ext" extends "Old Shelf" { fields { field(50141; ExtBox; Code[10]) { TableRelation = Box; } } }

table 50150 "Own Parcel" { fields { field(1; No; Code[20]) { } field(2; Short; Code[10]) { } field(3; ShortWhere; Code[10]) { } field(4; BinThenWhere; Code[20]) { TableRelation = Bin; } field(5; WhereThenBox; Code[20]) { TableRelation = Bin where(Name = const('X')); } field(6; Long; Code[20]) { } } keys { key(PK; No) { Clustered = true; } } }
tableextension 50151 "Own Parcel Ext" extends "Own Parcel" { fields { modify(Short) { TableRelation = Box; } modify(ShortWhere) { TableRelation = Box where(Name = const('X')); } modify(BinThenWhere) { TableRelation = Box where(Name = const('X')); } modify(WhereThenBox) { TableRelation = Box; } modify(Long) { TableRelation = Box; } } }
table 50124 "Gone Parcel" { ObsoleteState = Removed; ObsoleteReason = 'x'; fields { field(1; No; Code[20]) { } field(2; BinRef; Code[20]) { TableRelation = Bin; } } keys { key(PK; No) { Clustered = true; } } }

// A shape of corpus PR 1745 next to an obsolete related table.
table 50123 "Old Pair" { ObsoleteState = Pending; ObsoleteReason = 'x'; fields { field(1; No; Integer) { } field(2; Code; Code[20]) { } } keys { key(PK; No, Code) { Clustered = true; } } }
table 50152 "Int Parcel" { fields { field(1; Id; Integer) { } field(2; OldPair; Code[10]) { TableRelation = "Old Pair"; } field(3; OldPairLength; Code[30]) { TableRelation = "Old Pair"; } } keys { key(PK; Id) { Clustered = true; } } }

// Keeps a copy of RelationFieldNo under its number, in a table that is not the Field table.
table 50153 "Copy" { fields { field(1; Id; Integer) { } field(21; RelTable; Integer) { } field(22; RelField; Integer) { } field(30; MaxRelField; Integer) { FieldClass = FlowField; CalcFormula = max(Field.RelationFieldNo where(TableNo = const(50130), "No." = const(14))); } } keys { key(PK; Id) { Clustered = true; } } }

// Exports the RelationFieldNo of the rows of a temporary Field table.
table 50154 "Rfn Out" { TableType = Temporary; fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
xmlport 50155 "Rfn Export"
{
    Direction = Export;
    Format = Xml;
    schema { textelement(Root) { tableelement(FieldRow; Field) { UseTemporary = true; fieldelement(Rel; FieldRow.RelationFieldNo) { } } } }

    procedure AddCopyUnderAnotherKey(var Source: Record Field)
    begin
        FieldRow := Source;
        FieldRow."No." := 9999;
        FieldRow.Insert();
    end;
}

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
    [Test] procedure ExtensionFieldOntoTheHostApp() begin Expect(Database::Shelf, 50144, '50100/0'); end;
    [Test] procedure InternalTableOfTheSameApp() begin Expect(Database::"Own Shelf", 2, '50102/0'); end;

    // The columns next to RelationFieldNo do not rest on the rule.
    [Test] procedure ReadsTableNoOnly() var F: Record Field; begin F.Get(Database::Parcel, 11); if F.RelationTableNo <> 50100 then Error('table %1', F.RelationTableNo); end;
    [Test] procedure ReadsFieldNameOnly() var F: Record Field; begin F.Get(Database::Parcel, 11); if F.FieldName <> 'TextToBin' then Error('name %1', F.FieldName); end;
    // Without field 38 (FilterBranch), whose RelationTableNo rests on `relation-columns-filter-branch`.
    [Test] procedure FindsByTableNoOnly() var F: Record Field; begin F.SetRange(TableNo, Database::Parcel); F.SetFilter("No.", '<>38'); F.SetRange(RelationTableNo, 50100); if not F.FindSet() then Error('none'); repeat if F.FieldName = '' then Error('blank'); until F.Next() = 0; if F.Count() = 0 then Error('none'); end;
    [Test] procedure CopiesRowReadsNameOnly() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 11); Temp.TransferFields(F, true); Temp.Insert(); if Temp.FieldName <> 'TextToBin' then Error('name %1', Temp.FieldName); end;

    // Every way to its value does.
    [Test] procedure FiltersOnFieldNo() var F: Record Field; begin F.SetRange(TableNo, Database::Parcel); F.SetRange("No.", 14); F.SetRange(RelationFieldNo, 0); if F.Count() <> 1 then Error('count %1', F.Count()); end;
    [Test] procedure FiltersFieldNoOut() var F: Record Field; begin F.SetRange(TableNo, Database::Parcel); F.SetRange("No.", 14); F.SetFilter(RelationFieldNo, '<>0'); if not F.IsEmpty() then Error('found'); end;
    [Test] procedure ReadsAfterFindFirst() var F: Record Field; begin F.SetRange(TableNo, Database::Parcel); F.SetRange("No.", 14); F.FindFirst(); if F.RelationFieldNo <> 0 then Error('field %1', F.RelationFieldNo); end;
    [Test] procedure ReadsWithLoadFields() var F: Record Field; begin F.SetLoadFields(FieldName); F.Get(Database::Parcel, 14); if F.RelationFieldNo <> 0 then Error('field %1', F.RelationFieldNo); end;
    [Test] procedure SumsCopyOfRow() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp.Insert(); Temp.CalcSums(RelationFieldNo); end;
    [Test] procedure FlowFieldOverRow() var C: Record Copy; begin C.CalcFields(MaxRelField); if C.MaxRelField <> 0 then Error('field %1', C.MaxRelField); end;
    [Test] procedure ReadsCopyOfRow() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp.Insert(); Temp.FindFirst(); if Temp.RelationFieldNo <> 0 then Error('field %1', Temp.RelationFieldNo); end;
    [Test] procedure FiltersCopyOfRow() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp.TransferFields(F, true); Temp.Insert(); Temp.SetRange(RelationFieldNo, 0); if Temp.IsEmpty() then Error('none'); end;
    [Test] procedure TransfersToOtherTable() var F: Record Field; C: Record Copy; begin F.Get(Database::Parcel, 14); C.TransferFields(F, false); if C.RelField <> 0 then Error('field %1', C.RelField); end;
    [Test] procedure TestFieldOnCopy() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp.TestField(RelationFieldNo, 0); end;
    [Test] procedure FieldRefOnCopy() var F: Record Field; Temp: Record Field temporary; R: RecordRef; N: Integer; begin F.Get(Database::Parcel, 14); Temp := F; R.GetTable(Temp); N := R.Field(22).Value; if N <> 0 then Error('field %1', N); end;

    [Test] procedure FormatsCopyOfRow() var Temp: Record Field temporary; begin Temp.TableNo := Database::Parcel; Temp."No." := 14; if Format(Temp) = '' then Error('blank'); end;
    [Test] procedure TransfersRowAndReads() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp.TransferFields(F); Temp.Insert(); Temp.Get(Database::Parcel, 14); if Temp.RelationFieldNo <> 0 then Error('field %1', Temp.RelationFieldNo); end;
    // The mark goes with the value, not with the key (review of PR 10861, round 3, HIGH 3). A zero AL wrote is clean, also
    // under the key of a field whose relation names no field; a copy keeps the mark under another key.
    [Test] procedure WrittenZeroUnderTheKey() var Temp: Record Field temporary; begin Temp.TableNo := Database::Parcel; Temp."No." := 14; Temp.RelationFieldNo := 0; Temp.Insert(); Temp.Get(Database::Parcel, 14); if Temp.RelationFieldNo <> 0 then Error('field %1', Temp.RelationFieldNo); end;
    [Test] procedure CopyUnderAnotherKey() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp."No." := 9999; Temp.Insert(); Temp.Get(Database::Parcel, 9999); if Temp.RelationFieldNo <> 0 then Error('field %1', Temp.RelationFieldNo); end;
    [Test] procedure ModifiedCopyReads() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp.Insert(); Temp.RelationFieldNo := 0; Temp.Modify(); Temp.Get(Database::Parcel, 14); if Temp.RelationFieldNo <> 0 then Error('field %1', Temp.RelationFieldNo); end;
    [Test] procedure RenamedCopyReads() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp.Insert(); Temp.Rename(Database::Parcel, 9999); Temp.Get(Database::Parcel, 9999); if Temp.RelationFieldNo <> 0 then Error('field %1', Temp.RelationFieldNo); end;
    [Test] procedure ScanExcludesCopiedRow() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp.Insert(); Temp.Init(); Temp.TableNo := Database::Parcel; Temp."No." := 9999; Temp.Insert(); Temp.SetRange(TableNo, Database::Parcel); Temp.SetRange("No.", 9999); Temp.SetRange(RelationFieldNo, 0); if Temp.IsEmpty() then Error('none'); end;
    [Test] procedure ScanKeepsCopiedRow() var F: Record Field; Temp: Record Field temporary; begin F.Get(Database::Parcel, 14); Temp := F; Temp.Insert(); Temp.Init(); Temp.TableNo := Database::Parcel; Temp."No." := 9999; Temp.Insert(); Temp.SetRange("No.", 14); Temp.SetRange(RelationFieldNo, 0); if Temp.IsEmpty() then Error('none'); end;
    [Test] procedure SumsWrittenRowOnly() var Temp: Record Field temporary; begin Temp.TableNo := Database::Parcel; Temp."No." := 14; Temp.Insert(); Temp.CalcSums(RelationFieldNo); if Temp.RelationFieldNo <> 0 then Error('sum %1', Temp.RelationFieldNo); end;
    [Test] procedure ExportsCopyUnderAnotherKey() var F: Record Field; X: XmlPort "Rfn Export"; B: Record "Rfn Out"; O: OutStream; begin F.Get(Database::Parcel, 14); X.AddCopyUnderAnotherKey(F); B.Data.CreateOutStream(O); X.SetDestination(O); X.Export(); end;
    // Rests on the entry of the readers too.
    [Test] procedure FieldRefAfterGetTable() var F: Record Field; R: RecordRef; N: Integer; begin F.Get(Database::Parcel, 14); R.GetTable(F); N := R.Field(22).Value; if N <> 0 then Error('field %1', N); end;

    // Within one app.
    [Test] procedure OneAppModifyWithWhere() begin Expect(Database::"Own Parcel", 3, '50120/0'); end;
    [Test] procedure OneAppObsoleteRelatedPinned() begin Expect(Database::Parcel, 30, '50121/0'); end;
    [Test] procedure OneAppUnreadWherePinned() begin Expect(Database::Parcel, 31, '50120/0'); end;
    [Test] procedure OneAppObsoleteRelated() begin Expect(Database::Parcel, 32, '50121/0'); end;
    [Test] procedure OneAppTwoWheresOneUnread() begin Expect(Database::Parcel, 34, '50120/0'); end;
    [Test] procedure OneAppTwoWheresOneUnreadPinned() begin Expect(Database::Parcel, 35, '50120/0'); end;
    [Test] procedure OneAppObsoleteRelatedMeasuredKeys() begin Expect(Database::"Int Parcel", 2, '50123/0'); end;
    [Test] procedure OneAppObsoleteRelatedMeasuredKeysOtherLength() begin Expect(Database::"Int Parcel", 3, '50123/0'); end;
    [Test] procedure DependentModifyGivesRelation() begin Expect(Database::Shelf, 4, '50100/0'); end;
    [Test] procedure DependentModifyGivesPinnedRelation() begin Expect(Database::Shelf, 5, '50100/0'); end;
    [Test] procedure OneAppUnreadWhere() begin Expect(Database::Parcel, 33, '50120/0'); end;
    [Test] procedure OneAppModifyGivesRelation() begin Expect(Database::"Own Parcel", 2, '50120/0'); end;
    [Test] procedure OneAppModifyGivesPinnedRelation() begin Expect(Database::"Own Parcel", 6, '50120/0'); end;

    // Pinned.
    [Test] procedure NamedField() begin Expect(Database::Parcel, 12, '50100/2'); end;
    [Test] procedure Conditional() begin Expect(Database::Parcel, 13, '0/0'); end;

    // The base relation stays, whatever the modify adds; with a condition at its end RelationTableNo rests on the entry too.
    [Test] procedure ModifyAddsToRelation() begin Expect(Database::Shelf, 3, '50100/0'); end;
    [Test] procedure ModifyAddsACondition() begin Expect(Database::Shelf, 7, '50100/0'); end;
    [Test] procedure ModifyAddsAConditionTableNo() var F: Record Field; begin F.Get(Database::Shelf, 7); if F.RelationTableNo <> 50100 then Error('table %1', F.RelationTableNo); end;
    // A conditional modify() over a shape no cell measures: main refuses the row, RelationTableNo too (review of PR 10861, round 3,
    // HIGH 1).
    [Test] procedure PendingMoveFieldModifyAddsAConditionTableNo() var F: Record Field; begin F.Get(Database::Shelf, 10); if F.RelationTableNo = 0 then Error('table 0'); end;
    [Test] procedure CrmTargetModifyAddsAConditionTableNo() var F: Record Field; begin F.Get(Database::Shelf, 11); if F.RelationTableNo = 0 then Error('table 0'); end;

    // Read by corpus PR 2324.
    [Test] procedure MediaSetSource() begin Expect(Database::Parcel, 29, '50120/0'); end;
    [Test] procedure ModifyAddsAWhere() begin Expect(Database::"Own Parcel", 4, '50100/0'); end;
    [Test] procedure ModifyAddsToAWhere() begin Expect(Database::"Own Parcel", 5, '50100/0'); end;
    [Test] procedure RemovedSourceOntoOtherApp() begin Expect(50124, 2, '50100/0'); end;

    // A fact without a cell.
    [Test] procedure OneFilterBranch() var F: Record Field; begin F.Get(Database::Parcel, 38); if (F.RelationTableNo <> 0) or (F.RelationFieldNo <> 0) then Error('%1/%2', F.RelationTableNo, F.RelationFieldNo); end;
    [Test] procedure MovedRelatedOfOtherApp() begin Expect(Database::Parcel, 36, '50106/0'); end;
    [Test] procedure ExternalRelated() begin Expect(Database::Parcel, 37, '50107/0'); end;
    [Test] procedure ModifyWithWhere() begin Expect(Database::Shelf, 6, '50120/0'); end;
    [Test] procedure TwoExtensionsModifyAFieldWithoutARelation() begin Expect(Database::Shelf, 9, '50120/0'); end;
    [Test] procedure TwoExtensionsModify() begin Expect(Database::Shelf, 8, '50100/0'); end;
    [Test] procedure InternalRelatedOfOtherApp() begin Expect(Database::Parcel, 24, '50102/0'); end;
    [Test] procedure InternalRelatedOfTheExtensionsApp() begin Expect(Database::Shelf, 50143, '50125/0'); end;

    // Read by corpus PR 2287.
    [Test] procedure TwoWheres() begin Expect(Database::Parcel, 20, '50100/0'); end;
    [Test] procedure BigIntegerSource() begin Expect(Database::Parcel, 21, '50120/0'); end;
    [Test] procedure GuidSource() begin Expect(Database::Parcel, 22, '50100/0'); end;
    [Test] procedure ObsoleteRelatedOfOtherApp() begin Expect(Database::Parcel, 23, '50101/0'); end;
    [Test] procedure UnreadWhereOntoOtherApp() begin Expect(Database::Parcel, 25, '50100/0'); end;
    [Test] procedure ObsoleteField() begin Expect(Database::Parcel, 26, '50100/0'); end;
    [Test] procedure DisabledField() begin Expect(Database::Parcel, 27, '50100/0'); end;
    [Test] procedure OwnTable() begin Expect(Database::Parcel, 28, '50130/0'); end;
    [Test] procedure ObsoleteSourceOfOtherApp() begin Expect(Database::"Old Shelf", 50141, '50120/0'); end;
    [Test] procedure ModifyGivesRelation() begin Expect(Database::Shelf, 2, '50120/0'); end;
}
"#;

#[test]
fn issue_10396_relation_without_field_reads_field_no_zero() {
    let o = run_alone(&[(OTHER_ID, AppKind::Workspace, OTHER), (APP_ID, AppKind::Workspace, SRC)]);
    // A measured family holds every fact of the read (`field_relation/families.rs`), or main's flagged shape
    // (OneAppObsoleteRelatedMeasuredKeys, `field_relation/main_shapes.rs`).
    assert_assumed(
        &o,
        &[
            "InternalRelatedOfTheExtensionsApp",
            "ModifyWithWhere",
            "ModifyAddsToRelation",
            // A conditional modify() on a base relation keeps the base table and field 0, measured on BC 28.5
            // (FieldRelationFieldNoCellsTests.al:296-297 and :330-331 `adds_*_if`, `adds_*_ifconst`, corpus commit acb64a55a492).
            "ModifyAddsACondition",
            "ModifyAddsAConditionTableNo",
            "ModifyGivesRelation",
            "ObsoleteRelatedOfOtherApp",
            "DependentModifyGivesRelation",
            "ExtensionFieldOntoTheHostApp",
            "OneAppObsoleteRelatedMeasuredKeys",
            "TwoWheres",
            "BigIntegerSource",
            "GuidSource",
            "ObsoleteField",
            "DisabledField",
            "MediaSetSource",
            "ModifyAddsAWhere",
            "RemovedSourceOntoOtherApp",
            // The readers of field 14, which the base family of corpus PR 2274 holds.
            "FiltersOnFieldNo",
            "FiltersFieldNoOut",
            "ReadsAfterFindFirst",
            "ReadsWithLoadFields",
            "SumsCopyOfRow",
            "FlowFieldOverRow",
            "ReadsCopyOfRow",
            "FiltersCopyOfRow",
            "TransfersToOtherTable",
            "TestFieldOnCopy",
            "FieldRefOnCopy",
            "TransfersRowAndReads",
            // A copy keeps the mark under another key, and a scan reads it when its filters keep the copied row (review of
            // PR 10861, round 3, HIGH 3).
            "CopyUnderAnotherKey",
            "RenamedCopyReads",
            "ScanKeepsCopiedRow",
            "ExportsCopyUnderAnotherKey",
        ],
    );
    // Rests on the entry of the readers too.
    let (_, read, hits) = outcome(&o, "FieldRefAfterGetTable");
    assert_eq!(*read, Outcome::Pass, "{read:?}");
    assert!(
        hits.contains(&Assumption::RelationFieldNoWithoutField),
        "FieldRefAfterGetTable: {hits:?}"
    );
    assert_clean_pass(
        &o,
        &[
            "ReadsTableNoOnly",
            "ReadsFieldNameOnly",
            "FindsByTableNoOnly",
            "CopiesRowReadsNameOnly",
            "NamedField",
            "Conditional",
            // Values AL wrote, also under the key of a field whose relation names no field, and a scan that keeps no copied
            // row: main's clean pass (review of PR 10861, round 3, HIGH 3).
            "FormatsCopyOfRow",
            "WrittenZeroUnderTheKey",
            "ModifiedCopyReads",
            "ScanExcludesCopiedRow",
            "SumsWrittenRowOnly",
            // Main's clean shape (its predicate, `pinned_shape`): an obsolete related table of the same app, a where() the
            // runtime does not read, and a relation that one modify() gives, of the same app and of a dependent one.
            "OneAppObsoleteRelatedPinned",
            "OneAppUnreadWherePinned",
            "OneAppTwoWheresOneUnreadPinned",
            "DependentModifyGivesPinnedRelation",
            "OneAppModifyGivesPinnedRelation",
        ],
    );
    // No family holds the read and main refused it: main's answer (owner's decision on PR 10861, 2026-12-18).
    assert_refused(
        &o,
        &[
            "FirstKeyFieldOntoThreeKeys",
            "SecondKeyFieldFilterWhere",
            "FlowFilterFieldWhere",
            "TextOntoOtherApp",
            "ExtensionOfOtherAppsTable",
            "InternalTableOfTheSameApp",
            "OneAppObsoleteRelated",
            "OneAppObsoleteRelatedMeasuredKeysOtherLength",
            "OneAppUnreadWhere",
            "OneAppTwoWheresOneUnread",
            "OneAppModifyGivesRelation",
            "OneAppModifyWithWhere",
            "UnreadWhereOntoOtherApp",
            "OwnTable",
            "ObsoleteSourceOfOtherApp",
            "ModifyAddsToAWhere",
            "MovedRelatedOfOtherApp",
            "ExternalRelated",
            "TwoExtensionsModify",
            "TwoExtensionsModifyAFieldWithoutARelation",
            "InternalRelatedOfOtherApp",
        ],
    );
    // A conditional modify() whose read no family holds serves neither relation column, so RelationFieldNo and
    // RelationTableNo are refused alike (`columns_unknown` in crates/al-vm/src/platform/field_relation.rs).
    for n in [
        "PendingMoveFieldModifyAddsAConditionTableNo",
        "CrmTargetModifyAddsAConditionTableNo",
    ] {
        let r = &outcome(&o, n).1;
        assert!(
            matches!(r, Outcome::NotRun(why) if why.contains("the TableRelation a tableextension adds ends in a condition")),
            "{n}: {r:?}"
        );
    }
    // A filter branch rests on an entry of its own.
    assert_assumed_by(&o, &["OneFilterBranch"], Assumption::RelationColumnsFilterBranch);
}

/// Two facts that each have a cell, in a pair no cell measured together: main's answer (review of PR 10861, round 3, HIGH 2).
/// One pair a cell measured stays flagged.
const PAIRS: &str = r#"
table 50170 "Temp Box" { TableType = Temporary; fields { field(1; Code; Code[20]) { } field(2; Name; Text[50]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50171 "Inner Box" { Access = Internal; fields { field(1; Code; Code[20]) { } field(2; Name; Text[50]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50172 "Pair Source"
{
    fields
    {
        field(1; No; Code[20]) { }
        field(2; Name; Text[50]) { }
        // A temporary related table (corpus PR 2287, FieldRelationFieldNoMoreShapes.al:2337, no where) with one const where().
        field(3; TempWhere; Code[20]) { TableRelation = "Temp Box" where(Name = const('X')); }
        // An Internal related table (FieldRelationFieldNoMoreShapes.al:2351, no where) with one field where().
        field(4; InnerWhereField; Code[20]) { TableRelation = "Inner Box" where(Name = field(Name)); }
        // A disabled field (FieldRelationFieldNoMoreShapes.al:2390, no where) with one const where() onto a table of another app.
        field(5; DisabledWhere; Code[20]) { TableRelation = Bin where(Name = const('X')); Enabled = false; }
        // A FlowFilter field with one const where() onto a table of another app: FieldRelationFieldNoMoreShapes.al:2460.
        field(6; FilterWhere; Code[20]) { FieldClass = FlowFilter; TableRelation = Bin where(Name = const('X')); }
    }
    keys { key(PK; No) { Clustered = true; } }
}

// Fields a table extension of the same app declares. Only eight cells measured that kind (corpus PR 2274
// FieldRelationFieldNoOtherApp.al:1096, :1110, :1124; corpus PR 2287 FieldRelationFieldNoMoreShapes.al:1254, :2796, :2810,
// :2824; corpus PR 2324 FieldRelationFieldNoTypePairs.al:2770); a shape measured only on a table's own field keeps main's
// answer (review of PR 10861, round 5).
tableextension 50174 "Pair Source Ext" extends "Pair Source"
{
    fields
    {
        // As FieldRelationFieldNoOtherApp.al:1096 (`ExtVendor`): a Code[20] field onto a Public table of another app.
        field(50175; ExtCodeToBin; Code[20]) { TableRelation = Bin; }
        // FilterWhere's shape (FieldRelationFieldNoMoreShapes.al:2460), which no extension cell has.
        field(50176; ExtFilterWhere; Code[20]) { FieldClass = FlowFilter; TableRelation = Bin where(Name = const('X')); }
    }
}

codeunit 50173 T
{
    Subtype = Test;

    local procedure Expect(FieldNo: Integer; Expected: Text)
    var
        F: Record Field;
    begin
        F.Get(Database::"Pair Source", FieldNo);
        if Format(F.RelationTableNo) + '/' + Format(F.RelationFieldNo) <> Expected then
            Error('row %1/%2, expected %3', F.RelationTableNo, F.RelationFieldNo, Expected);
    end;

    [Test] procedure TemporaryRelatedWithWhere() begin Expect(3, '50170/0'); end;
    [Test] procedure InternalRelatedWithFieldWhere() begin Expect(4, '50171/0'); end;
    [Test] procedure DisabledFieldWithWhereOntoOtherApp() begin Expect(5, '50100/0'); end;
    [Test] procedure FlowFilterWithWhereOntoOtherApp() begin Expect(6, '50100/0'); end;
    [Test] procedure ExtensionFieldOntoOtherApp() begin Expect(50175, '50100/0'); end;
    [Test] procedure ExtensionFlowFilterWithWhereOntoOtherApp() begin Expect(50176, '50100/0'); end;
}
"#;

#[test]
fn issue_10396_relation_without_field_unmeasured_pair_keeps_mains_answer() {
    let o = run_alone(&[
        (OTHER_ID, AppKind::Workspace, OTHER),
        (APP_ID, AppKind::Workspace, PAIRS),
    ]);
    // Main's answer: a read of RelationFieldNo is refused with main's reason.
    for n in [
        "TemporaryRelatedWithWhere",
        "InternalRelatedWithFieldWhere",
        "ExtensionFlowFilterWithWhereOntoOtherApp",
    ] {
        let r = &outcome(&o, n).1;
        assert!(
            matches!(r, Outcome::NotRun(why) if why.contains("RelationFieldNo")
                && why.contains("a TableRelation without a field of a shape not measured: ")),
            "{n}: {r:?}"
        );
    }
    assert_assumed(
        &o,
        &[
            "DisabledFieldWithWhereOntoOtherApp",
            "FlowFilterWithWhereOntoOtherApp",
            "ExtensionFieldOntoOtherApp",
        ],
    );
}

const PAGE_ROWS_ID: &str = "10396d00-0000-4000-8000-000000010396";

/// A page keeps its rows as values alone and puts them back into its record (pages/state `WindowRow`). The page shows no
/// RelationFieldNo, so the only read of it is the routine's read of the record the page put back.
const PAGE_ROWS: &str = r#"
table 50130 "Parcel"
{
    fields
    {
        field(1; No; Code[20]) { }
        // The base cell of corpus PR 2274 (FieldRelationFieldNoOtherApp.al:410), as in the suite's Parcel.
        field(14; CodeToBin; Code[20]) { TableRelation = Bin; }
    }
    keys { key(PK; No) { Clustered = true; } }
}

page 50190 "Parcel Field Rows"
{
    PageType = List;
    SourceTable = Field;
    SourceTableView = where(TableNo = const(50130));
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(TableNo; Rec.TableNo) { } field("No."; Rec."No.") { } } } }
    actions
    {
        area(Processing)
        {
            action(ReadRel) { trigger OnAction() begin if Rec.RelationFieldNo <> 0 then Error('action read %1', Rec.RelationFieldNo); end; }
        }
    }
}

page 50191 "Temp Parcel Field Rows"
{
    PageType = List;
    SourceTable = Field;
    SourceTableTemporary = true;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(TableNo; Rec.TableNo) { } field("No."; Rec."No.") { } } } }
    actions
    {
        area(Processing)
        {
            action(ReadRel) { trigger OnAction() begin if Rec.RelationFieldNo <> 0 then Error('action read %1', Rec.RelationFieldNo); end; }
        }
    }
    trigger OnOpenPage()
    var
        F: Record Field;
    begin
        F.Get(Database::Parcel, 1);
        Rec := F;
        Rec.Insert();
        F.Get(Database::Parcel, 14);
        Rec := F;
        Rec.Insert();
    end;
}

codeunit 50192 T
{
    Subtype = Test;

    [Test]
    procedure ReadsTheRowDirectly()
    var
        F: Record Field;
    begin
        F.Get(Database::Parcel, 14);
        if F.RelationFieldNo <> 0 then
            Error('direct read %1', F.RelationFieldNo);
    end;

    [Test]
    procedure ActionReadsRowThePagePutBack()
    var
        P: TestPage "Parcel Field Rows";
    begin
        P.OpenView();
        P.GoToKey(Database::Parcel, 14);
        P.First();
        P.GoToKey(Database::Parcel, 14);
        P.ReadRel.Invoke();
    end;

    [Test]
    procedure ActionReadsTemporaryRowThePagePutBack()
    var
        P: TestPage "Temp Parcel Field Rows";
    begin
        P.OpenView();
        P.Last();
        P.First();
        P.Last();
        P.ReadRel.Invoke();
    end;
}
"#;

/// A page routine reads RelationFieldNo off the row its page put back: the 0 is the platform's, so the read is flagged as a
/// read of the row is (`marks.rs` `relation_field_no_page_row_mark`). Without the row's mark it would be a clean pass where
/// main refuses the row (a shape main measured no cell of).
#[test]
fn issue_10396_relation_without_field_page_routine_reads_restored_row() {
    let o = run_alone(&[
        (OTHER_ID, AppKind::Workspace, OTHER),
        (PAGE_ROWS_ID, AppKind::Workspace, PAGE_ROWS),
    ]);
    assert_assumed(
        &o,
        &[
            "ReadsTheRowDirectly",
            "ActionReadsRowThePagePutBack",
            "ActionReadsTemporaryRowThePagePutBack",
        ],
    );
}

const XREC_ROWS_ID: &str = "10396e00-0000-4000-8000-000000010396";

/// The xRec a Modify or a Rename of a temporary Field record hands its subscribers. Nothing before the subscriber reads
/// RelationFieldNo, so its read of xRec is the only one.
const XREC_ROWS: &str = r#"
table 50130 "Parcel"
{
    fields
    {
        field(1; No; Code[20]) { }
        // The base cell of corpus PR 2274 (FieldRelationFieldNoOtherApp.al:410), as in the suite's Parcel.
        field(14; CodeToBin; Code[20]) { TableRelation = Bin; }
    }
    keys { key(PK; No) { Clustered = true; } }
}

codeunit 50193 "Field XRec Reader"
{
    [EventSubscriber(ObjectType::Table, Database::Field, 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModify(var Rec: Record Field; var xRec: Record Field; RunTrigger: Boolean)
    begin
        if xRec.RelationFieldNo <> 0 then
            Error('modify xRec read %1', xRec.RelationFieldNo);
    end;

    [EventSubscriber(ObjectType::Table, Database::Field, 'OnAfterRenameEvent', '', false, false)]
    local procedure OnAfterRename(var Rec: Record Field; var xRec: Record Field; RunTrigger: Boolean)
    begin
        if xRec.RelationFieldNo <> 0 then
            Error('rename xRec read %1', xRec.RelationFieldNo);
    end;
}

codeunit 50194 T
{
    Subtype = Test;

    [Test]
    procedure ModifySubscriberReadsXRecOfCopy()
    var
        F: Record Field;
        Temp: Record Field temporary;
    begin
        F.Get(Database::Parcel, 14);
        Temp := F;
        Temp.Insert();
        Temp.Modify(true);
    end;

    [Test]
    procedure RenameSubscriberReadsXRecOfCopy()
    var
        F: Record Field;
        Temp: Record Field temporary;
    begin
        F.Get(Database::Parcel, 14);
        Temp := F;
        Temp.Insert();
        Temp.Rename(Database::Parcel, 9999);
    end;
}
"#;

/// The xRec of a Modify of a temporary Field record is a copy of Rec, so it keeps Rec's mark, as the xRec of a Rename keeps it
/// (`records/write_call_xrec.rs` `modify_xrec`): a subscriber's read of the 0 there is flagged.
#[test]
fn issue_10396_relation_without_field_subscriber_reads_xrec_of_copy() {
    let o = run_alone(&[
        (OTHER_ID, AppKind::Workspace, OTHER),
        (XREC_ROWS_ID, AppKind::Workspace, XREC_ROWS),
    ]);
    assert_assumed(
        &o,
        &["ModifySubscriberReadsXRecOfCopy", "RenameSubscriberReadsXRecOfCopy"],
    );
}
