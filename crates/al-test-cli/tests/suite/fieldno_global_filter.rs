//! `FieldNo`, `TableName`, `TableCaption`, `FieldName` and `FieldCaption` read the table's definition, no row and no
//! filter, so a table whose filter group 1 (the global group) another record set does not change their answers: they are
//! not refused (corpus: FieldNoGlobalFilter.al, PR 1751, FieldNoGlobalFilterForms.al, and the matrix of PR 2363). The
//! calls that already ran before stay clean passes; only the call that needs the exception carries the assumption mark.
//! Tables with a subscriber, triggers of their own or table extensions (any number), keys of any length, and filters on a Guid, Code,
//! Date or table extension field are measured by `FieldNoGlobalFilterMatrixKeys.al` (PR 2363) and run through the assumption. The
//! shapes no cell measures (a Duration filter, several table extensions with a trigger or a subscriber) keep the refusal.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 71090 "FN Row Two Ext" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
tableextension 71091 "FN Row Two Ext A" extends "FN Row Two Ext" { fields { field(71091; ExtA; Integer) { } } }
tableextension 71092 "FN Row Two Ext B" extends "FN Row Two Ext" { fields { field(71092; ExtB; Integer) { } } }
tableextension 71094 "FN Row Two Ext C" extends "FN Row Two Ext" { fields { field(71094; ExtC; Integer) { } } }
table 71099 "FN Row Three Ext" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
tableextension 71100 "FN Row Three Ext A" extends "FN Row Three Ext" { fields { field(71100; ExtA; Integer) { } } }
tableextension 71101 "FN Row Three Ext B" extends "FN Row Three Ext" { fields { field(71101; ExtB; Integer) { } } }
tableextension 71102 "FN Row Three Ext C" extends "FN Row Three Ext" { fields { field(71102; ExtC; Integer) { } } }
table 71095 "FN Row Key3" { fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Integer) { } field(4; Qty; Integer) { } } keys { key(PK; A, B, C) { } } }
table 71096 "FN Row Two Ext Trig" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } trigger OnInsert() begin end; }
tableextension 71097 "FN Row Two Ext Trig A" extends "FN Row Two Ext Trig" { fields { field(71097; ExtA; Integer) { } } }
tableextension 71098 "FN Row Two Ext Trig B" extends "FN Row Two Ext Trig" { fields { field(71098; ExtB; Integer) { } } }
table 71093 "FN Row Duration" { fields { field(1; No; Integer) { } field(2; Span; Duration) { } } keys { key(PK; No) { } } }
table 70970 "FN Row A" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70972 "FN Row B" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70973 "FN Row C" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70974 "FN Row D" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70975 "FN Row E" { fields { field(1; No; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; No) { } } }
table 70976 "FN Row F" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70977 "FN Row G" { fields { field(1; No; Integer) { } field(2; Id; Guid) { } } keys { key(PK; No) { } } }
table 70978 "FN Row H" { fields { field(1; Cd; Code[20]) { } field(2; Qty; Integer) { } } keys { key(PK; Cd) { } } }
table 70979 "FN Row I" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
tableextension 70990 "FN Row I Ext" extends "FN Row I" { trigger OnInsert() begin end; }
table 70993 "FN Row K" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70994 "FN Row L" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } trigger OnInsert() begin end; }
table 70995 "FN Row M" { fields { field(1; Posted; Date) { } field(2; Qty; Integer) { } } keys { key(PK; Posted) { } } }
table 70996 "FN Row N" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
tableextension 70997 "FN Row N Ext" extends "FN Row N" { fields { field(70997; ExtQty; Integer) { } } }
table 70991 "FN Row J" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
codeunit 70992 "FN Sub" { [EventSubscriber(ObjectType::Table, Database::"FN Row J", 'OnAfterInsertEvent', '', false, false)] local procedure OnIns(var Rec: Record "FN Row J") begin end; }
codeunit 70971 T
{
    Subtype = Test;

    [Test]
    procedure Fresh_FilterInGroup1ByAnother()
    var R: Record "FN Row A"; Other: Record "FN Row A";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldNo(Qty) <> 2 then Error('FieldNo %1', Other.FieldNo(Qty));
    end;

    [Test]
    procedure Setter_Group0AndGroup1()
    var R: Record "FN Row B";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo %1', R.FieldNo(Qty));
        R.FilterGroup(1);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo %1', R.FieldNo(Qty));
    end;

    [Test]
    procedure Fresh_AfterFilterTakenBack()
    var R: Record "FN Row C"; Taker: Record "FN Row C"; Fresh: Record "FN Row C";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        Taker.FilterGroup(1);
        Taker.SetRange(Qty);
        Taker.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo %1', Fresh.FieldNo(Qty));
    end;

    [Test]
    procedure Fresh_RangeAndKeyFilterInGroup1()
    var R: Record "FN Row D"; Fresh: Record "FN Row D";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3, 5);
        R.SetFilter(No, '>=3');
        R.FilterGroup(0);
        if Fresh.FieldNo(No) <> 1 then Error('FieldNo %1', Fresh.FieldNo(No));
    end;

    [Test]
    procedure Fresh_TextFilterInGroup1()
    var R: Record "FN Row E"; Fresh: Record "FN Row E";
    begin
        R.FilterGroup(1);
        R.SetFilter(Name, 'A*');
        R.FilterGroup(0);
        if Fresh.FieldNo(Name) <> 2 then Error('FieldNo %1', Fresh.FieldNo(Name));
    end;

    [Test]
    procedure Setter_AfterAnotherTookTheFilterBack()
    var R: Record "FN Row F"; Taker: Record "FN Row F";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        Taker.FilterGroup(1);
        Taker.SetRange(Qty);
        Taker.FilterGroup(0);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo group 0');
        R.FilterGroup(1);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo group 1');
        if R.TableName() <> 'FN Row F' then Error('TableName');
    end;

    [Test]
    procedure Fresh_NamesAndCaptions()
    var R: Record "FN Row K"; Fresh: Record "FN Row K";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Fresh.TableName() <> 'FN Row K' then Error('TableName');
        if Fresh.TableCaption() <> 'FN Row K' then Error('TableCaption');
        if Fresh.FieldName(Qty) <> 'Qty' then Error('FieldName');
        if Fresh.FieldCaption(Qty) <> 'Qty' then Error('FieldCaption');
    end;

    [Test]
    procedure Fresh_GuidFilter_Runs()
    var R: Record "FN Row G"; Fresh: Record "FN Row G";
    begin
        R.FilterGroup(1);
        R.SetRange(Id, CreateGuid());
        R.FilterGroup(0);
        if Fresh.FieldNo(Id) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_CodePrimaryKeyFilter_Runs()
    var R: Record "FN Row H"; Fresh: Record "FN Row H";
    begin
        R.FilterGroup(1);
        R.SetRange(Cd, 'A', 'C');
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_TableExtensionTrigger_Runs()
    var R: Record "FN Row I"; Fresh: Record "FN Row I";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_TableOwnTrigger_Runs()
    var R: Record "FN Row L"; Fresh: Record "FN Row L";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_DatePrimaryKeyFilter_Runs()
    var R: Record "FN Row M"; Fresh: Record "FN Row M";
    begin
        R.FilterGroup(1);
        R.SetRange(Posted, 20260101D);
        R.FilterGroup(0);
        if Fresh.FieldNo(Posted) <> 1 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_TableExtensionField_Runs()
    var R: Record "FN Row N"; Fresh: Record "FN Row N";
    begin
        R.FilterGroup(1);
        R.SetRange(ExtQty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(ExtQty) <> 70997 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_TwoTableExtensions_Runs()
    var R: Record "FN Row Two Ext"; Fresh: Record "FN Row Two Ext";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_ThreeTableExtensions_Runs()
    var R: Record "FN Row Three Ext"; Fresh: Record "FN Row Three Ext";
    begin
        R.FilterGroup(1);
        R.SetRange(ExtC, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_ThreeFieldKey_Runs()
    var R: Record "FN Row Key3"; Fresh: Record "FN Row Key3";
    begin
        R.FilterGroup(1);
        R.SetRange(C, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 4 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_TwoExtensionsWithTrigger_Runs()
    var R: Record "FN Row Two Ext Trig"; Fresh: Record "FN Row Two Ext Trig";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_DurationFilter_StaysRefused()
    var R: Record "FN Row Duration"; Fresh: Record "FN Row Duration";
    begin
        R.FilterGroup(1);
        R.SetRange(Span, 1000);
        R.FilterGroup(0);
        if Fresh.FieldNo(Span) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Fresh_TableWithSubscriber_Runs()
    var R: Record "FN Row J"; Fresh: Record "FN Row J";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;
}
"#;

#[test]
fn field_no_on_a_table_with_an_integer_global_filter_runs_and_marks_only_the_exception() {
    let o = al_testkit::outcomes_and_marks_in(SRC, "T");
    assert_eq!(o.len(), 19, "{o:?}");
    let marked = vec![Assumption::TableDefinitionIgnoresGlobalFilterGroupOne];
    for (name, outcome, marks) in &o {
        let (want_pass, want_marks) = match name.as_str() {
            "Setter_Group0AndGroup1" | "Fresh_AfterFilterTakenBack" => (true, vec![]),
            n if n.ends_with("_StaysRefused") => (false, vec![]),
            _ => (true, marked.clone()),
        };
        assert_eq!(*outcome == Outcome::Pass, want_pass, "{name}: {o:?}");
        // A test that runs after the refused Duration test carries the runner's own `ran-after-refused-step` mark.
        let own: Vec<_> = marks
            .iter()
            .filter(|m| **m != Assumption::RanAfterRefusedStep)
            .cloned()
            .collect();
        assert_eq!(own, want_marks, "{name}: {o:?}");
    }
}

const OTHER_SETTERS: &str = r#"
table 70980 "FS Row A" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70981 "FS Row B" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70982 "FS Row C" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70983 "FS Row D" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70984 "FS Row E" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70989 "FS Row H" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70987 "FS Row F" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 70988 "FS Row G" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
page 70985 "FS Rows" { PageType = List; SourceTable = "FS Row E"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Qty; Rec.Qty) { } } } }
    trigger OnOpenPage() begin Rec.FilterGroup(1); Rec.SetRange(Qty, 3, 5); Rec.FilterGroup(0); end; }
codeunit 70986 S
{
    Subtype = Test;

    [Test]
    procedure FieldRefSetRange()
    var RecRef: RecordRef; FRef: FieldRef; Fresh: Record "FS Row A";
    begin
        RecRef.Open(Database::"FS Row A");
        RecRef.FilterGroup(1);
        FRef := RecRef.Field(2);
        FRef.SetRange(3, 5);
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure RecordRefSetView()
    var RecRef: RecordRef; Fresh: Record "FS Row B";
    begin
        RecRef.Open(Database::"FS Row B");
        RecRef.FilterGroup(1);
        RecRef.SetView('WHERE(Qty=FILTER(>=3))');
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure TemporaryRangeOfThree()
    var Temp: Record "FS Row C" temporary; Fresh: Record "FS Row C";
    begin
        Temp.FilterGroup(1);
        Temp.SetRange(Qty, 3, 5);
        Temp.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure TemporaryOneValue()
    var Temp: Record "FS Row D" temporary; Fresh: Record "FS Row D";
    begin
        Temp.FilterGroup(1);
        Temp.SetRange(Qty, 3);
        Temp.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure TemporaryRecordRefSetRange()
    var RecRef: RecordRef; FRef: FieldRef; Fresh: Record "FS Row F";
    begin
        RecRef.Open(Database::"FS Row F", true);
        RecRef.FilterGroup(1);
        FRef := RecRef.Field(2);
        FRef.SetRange(3, 5);
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure TemporaryRecordRefSetRangeOne()
    var RecRef: RecordRef; FRef: FieldRef; Fresh: Record "FS Row H";
    begin
        RecRef.Open(Database::"FS Row H", true);
        RecRef.FilterGroup(1);
        FRef := RecRef.Field(2);
        FRef.SetRange(3);
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure TemporaryRecordRefSetView()
    var RecRef: RecordRef; Fresh: Record "FS Row G";
    begin
        RecRef.Open(Database::"FS Row G", true);
        RecRef.FilterGroup(1);
        RecRef.SetView('WHERE(Qty=FILTER(>=3))');
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure PageRecOnOpenPage()
    var Rows: TestPage "FS Rows"; Fresh: Record "FS Row E";
    begin
        Rows.OpenView();
        Rows.Close();
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;
}
"#;

#[test]
fn the_other_group_1_setters_run_when_a_cell_measured_them() {
    let o = al_testkit::outcomes_and_marks_in(OTHER_SETTERS, "S");
    assert_eq!(o.len(), 8, "{o:?}");
    for (name, outcome, marks) in &o {
        let (want_pass, want_marks) = match name.as_str() {
            // SetView in group 1 makes the table's set (corpus-pr3071:"REC G1T Stored Set"/RecordRef_SetViewInGroup1_NoSetYet_CreatesSet_StoredRun).
            "RecordRefSetView" | "TemporaryRecordRefSetView" => (
                true,
                vec![
                    Assumption::GroupOneSetEveryCall,
                    Assumption::TableDefinitionIgnoresGlobalFilterGroupOne,
                ],
            ),
            // A temporary Record and a RecordRef write the table's set (assumption `group-one-filter-forms-other-variable`).
            "TemporaryRangeOfThree" | "TemporaryRecordRefSetRange" => (
                true,
                vec![
                    Assumption::GroupOneFilterFormsOtherVariable,
                    Assumption::TableDefinitionIgnoresGlobalFilterGroupOne,
                ],
            ),
            _ => (true, vec![Assumption::TableDefinitionIgnoresGlobalFilterGroupOne]),
        };
        assert_eq!(*outcome == Outcome::Pass, want_pass, "{name}: {o:?}");
        assert_eq!(*marks, want_marks, "{name}: {o:?}");
    }
}
