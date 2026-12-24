//! RecordRef / FieldRef / KeyRef end to end: AL source → compile → run.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{int, text};
use al_vm::{Engine, Session};

const TABLE: &str = r#"
enum 50901 "ALT E"
{
    value(0; Zero) { Caption = 'Nothing'; }
    value(5; Five) { }
    value(10; Ten) { Caption = 'Tenner'; }
}
table 50900 "ALT T"
{
    Caption = 'The Table';
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Amount; Decimal) { Caption = 'The Amount'; }
        field(3; Grp; Integer) { trigger OnValidate() begin Descr := 'validated ' + Format(Grp); end; }
        field(4; Descr; Text[50]) { }
        field(5; Kind; Enum "ALT E") { }
        field(6; Opt; Option) { OptionMembers = A,B,C; OptionCaption = 'Alpha,Beta,Gamma'; }
        field(7; Flag; Boolean) { }
        field(8; Tot; Decimal) { FieldClass = FlowField; }
    }
    keys { key(PK; "No.") { } key(ByGrp; Grp, "No.") { } }
}
table 50910 "ALT Removed"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[20]) { }
        field(3; Gone; Integer) { ObsoleteState = Removed; ObsoleteReason = 'probe'; ObsoleteTag = '1.0'; }
        field(4; Last; Text[20]) { }
    }
    keys { key(PK; Id) { } }
}
table 50902 "ALT Counter"
{
    fields
    {
        field(1; Id; Code[20]) { }
        field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("ALT T"); }
    }
    keys { key(PK; Id) { } }
}
table 50904 "ALT Keys"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Text[10]) { }
        field(4; C; Code[10]) { }
        field(5; D; Decimal) { }
    }
    keys { key(PK; Id) { } key(KA; A) { } key(KBA; B, A) { } key(KD; D) { } }
}
table 50903 "ALT Library Types"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Blob) { }
        field(3; Rid; RecordId) { }
        field(4; Flt; TableFilter) { }
        field(5; Img; Media) { }
        field(6; Imgs; MediaSet) { }
    }
    keys { key(PK; Id) { } }
}
table 50960 "ALT RV"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[20]) { } }
    keys { key(PK; Id) { } }
}
tableextension 50961 "ALT RV Ext" extends "ALT RV"
{
    keys { key("RV Key"; SystemRowVersion) { } }
}
"#;

fn run(body: &str, routine: &str) -> Result<Value, Signal> {
    let src = format!("{TABLE}\ncodeunit 50100 C {{ {body} }}");
    let l = al_testkit::compile(&src);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap();
    if let Some(Some(r)) = blocked.get(oi).and_then(|o| o.get(ri)) {
        panic!("{routine} is blocked: {r}");
    }
    let mut engine = Engine::new(l.program, blocked);
    // A run reads the emit version of its build; here a fixed one, for the missing-table text.
    std::sync::Arc::get_mut(&mut engine)
        .expect("a fresh engine")
        .emit_version = al_vm::emit_version::EmitVersion::known(29022);
    let mut s = Session::new(engine);
    let inst = s.instance(oi);
    s.call(oi, ri, inst, vec![]).map(|(v, _)| v)
}

#[test]
fn open_number_and_isempty() {
    // corpus:"Test RecordRef Open"/RecordRef_Open_ValidTableNo_OpensRef, corpus:"Test RecordRef Open"/RecordRef_Open_Number_ReturnsTableNo
    let r = run(
        "procedure F(): Text var RR: RecordRef; begin
            RR.Open(50900);
            exit(Format(RR.Number) + Format(RR.IsEmpty()));
        end;",
        "F",
    );
    assert_eq!(text(r), "50900Yes");
}

fn err(r: Result<Value, Signal>) -> String {
    match r {
        Err(Signal::Error(e)) => e.message,
        other => panic!("expected an AL error, got {other:?}"),
    }
}

fn unsupported(r: Result<Value, Signal>) -> String {
    match r {
        Err(Signal::Unsupported(m)) => m.into_reason(),
        other => panic!("expected Unsupported, got {other:?}"),
    }
}

#[test]
fn insert_through_fieldref_is_visible_to_record_and_ref() {
    // corpus:"Test RecordRef CRUD"/RecordRef_Insert_NewRecord_RecordExists, corpus:"Test RecordRef CRUD"/RecordRef_Modify_ChangedValue_Persisted, corpus:"Test Record vs RecordRef"/RecordVsRecordRef_Insert_ProducesSameRecord
    let r = run(
        "procedure F(): Text var RR: RecordRef; FR: FieldRef; R: Record \"ALT T\"; begin
            RR.Open(50900);
            RR.Init();
            FR := RR.Field(1);
            FR.Value := 'a';
            RR.Field(3).Value := 42;
            RR.Insert();
            R.Get('A');
            exit(Format(RR.Count()) + '/' + Format(R.Grp));
        end;",
        "F",
    );
    assert_eq!(text(r), "1/42");
}

#[test]
fn fieldref_value_reads_the_found_row() {
    // corpus:"Test RecordRef CRUD"/RecordRef_FindFirst_Empty_ReturnsFalse, corpus:"Test RecordRef CRUD"/RecordRef_FindLast_ReturnsLastRecord (FindLast then Field(1).Value)
    let r = run(
        "procedure F(): Integer var RR: RecordRef; R: Record \"ALT T\"; i: Integer; begin
            for i := 1 to 3 do begin R.\"No.\" := Format(i); R.Grp := i * 10; R.Insert(); end;
            RR.Open(50900);
            RR.FindLast();
            exit(RR.Field(3).Value());
        end;",
        "F",
    );
    assert_eq!(int(r), 30);
}

#[test]
fn findset_next_walks_a_fieldref_range() {
    // corpus:"Test RecordRef Filter"/RecordRef_Field_SetRange_FiltersCorrectly
    let r = run(
        "procedure F(): Integer var RR: RecordRef; FR: FieldRef; R: Record \"ALT T\"; i: Integer; n: Integer; begin
            for i := 1 to 5 do begin R.\"No.\" := Format(i); R.Grp := i; R.Insert(); end;
            RR.Open(50900);
            FR := RR.Field(3);
            FR.SetRange(2, 4);
            if RR.FindSet() then
                repeat n += 1; until RR.Next() = 0;
            exit(n);
        end;",
        "F",
    );
    assert_eq!(int(r), 3);
}

#[test]
fn modify_delete_deleteall_and_rename_through_the_ref() {
    // corpus:"Test RecordRef CRUD"/RecordRef_Modify_ChangedValue_Persisted, corpus:"Test RecordRef CRUD"/RecordRef_Delete_ExistingRecord_RecordGone, corpus:"Test RecordRef CRUD"/RecordRef_DeleteAll_AllGone_IsEmpty, corpus:"Test RecordRef CRUD"/RecordRef_FindFirst_NonEmpty_ReturnsTrue, corpus:"Test Record vs RecordRef"/RecordVsRecordRef_Filter_CountAgrees, corpus:"Test Record vs RecordRef"/RecordVsRecordRef_GetTable_CopiesFields
    let r = run(
        "procedure F(): Text var RR: RecordRef; R: Record \"ALT T\"; s: Text; begin
            R.\"No.\" := 'A'; R.Grp := 1; R.Insert();
            R.\"No.\" := 'B'; R.Grp := 2; R.Insert();
            R.\"No.\" := 'C'; R.Grp := 3; R.Insert();
            RR.Open(50900);
            RR.Field(1).SetRange('A');
            RR.FindFirst();
            RR.Field(3).Value := 99;
            RR.Modify();
            R.Get('A'); s += Format(R.Grp);
            RR.Rename('Z');
            s += Format(R.Get('A')) + Format(R.Get('Z'));
            RR.Reset();
            RR.Field(1).SetRange('B');
            RR.FindFirst();
            RR.Delete();
            RR.Reset();
            s += Format(RR.Count());
            RR.DeleteAll();
            s += Format(RR.IsEmpty());
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "99NoYes2Yes");
}

#[test]
fn field_metadata_number_name_length_active_class() {
    // corpus:"Test RecordRef Field"/RecordRef_Field_ByNumber_ReturnsFieldRef, corpus:"Test RecordRef Field"/RecordRef_Field_Name_ReturnsFieldName; corpus:"Test FieldRef Metadata"/FieldRef_Active_NormalField_ReturnsTrue, corpus:"Test FieldRef Metadata"/FieldRef_Length_TextField_ReturnsLength, corpus:"Test FieldRef Metadata"/Initialize
    let r = run(
        "procedure F(): Text var RR: RecordRef; FR: FieldRef; begin
            RR.Open(50900);
            FR := RR.Field(4);
            exit(Format(FR.Number) + FR.Name + Format(FR.Length()) + Format(FR.Active()) + Format(RR.FieldCount() >= 4) + Format(RR.FieldExist(3)) + Format(RR.FieldExist(99)));
        end;",
        "F",
    );
    assert_eq!(text(r), "4Descr50YesYesYesNo");
}

#[test]
fn open_of_a_missing_table_raises_an_al_error() {
    // corpus:"Test RecordRef Open Missing"/RecordRef_Open_MissingTable_BareAsserterror_IsCaught, corpus:"Test RecordRef Open Missing"/RecordRef_Open_MissingTable_RaisesObjectDoesNotExist
    let m = err(run("procedure F() var RR: RecordRef; begin RR.Open(99991); end;", "F"));
    assert!(
        m.contains("You tried to invoke the Table object with the ID 99991 from the object"),
        "{m}"
    );
    assert!(
        m.contains("An object with that ID does not exist in the current application"),
        "{m}"
    );
}

#[test]
fn keyref_counts_and_names_key_fields() {
    // corpus:"Test BC Metadata Contracts"/KeyRef_FieldCount_PKOfSingleField_IsOne, corpus:"Test BC Metadata Contracts"/KeyRef_FieldCount_CompositePK_IsThree, corpus:"Test BC Metadata Contracts"/KeyRef_FieldIndex_FirstField_ReturnsCorrectFieldNo, corpus:"Test RecordRef Keys"
    let r = run(
        "procedure F(): Text var RR: RecordRef; KR: KeyRef; begin
            RR.Open(50900);
            KR := RR.KeyIndex(2);
            exit(Format(RR.KeyCount()) + Format(KR.FieldCount()) + KR.FieldIndex(1).Name() + Format(KR.FieldIndex(2).Number()) + Format(RR.KeyIndex(1).Active()));
        end;",
        "F",
    );
    // The implicit SystemId key follows the declared keys (corpus:"Probe RecordRef Contracts":
    // KeyRefAndFieldRef_Active_AreTrue_KeyCount).
    assert_eq!(text(r), "32Grp1Yes");
}

#[test]
fn format_of_a_keyref_lists_its_field_numbers() {
    // corpus:"LT Y12 KeyRef Format"/Y12_Format_KeyRef_StandardFormat, corpus:"LT Y12 KeyRef Format"/Y12_Format_KeyRef_FormatNumbers, corpus:"LT Y12 KeyRef Format"/Y12_Format_KeyRef_FromGetTableAndTemporary (corpus branch al-runtime-rs-staging-y12, al-runner issue 6437):
    // `Field<no>` in key order joined by commas; format numbers 0, 1, 2 and 9 give the same text; a length cuts it.
    let r = run(
        "procedure F(): Text var RR: RecordRef; KR: KeyRef; begin
            RR.Open(50900);
            KR := RR.KeyIndex(2);
            exit(Format(RR.KeyIndex(1)) + '|' + Format(KR) + '|' + Format(KR, 0, 1) + '|' + Format(KR, 0, 2) + '|'
                + Format(KR, 0, 9) + '|' + Format(KR, 5));
        end;",
        "F",
    );
    assert_eq!(
        text(r),
        "Field1|Field3,Field1|Field3,Field1|Field3,Field1|Field3,Field1|Field"
    );
}

#[test]
fn format_of_a_keyref_refuses_what_is_not_pinned() {
    // Only format numbers 0, 1, 2 and 9 and a length that cuts are pinned (corpus:"LT Y12 KeyRef Format"/Y12_Format_KeyRef_FormatNumbers); the implicit SystemId
    // key is not formatted there.
    for call in [
        "Format(RR.KeyIndex(1), 0, 3)",
        "Format(RR.KeyIndex(1), 30)",
        "Format(RR.KeyIndex(3))",
    ] {
        let r = run(
            &format!("procedure F(): Text var RR: RecordRef; begin RR.Open(50900); exit({call}); end;"),
            "F",
        );
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{call}: {r:?}");
    }
}

#[test]
fn keyref_field_index_past_the_key_raises_index_out_of_bounds() {
    // corpus:"Test Type System Contracts"/Boolean_NestedIf_GuardedOperand_IsNotEvaluated, corpus:"Test Type System Contracts"/Boolean_AND_FalseLeftOperand_RightOperandThatRaises_StillRaises pins the fragment (both operands of `and` run, so
    // FieldIndex(2) on a one-field key raises); corpus:"Test BC SumIndex Contracts"/KeyRef_FieldIndex_OutOfBounds_Throws.
    let r = run(
        "procedure F(): Text var RR: RecordRef; KR: KeyRef; m: Boolean; begin
            RR.Open(50900);
            KR := RR.KeyIndex(1);
            asserterror m := (KR.FieldCount() = 2) and (KR.FieldIndex(2).Name() = 'x');
            exit(GetLastErrorText() + Format(m));
        end;",
        "F",
    );
    assert_eq!(text(r), "Index out of boundsNo");
}

#[test]
fn gettable_copies_the_record_in_settable_copies_it_out() {
    // corpus:"Test RecordRef GetSetTable"/RecordRef_GetTable_FieldValuesAreDefault_NoCopyFromBuffer, corpus:"Test RecordRef GetSetTable"/RecordRef_GetTable_RecordGetByPk_LoadsData (GetTable leaves the Record
    // alone, the ref takes the Record's buffer), corpus:"Test RecordRef GetSetTable"/RecordRef_SetTable_SetRangeFindFirst_LoadsData, corpus:"Test RecordRef GetSetTable"/Initialize (SetTable: Rec is overwritten by the ref).
    let r = run(
        "procedure F(): Text var RR: RecordRef; R: Record \"ALT T\"; R2: Record \"ALT T\"; s: Text; begin
            R.\"No.\" := 'K'; R.Grp := 7; R.Insert();
            RR.Open(50900);
            RR.Field(3).Value := 5;
            RR.SetTable(R2);
            s += Format(R2.Grp);
            R2.Grp := 8;
            RR.GetTable(R2);
            s += Format(RR.Field(3).Value());
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "58");
}

// Microsoft's Tests-ERM SalesInvoiceTryPreview (Gen. Jnl.-Post Preview) passes a RecordRef to `GetTable`: the ref takes the
// other ref's table, buffer and filters, which are not shared afterwards (recordref-gettable-of-recordref, docs/probes-needed.md).
#[test]
fn gettable_of_a_record_ref_copies_the_other_ref() {
    let r = run(
        "procedure F(): Text var A: RecordRef; B: RecordRef; s: Text; begin
            A.Open(50900); A.Field(3).Value := 5;
            B.GetTable(A);
            s += Format(B.Field(3).Value());
            A.Field(3).Value := 6;
            s += Format(B.Field(3).Value());
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "55");
}

#[test]
fn clear_closes_the_ref() {
    // corpus:"Test RecordRef Open Target"/RecordRef_Open_AllowedOnPremSystemTable_Opens, corpus:"Test RecordRef Open Target"/RecordRef_Open_ApplicationTable_Opens (Clear(RecRef) then Open again)
    let r = run(
        "procedure F(): Integer var RR: RecordRef; begin
            RR.Open(50900); Clear(RR); RR.Open(50900);
            exit(RR.Number);
        end;",
        "F",
    );
    assert_eq!(int(r), 50900);
}

#[test]
fn a_ref_that_is_not_open_raises_record_not_opened_where_the_corpus_pins_it() {
    // corpus:"LT RfT Open"/Closed_Errors (Count, Name, Find, ...), corpus:"LT P92 Position"/GetPosition_UnopenedAndNotFound.
    let m = err(run(
        "procedure F(): Integer var RR: RecordRef; begin exit(RR.Count()); end;",
        "F",
    ));
    assert_eq!(m, "The record is not open.");
    // IsDirty after Clear (corpus:"LT Y70 Probes"/RecordRefIsDirty_Shapes, RecordRefIsDirty_Shapes `after_clear`).
    let m = err(run(
        "procedure F(): Boolean var RR: RecordRef; begin RR.Open(50900); Clear(RR); exit(RR.IsDirty()); end;",
        "F",
    ));
    assert_eq!(m, "The record is not open.");
    // ClearMarks (corpus:"LT RUO Not Open Tests"/State_Fresh).
    let m = err(run("procedure F() var RR: RecordRef; begin RR.ClearMarks(); end;", "F"));
    assert_eq!(m, "The record is not open.");
    // A form the corpus does not pin on a ref never opened is refused.
    let m = unsupported(run("procedure F() var RR: RecordRef; begin RR.Mark(true); end;", "F"));
    assert!(m.contains("not open"), "{m}");
}

#[test]
fn recordref_metadata_caption_company_duplicate_system_field_numbers() {
    // corpus:"Test RecordRef GetSet"/RecordRef_CurrentCompany_ReturnsNonEmpty, corpus:"Test RecordRef GetSet"/RecordRef_RecordId_InsertedRecord_NonEmpty, corpus:"Test RecordRef GetSet"/RecordRef_Duplicate_CreatesIndependent, corpus:"Test RecordRef GetSet"/RecordRef_Next_AdvancesCursor; corpus:"Test RecordRef Extended"; corpus:"Test Record vs RecordRef"/RecordVsRecordRef_SystemId_SameValue, corpus:"Test Record vs RecordRef"/RecordVsRecordRef_IsEmpty_Agrees
    let r = run(
        "procedure F(): Text var RR: RecordRef; D: RecordRef; R: Record \"ALT T\"; begin
            R.\"No.\" := 'A'; R.Insert(); R.\"No.\" := 'B'; R.Insert();
            RR.Open(50900);
            D := RR.Duplicate();
            D.Field(1).SetRange('A');
            exit(RR.Caption + '|' + Format(RR.CurrentCompany() <> '') + '|' + Format(RR.Count()) + Format(D.Count()) + '|' + Format(RR.SystemIdNo()) + '|' + Format(RR.SystemModifiedAtNo()) + '|' + Format(RR.IsTemporary()));
        end;",
        "F",
    );
    assert_eq!(text(r), "The Table|Yes|21|2000000000|2000000003|No");
}

#[test]
fn views_filters_and_has_filter_on_a_recordref() {
    // corpus recordref-fieldref/recordref/TestRecordRefFilter.al:14-60, 98-121; corpus:"Test Record vs RecordRef"/RecordVsRecordRef_Filter_CountAgrees, corpus:"Test Record vs RecordRef"/RecordVsRecordRef_GetTable_CopiesFields
    let r = run(
        "procedure F(): Text var RR: RecordRef; D: RecordRef; R: Record \"ALT T\"; i: Integer; s: Text; begin
            for i := 1 to 5 do begin R.\"No.\" := Format(i); R.Grp := i; R.Insert(); end;
            RR.Open(50900);
            s += Format(RR.HasFilter());
            RR.SetView('SORTING(Grp) WHERE(Grp=FILTER(1..3))');
            s += Format(RR.HasFilter()) + Format(RR.Count()) + Format(RR.GetFilters() <> '') + Format(RR.GetView() <> '');
            D.Open(50900);
            D.SetView(RR.GetView());
            s += Format(D.Count());
            RR.Reset();
            s += Format(RR.Count()) + Format(RR.HasFilter());
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "NoYes3YesYes3".to_string() + "5No");
}

#[test]
fn setview_sorting_picks_the_key() {
    // docs: SORTING(...) is SetCurrentKey; corpus:"Test RecordRef Filter"/RecordRef_SetView_FiltersRecords, corpus:"Test RecordRef Filter"/RecordRef_GetView_NonEmpty_ReturnsString uses it with the primary key
    let r = run(
        "procedure F(): Text var RR: RecordRef; R: Record \"ALT T\"; s: Text; begin
            R.\"No.\" := 'A'; R.Grp := 2; R.Insert(); R.\"No.\" := 'B'; R.Grp := 1; R.Insert();
            RR.Open(50900);
            RR.SetView('SORTING(Grp,No.)');
            RR.FindFirst();
            exit(Format(RR.Field(1).Value()));
        end;",
        "F",
    );
    assert_eq!(text(r), "B");
}

#[test]
fn fieldref_caption_validate_and_getfilter() {
    // corpus:"Test FieldRef Metadata"/FieldRef_Name_ReturnsFieldName, corpus:"Test FieldRef Metadata"/FieldRef_Caption_ReturnsCaption, corpus:"Test FieldRef Validate"/FieldRef_Validate_WithNewValue_SetsField, corpus:"Test FieldRef Validate"/FieldRef_Validate_FiresOnValidate_TriggerLog, corpus:"Test FieldRef Validate"/FieldRef_Validate_WithoutValue_ValidatesExisting, corpus:"Test FieldRef Validate"/FieldRef_Validate_NewValueAppearsInTriggerLog, corpus:"Test FieldRef Filter"/FieldRef_SetRange_NoArgs_ClearsFilter
    let r = run(
        "procedure F(): Text var RR: RecordRef; FR: FieldRef; s: Text; begin
            RR.Open(50900);
            s := RR.Field(2).Caption() + '|' + RR.Field(3).Caption() + '|';
            FR := RR.Field(3);
            FR.Validate(4);
            s += Format(FR.Value()) + RR.Field(4).Value() + '|';
            FR.SetRange(1, 3);
            s += FR.GetFilter();
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "The Amount|Grp|4validated 4|1..3");
}

#[test]
fn fieldref_enum_and_option_metadata() {
    // corpus:"FieldRef Enum Ordinal By Index" (index/ordinal/caption/name, out of range),
    // corpus:"Test FieldRef Enum"/FieldRef_GetEnumValueCaptionFromOrdinalValue_ReturnsCaption, corpus:"Test FieldRef Enum"/FieldRef_IsEnum_EnumField_ReturnsTrue, corpus:"Precompiled Field Opt Caption"/FieldRef_OptionCaption_AnswersTheTableFieldCaption, corpus:"Precompiled Field Opt Caption"/Format_OptionValue_AnswersItsCaption
    let r = run(
        "procedure F(): Text var RR: RecordRef; E: FieldRef; O: FieldRef; s: Text; begin
            RR.Open(50900);
            E := RR.Field(5);
            O := RR.Field(6);
            s := Format(E.IsEnum()) + Format(O.IsEnum()) + Format(RR.Field(3).IsEnum()) + '|' + Format(E.EnumValueCount()) + '|';
            s += Format(E.GetEnumValueOrdinal(2)) + E.GetEnumValueName(3) + E.GetEnumValueCaption(1) + E.GetEnumValueCaption(2) + '|';
            s += Format(E.GetEnumValueOrdinal(0)) + Format(E.GetEnumValueOrdinal(4)) + '[' + E.GetEnumValueCaption(4) + ']|';
            s += E.GetEnumValueNameFromOrdinalValue(10) + E.GetEnumValueCaptionFromOrdinalValue(10) + '|';
            s += O.OptionCaption() + '/' + O.OptionMembers() + '/' + O.OptionString() + '|' + Format(O.GetEnumValueOrdinal(3)) + O.GetEnumValueCaption(3);
            exit(s);
        end;",
        "F",
    );
    assert_eq!(
        text(r),
        "YesNoNo|3|5TenNothingFive|-1-1[]|TenTenner|Alpha,Beta,Gamma/A,B,C/A,B,C|2Gamma"
    );
}

#[test]
fn fieldref_testfield_and_fielderror() {
    // corpus recordref-fieldref/fieldref/TestFieldRefFieldError.al:10-100
    let m = err(run(
        "procedure F() var RR: RecordRef; begin RR.Open(50900); RR.Field(3).TestField(); end;",
        "F",
    ));
    assert!(m.starts_with("Grp must have a value in The Table"), "{m}");
    let m = err(run(
        "procedure F() var RR: RecordRef; begin RR.Open(50900); RR.Field(3).Value := 1; RR.Field(3).TestField(2); end;",
        "F",
    ));
    assert!(m.starts_with("Grp must be equal to '2'  in The Table"), "{m}");
    let m = err(run(
        "procedure F() var RR: RecordRef; begin RR.Open(50900); RR.Field(3).FieldError('Custom msg'); end;",
        "F",
    ));
    assert!(m.contains("Grp") && m.contains("Custom msg"), "{m}");
}

#[test]
fn fieldref_record_gives_the_same_buffer_back() {
    let r = run(
        "procedure F(): Integer var RR: RecordRef; B: RecordRef; begin
            RR.Open(50900);
            RR.Field(3).Value := 9;
            B := RR.Field(3).Record();
            exit(B.Field(3).Value());
        end;",
        "F",
    );
    assert_eq!(int(r), 9);
}

#[test]
fn record_id_table_no_equality_format_and_variant() {
    // corpus:"Test Record RecordId"/Record_RecordId_InsertedRecord_HasNonEmptyRecordId, corpus:"Test Record RecordId"/Record_RecordId_TableNo_MatchesTableId, corpus:"Test Record RecordId"/Record_RecordId_CompositeKey_RecordIdContainsAllKeyFields, corpus:"Test BC Metadata Contracts"/RecordRef_KeyCount_ALTUniversal_AtLeastOne, corpus:"Test BC Metadata Contracts"/RecordRef_KeyCount_ALTKeyed_HasMultipleKeys, corpus:"Test BC Metadata Contracts"/RecordId_Equality_SameRecord_IsTrue, corpus:"Test BC Metadata Contracts"/RecordId_Equality_DifferentRecords_IsFalse, corpus:"Test BC Metadata Contracts"/RecordId_Format_ContainsTableAndKey,
    // corpus:"Test Variant Extended"/Variant_IsRecordId_ReturnsTrue_WhenAssignedRecordId
    let r = run(
        "procedure F(): Text var R: Record \"ALT T\"; A: RecordId; B: RecordId; V: Variant; s: Text; begin
            R.\"No.\" := 'X1'; R.Grp := 1; R.Insert();
            R.\"No.\" := 'X2'; R.Insert();
            R.Get('X1'); A := R.RecordId();
            R.Get('X1'); B := R.RecordId();
            s := Format(A = B) + Format(A.TableNo());
            R.Get('X2'); B := R.RecordId();
            s += Format(A = B) + '|' + Format(A);
            V := A;
            s += '|' + Format(V.IsRecordId());
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "Yes50900No|ALT T: X1|Yes");
}

#[test]
fn recordref_recordid_and_get_by_recordid() {
    // corpus:"Test RecordRef Keys"/RecordRef_Get_ByPrimaryKey_FindsRecord (RecRef.Get(Rec.RecordId())), corpus:"Test RecordRef GetSet"/RecordRef_RecordId_InsertedRecord_NonEmpty, corpus:"Test RecordRef GetSet"/RecordRef_Duplicate_CreatesIndependent
    let r = run(
        "procedure F(): Text var R: Record \"ALT T\"; RR: RecordRef; s: Text; begin
            R.\"No.\" := 'X1'; R.Grp := 11; R.Insert();
            R.\"No.\" := 'X2'; R.Grp := 22; R.Insert();
            RR.Open(50900);
            s := Format(RR.Get(R.RecordId())) + Format(RR.Field(3).Value());
            R.Get('X1');
            s += Format(RR.RecordId() = R.RecordId());
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "Yes22No");
}

#[test]
fn field_type_and_class_are_system_options() {
    // corpus:"Test FieldRef Metadata" (Type non-empty, Class = Normal),
    // corpus:"Test FieldRef Enum Kwd Case"/EnumKeywordCase_FieldTypeIsOption_ForEveryCapitalization (an enum field's Type formats as 'Option'),
    // corpus:"TXN Target Namespace Tests"/ExtensionFieldsBelongToTheTableTheExtensionExtends (FieldType::Integer / ::Text)
    let r = run(
        "procedure F(): Text var RR: RecordRef; ft: FieldType; fc: FieldClass; s: Text; begin
            RR.Open(50900);
            ft := RR.Field(3).Type();
            fc := RR.Field(3).Class();
            s := Format(ft) + '/' + Format(fc) + '/' + Format(ft = FieldType::Integer) + Format(fc = FieldClass::Normal) + Format(ft = FieldType::Text);
            s += '|' + Format(RR.Field(5).Type()) + Format(RR.Field(1).Type()) + Format(RR.Field(4).Type()) + Format(RR.Field(7).Type());
            s += '|' + Format(RR.Field(8).Class()) + Format(RR.Field(8).Class() = FieldClass::FlowField);
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "Integer/Normal/YesYesNo|OptionCodeTextBoolean|FlowFieldYes");
}

#[test]
fn gettable_works_on_a_ref_that_was_never_opened_even_through_a_variant() {
    // corpus:"Assert"/RecordIsEmpty, corpus:"Assert"/RecordIsNotEmpty, corpus:"Assert"/TableIsEmpty (Assert.RecordIsEmpty(RecVariant): `RecRef.GetTable(RecVariant)` on a fresh ref)
    let r = run(
        "procedure F(): Text var R: Record \"ALT T\"; V: Variant; RR: RecordRef; s: Text; begin
            R.\"No.\" := 'A'; R.Insert();
            R.SetRange(Grp, 5);
            V := R;
            RR.GetTable(V);
            s := Format(RR.Number) + Format(RR.IsEmpty()) + Format(RR.HasFilter()) + RR.GetFilters();
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "50900YesYesGrp: 5");
}

#[test]
fn field_ref_calc_field_calculates_a_flow_field() {
    // corpus:"Test Relation Target NS Scope"/RelationScope_SameNamespace_FlowField_CountsTheLocalTable: `RecRef.Field(3).CalcField()` makes the
    // FlowField read its count.
    let r = run(
        "procedure F(): Text var T: Record \"ALT T\"; RR: RecordRef; a: Text; begin
            T.\"No.\" := 'A'; T.Insert(); T.\"No.\" := 'B'; T.Insert();
            RR.Open(50902); RR.Init(); RR.Field(1).Value := 'X';
            a := Format(RR.Field(3).Value);
            RR.Field(3).CalcField();
            exit(a + '|' + Format(RR.Field(3).Value));
        end;",
        "F",
    );
    assert_eq!(text(r), "0|2");
}

#[test]
fn field_ref_calc_field_of_a_normal_field_raises_the_calc_fields_error() {
    // corpus-pr2462:"LT EXS Raise Sites" CalcFieldsNormal_AssertError `fieldref_calcfield` (a Decimal field): the CalcFields
    // error with code DB:Ok, through assumption `last-error-flag-runtime-errors`.
    let r = run(
        "procedure F(): Text var RR: RecordRef; begin RR.Open(50900); RR.Field(2).CalcField(); exit(''); end;",
        "F",
    );
    assert!(
        matches!(&r, Err(Signal::Error(e)) if e.code == "DB:Ok"
            && e.message == "The The Amount field in the The Table table must be a FlowField."),
        "{r:?}"
    );
}

#[test]
fn field_ref_calc_field_of_an_unmeasured_field_type_is_refused() {
    let r = run(
        "procedure F(): Text var RR: RecordRef; begin RR.Open(50900); RR.Field(7).CalcField(); exit(''); end;",
        "F",
    );
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("not a FlowField")),
        "{r:?}"
    );
}

#[test]
fn field_type_of_library_typed_fields_formats_as_the_type_name() {
    // corpus:"Probe Platform Options"/FieldRef_Type_TextForEachFieldTypeOfALTUniversal (13=BLOB), corpus:"Probe Platform Options"/FieldType_Names_PrintAsTheTypeNames (RecordID,
    // TableFilter, MediaSet name themselves; Format(.., 0, 2) prints the name, never an ordinal).
    let r = run(
        "procedure F(): Text var RR: RecordRef; s: Text; begin
            RR.Open(50903);
            s := Format(RR.Field(2).Type()) + '|' + Format(RR.Field(3).Type()) + '|' + Format(RR.Field(4).Type())
                + '|' + Format(RR.Field(5).Type()) + '|' + Format(RR.Field(6).Type());
            s += '|' + Format(FieldType::BLOB, 0, 2) + '|' + Format(RR.Field(2).Type(), 0, 2);
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "BLOB|RecordID|TableFilter|Media|MediaSet|BLOB|BLOB");
}

#[test]
fn security_filter_ordinals() {
    // corpus:"Probe Platform Options"/SecurityFilter_Ordinals (read with Format(x, 0, 2), BC 27.5).
    let r = run(
        "procedure F(): Text var R: Record \"ALT T\"; f: SecurityFilter; s: Text; begin
            s := Format(SecurityFilter::Validated, 0, 2) + Format(SecurityFilter::Filtered, 0, 2)
                + Format(SecurityFilter::Ignored, 0, 2) + Format(SecurityFilter::Disallowed, 0, 2);
            Evaluate(f, '3');
            s += '|' + Format(f) + '|' + Format(R.SecurityFiltering());
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "0123|Disallowed|Validated");
}

#[test]
fn format_of_a_table_filter_field_nobody_set_is_empty() {
    // Base App's Change Log Management.HasValue ends in `Format(FldRef.Value) <> ''` for a TableFilter
    // field; 16 tests (corpus:"Test Metadata Expanded Perm"/ExpandedPermission_OpenVariable_SeesATenantSetInsertedAfterItsFirstRead, corpus:"Test Metadata Expanded Perm"/InsertTenantGrant) insert such a row and
    // pass on real BC. An unset filter is empty text (assumption: docs/probes-needed.md).
    let r = run(
        "procedure F(): Text var RR: RecordRef; begin
            RR.Open(50903);
            exit('[' + Format(RR.Field(4).Value) + ']');
        end;",
        "F",
    );
    assert_eq!(text(r), "[]");
}

#[test]
fn ascending_sets_and_reads_the_sort_direction_like_the_record_method() {
    // Doc (RecordRef.Ascending): the same as Record.Ascending, which corpus:"Test Record Sort"/Record_Ascending_Default_IsAscending pins.
    // Base Application's "Selection Filter Management" calls `TempRecRef.Ascending(true)`.
    let r = run(
        "procedure F(): Text var RR: RecordRef; R: Text; begin
            RR.Open(50900);
            RR.Field(1).Value := 'A'; RR.Insert(); RR.Init(); RR.Field(1).Value := 'B'; RR.Insert();
            R := Format(RR.Ascending());
            RR.Ascending(false);
            R += Format(RR.Ascending());
            RR.FindSet(); R += Format(RR.Field(1).Value);
            RR.Ascending(true); RR.FindSet(); R += Format(RR.Field(1).Value);
            exit(R);
        end;",
        "F",
    );
    assert_eq!(text(r), "YesNoBA");
}

#[test]
fn set_rec_filter_filters_the_primary_key_to_the_current_values() {
    // Doc (RecordRef.SetRecFilter): the same as Record.SetRecFilter, pinned by
    // corpus:"Test Filter Advanced Contracts"/SetRecFilter_AfterGet_ExactRecord, corpus:"Test Filter Advanced Contracts"/SetRecFilter_FindFirst_AlwaysReturnsSameRecord (one record, the one that was current).
    let r = run(
        "procedure F(): Text var RR: RecordRef; R: Text; begin
            RR.Open(50900);
            RR.Field(1).Value := 'A'; RR.Insert(); RR.Init(); RR.Field(1).Value := 'B'; RR.Insert();
            RR.FindFirst();
            RR.SetRecFilter();
            R := Format(RR.Count()) + RR.Field(1).GetFilter();
            exit(R);
        end;",
        "F",
    );
    assert_eq!(text(r), "1A");
}

#[test]
fn current_key_index_numbers_the_keys_and_the_hidden_system_id_key() {
    // corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_NumbersTheKeysAndTheHiddenSystemIdKey, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_OutsideTheKeys_RaisesKeyNotFound (KeyCount counts the hidden key last;
    // CurrentKeyIndex(n) selects, the hidden key is `System ID`), corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_OutsideTheKeys_RaisesKeyNotFound, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_KeepsTheDirection_AndResetGoesBackToTheFirstKey (outside 1..KeyCount raises
    // DB:KeyNotFound), corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_KeepsTheDirection_AndResetGoesBackToTheFirstKey, corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_AfterGetTable_FollowsTheRecordsCurrentKey (the direction stays, Reset goes back to key 1), corpus:"Probe RecordRef Key Index"/CurrentKeyIndex_AfterGetTable_FollowsTheRecordsCurrentKey, corpus:"Probe RecordRef Key Index"/SeedComposite (GetTable
    // follows the record's key; fields no key starts with report -1).
    let r = run(
        "procedure F(): Text var RR: RecordRef; R: Record \"ALT Keys\"; KR: KeyRef; i: Integer; s: Text; begin
            RR.Open(50904);
            KR := RR.KeyIndex(5); s := KR.FieldIndex(1).Name() + ';';
            s += Format(RR.KeyCount()) + '|' + Format(RR.CurrentKeyIndex()) + RR.CurrentKey() + '|';
            for i := 1 to RR.KeyCount() do begin
                RR.CurrentKeyIndex(i);
                s += Format(RR.CurrentKeyIndex()) + '=' + RR.CurrentKey() + ';';
            end;
            asserterror RR.CurrentKeyIndex(0);
            s += '|' + GetLastErrorText() + '|' + GetLastErrorCode();
            asserterror RR.CurrentKeyIndex(6);
            s += '|' + GetLastErrorText();
            RR.CurrentKeyIndex(2); RR.Ascending(false); RR.CurrentKeyIndex(1);
            s += '|' + Format(RR.Ascending());
            RR.CurrentKeyIndex(4); RR.Reset();
            s += '|' + Format(RR.CurrentKeyIndex());
            R.SetCurrentKey(B, A); RR.GetTable(R);
            s += '|' + Format(RR.CurrentKeyIndex()) + RR.CurrentKey();
            R.SetCurrentKey(C); RR.GetTable(R);
            s += '|' + Format(RR.CurrentKeyIndex()) + RR.CurrentKey();
            exit(s);
        end;",
        "F",
    );
    assert_eq!(
        text(r),
        "$systemId;5|1Id|1=Id;2=A;3=B,A;4=D;5=System ID;|The ALT Keys table does not have an active key at index 0.|DB:KeyNotFound|The ALT Keys table does not have an active key at index 6.|No|1|3B,A|-1C"
    );
}

#[test]
fn a_tableextension_key_on_systemrowversion_is_visible_through_keyref() {
    // A key a table extension declares on SystemRowVersion is a key of the table; KeyRef sees it
    // after the declared keys and before the implicit SystemId key (same order as
    // corpus:"Probe RecordRef Contracts"/KeyRefAndFieldRef_Active_AreTrue_KeyCount).
    let r = run(
        "procedure F(): Text var RR: RecordRef; KR: KeyRef; i: Integer; s: Text; begin
            RR.Open(50960);
            for i := 1 to RR.KeyCount() do begin
                KR := RR.KeyIndex(i);
                s += Format(KR.FieldCount()) + ':' + KR.FieldIndex(1).Name() + ';';
            end;
            exit(s);
        end;",
        "F",
    );
    assert_eq!(text(r), "1:Id;1:timestamp;1:$systemId;");
}

#[test]
fn systemrowversion_is_field_0_through_fieldno_number_and_field() {
    // corpus:"Test Key RowVersion Removed"/CountSingleFieldKeys, corpus:"Test Key RowVersion Removed"/AssertRowVersionKey pins that KeyRef.FieldIndex(1).Number()
    // equals FieldNo(SystemRowVersion); the rowversion sits at field id 0 (record/TestCalcFormulaSystemFieldsTests
    // .Codeunit.al:213-215), which is also what a real project reads (`KeyRef.FieldIndex(1).Number = 0`).
    // Pinned by corpus:"Probe RowVer FieldActive" (name `timestamp`, FieldExist(0) false). The other system fields keep their numbers.
    let r = run(
        "procedure F(): Text var RR: RecordRef; KR: KeyRef; R: Record \"ALT RV\"; begin
            RR.Open(50960);
            KR := RR.KeyIndex(2);
            exit(Format(KR.FieldIndex(1).Number()) + '|' + Format(R.FieldNo(SystemRowVersion)) + '|' +
                Format(R.FieldNo(SystemId)) + '|' + Format(RR.Field(0).Name()) + '|' + Format(RR.FieldExist(0)) + '|' +
                Format(RR.Field(R.FieldNo(SystemRowVersion)).Number()));
        end;",
        "F",
    );
    assert_eq!(text(r), "0|0|2000000000|timestamp|No|0");
}

// corpus:"PW Record Misc Probe"/RemovedField_FieldCountExistAndIndex, corpus:"PW Record Misc Probe"/RemovedField_FieldNError, corpus:"PW Record Misc Probe"/RemovedField_RecordFieldNoAndFieldActive (BC 27.5): a field with ObsoleteState = Removed is not counted, not listed and does
// not exist; RecordRef.Field of it raises MetadataObsolete with the reason.
#[test]
fn a_removed_field_is_not_enumerated_and_its_field_call_raises_the_obsolete_error() {
    let out = text(run(
        "procedure F(): Text var R: RecordRef; F: FieldRef; S: Text; I: Integer; begin
            R.Open(50910); S := Format(R.FieldCount()) + Format(R.FieldExist(3)) + Format(R.FieldExist(4)) + ',';
            for I := 1 to R.FieldCount() do S += R.FieldIndex(I).Name + '(' + Format(R.FieldIndex(I).Number) + ') ';
            asserterror F := R.Field(3); exit(S + '|' + GetLastErrorText() + '|' + GetLastErrorCode()); end;",
        "F",
    ));
    assert_eq!(
        out,
        "3NoYes,Id(1) Txt(2) Last(4) |Field Gone (3) of table ALT Removed (50910) is obsoleted, reason: probe|MetadataObsolete"
    );
}

#[test]
fn filter_group_assigns_as_a_property_of_a_record_ref() {
    // `RecRef.FilterGroup := 2` is the setter form of `RecRef.FilterGroup(2)` (Base Application's Find Record
    // Management does it). RecordRef.FilterGroup itself is an assumption: no corpus test calls it
    // (docs/probes-needed.md).
    let r = run(
        "procedure F(): Text var RR: RecordRef; s: Text; begin
            RR.Open(50900);
            s := Format(RR.FilterGroup());
            RR.FilterGroup := 2;
            s += '|' + Format(RR.FilterGroup);
            RR.FilterGroup := 0;
            exit(s + '|' + Format(RR.FilterGroup()));
        end;",
        "F",
    );
    assert_eq!(text(r), "0|2|0");
}

#[test]
fn get_of_a_record_id_on_a_record_ref_never_opened_opens_it_when_the_row_exists() {
    // misc/lt-probes-needed-4 batch 4 (W4 RecRef Get Tests): Get_OnUnopenedRecordRef_ExistingRow and _MissingRow.
    let r = run(
        "procedure F(): Text var RR: RecordRef; T: Record \"ALT T\"; Ok: Boolean; s: Text; begin
            T.\"No.\" := 'A'; T.Insert();
            Ok := RR.Get(T.RecordId());
            s := Format(Ok) + '|' + Format(RR.Number() = T.RecordId().TableNo());
            T.\"No.\" := 'MISSING';
            Clear(RR);
            Ok := RR.Get(T.RecordId());
            s += '|' + Format(Ok) + '|' + Format(RR.Number());
            if not RR.Get(T.RecordId()) then RR.Open(T.RecordId().TableNo());
            exit(s + '|' + Format(RR.Number() = T.RecordId().TableNo()));
        end;",
        "F",
    );
    assert_eq!(text(r), "Yes|Yes|No|0|Yes");
}

#[test]
fn date_and_boolean_to_text_are_the_default_format() {
    // Customer Mgt.CalcLastPaymentInfo: `Posting Date.ToText()`, `(a < b).ToText()`.
    let r = run(
        "procedure F(): Text var D: Date; B: Boolean; begin D := DMY2Date(5, 3, 2024); B := true;
            exit(D.ToText() + '|' + B.ToText() + '|' + Format(D)); end;",
        "F",
    );
    let t = text(r);
    let parts: Vec<&str> = t.split('|').collect();
    assert_eq!(parts[0], parts[2], "{t}");
    assert_eq!(parts[1], "Yes", "{t}");
}

#[test]
fn decimal_to_text_is_the_default_format() {
    // Customer Mgt.CalcLastPaymentInfo: `(-Amount).ToText()` (55 Tests-ERM tests).
    let r = run(
        "procedure F(): Text var D: Decimal; begin D := -12.5; exit(D.ToText() + '|' + Format(D)); end;",
        "F",
    );
    let t = text(r);
    let parts: Vec<&str> = t.split('|').collect();
    assert_eq!(parts[0], parts[1], "{t}");
}

/// Agent Creation Control (2000000297), declared by the System app from BC 28 on, is refused to a Cloud-target app like
/// Object Metadata: `RecordRef.Open` raises before any row is read (corpus:"LT AW Agent Tests"/AgentCreationControl_Rows). An
/// OnPrem app opens it (onprem corpus:"LT AW OnPrem Tests"/AgentCreationControl_Rows); an app of no known target is refused.
#[test]
fn recordref_open_of_agent_creation_control_depends_on_the_app_target() {
    let src = r#"
table 2000000297 "Agent Creation Control" { fields { field(1; ID; Integer) { } } keys { key(PK; ID) { } } }
codeunit 50100 C { procedure Run() var RR: RecordRef; begin RR.Open(2000000297); end; }"#;
    let run = |target: Option<&str>| {
        let mut l = al_testkit::compile(src);
        for a in &mut std::sync::Arc::make_mut(&mut l.program).apps {
            a.target = target.map(String::from);
        }
        al_testkit::Built::new(l).run("Run")
    };
    assert_eq!(
        al_testkit::error_message(run(Some("Cloud"))),
        "You cannot open record 2000000297 from a RecordRef data type when you are using target Cloud."
    );
    assert!(run(Some("OnPrem")).is_ok());
    assert!(matches!(run(None), Err(Signal::Unsupported(_))));
}

/// Printer (2000000039) is refused to a Cloud-target app: `RecordRef.Open` raises the compilation-target error
/// (corpus:"LT Y21 Env Columns"/Y21_Printer_RecordRefRefused Y21_Printer_RecordRefRefused). Another target is not pinned.
#[test]
fn recordref_open_of_printer_is_refused_to_a_cloud_app() {
    let src = r#"
table 2000000039 Printer { fields { field(1; ID; Text[250]) { } } keys { key(PK; ID) { } } }
codeunit 50100 C { procedure Run() var RR: RecordRef; begin RR.Open(2000000039); end; }"#;
    let run = |target: Option<&str>| {
        let mut l = al_testkit::compile(src);
        for a in &mut std::sync::Arc::make_mut(&mut l.program).apps {
            a.target = target.map(String::from);
        }
        al_testkit::Built::new(l).run("Run")
    };
    assert_eq!(
        al_testkit::error_message(run(Some("Cloud"))),
        "You cannot open record 2000000039 from a RecordRef data type when you are using target Cloud."
    );
    assert!(matches!(run(Some("OnPrem")), Err(Signal::Unsupported(_))));
    assert!(matches!(run(None), Err(Signal::Unsupported(_))));
}
