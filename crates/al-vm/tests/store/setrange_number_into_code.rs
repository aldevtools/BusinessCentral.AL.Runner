//! An Integer, BigInteger or Decimal into a Code (or Text) field in the rows of value kind, shape and record state corpus PR
//! 1677 measures (recordref-fieldref/fieldref/SrcIntegerIntoCodeShapes.al, open: assumption setrange-other-type-convert).
//! Every other row keeps its refusal.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::run_in;

const SRC: &str = r#"
table 50296 NIC
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Cod; Code[20]) { }
        field(3; Cod3; Code[3]) { }
        field(4; Txt; Text[20]) { }
        field(5; Num; Integer) { }
        field(6; FF; Code[20]) { FieldClass = FlowFilter; }
        field(7; G; Guid) { }
        field(8; Cod50; Code[50]) { }
        field(9; Dec; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50297 T
{
    procedure RecRange(): Text
    var Rec: Record NIC; V: Variant; V2: Variant; I: Integer;
    begin
        I := 5; V := I; I := 12; V2 := I;
        Rec.SetRange(Cod, V, V2);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecFilterPct1(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecFilterRange(): Text
    var Rec: Record NIC; V: Variant; V2: Variant; I: Integer;
    begin
        I := 5; V := I; I := 12; V2 := I;
        Rec.SetFilter(Cod, '%1..%2', V, V2);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecFilterNe(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetFilter(Cod, '<>%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrFilterNe(): Text
    var R: RecordRef; I: Integer;
    begin
        R.Open(Database::NIC);
        I := 5;
        R.Field(2).SetFilter('<>%1', I);
        exit(R.Field(2).GetFilter());
    end;

    procedure FrFilterOr(): Text
    var R: RecordRef; I: Integer; I2: Integer;
    begin
        R.Open(Database::NIC);
        I := 5; I2 := 12;
        R.Field(2).SetFilter('%1|%2', I, I2);
        exit(R.Field(2).GetFilter());
    end;

    procedure RecCod3Longer(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 12345; V := I;
        Rec.SetRange(Cod3, V);
        exit(Rec.GetFilter(Cod3));
    end;

    procedure FrCod3Longer(): Text
    var R: RecordRef; I: Integer;
    begin
        R.Open(Database::NIC);
        I := 12345;
        R.Field(3).SetRange(I);
        exit(R.Field(3).GetFilter());
    end;

    procedure RecBigInteger(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 123456789L; V := B;
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrBigInteger(): Text
    var R: RecordRef;
    begin
        R.Open(Database::NIC);
        R.Field(2).SetRange(123456789L);
        exit(R.Field(2).GetFilter());
    end;

    procedure RecTemporary(): Text
    var Rec: Record NIC temporary; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrTemporary(): Text
    var Rec: Record NIC temporary; R: RecordRef; I: Integer;
    begin
        R.GetTable(Rec);
        I := 5;
        R.Field(2).SetRange(I);
        exit(R.Field(2).GetFilter());
    end;

    procedure RecFilterGroup1(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.FilterGroup(1);
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrFilterGroup1(): Text
    var R: RecordRef; I: Integer;
    begin
        R.Open(Database::NIC);
        R.FilterGroup(1);
        I := 5;
        R.Field(2).SetRange(I);
        exit(R.Field(2).GetFilter());
    end;

    local procedure Seed(): RecordRef
    var Rec: Record NIC; Src: RecordRef;
    begin
        Rec.DeleteAll();
        Rec.Id := 1; Rec.Num := 5; Rec.Insert();
        Src.Open(Database::NIC);
        Src.FindFirst();
        exit(Src);
    end;

    procedure RecFieldRefValue(): Text
    var Rec: Record NIC; Src: RecordRef;
    begin
        Src := Seed();
        Rec.SetRange(Cod, Src.Field(5).Value());
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrFieldRefValue(): Text
    var R: RecordRef; Src: RecordRef;
    begin
        Src := Seed();
        R.Open(Database::NIC);
        R.Field(2).SetRange(Src.Field(5).Value());
        exit(R.Field(2).GetFilter());
    end;

    procedure RecFilterGroup2(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.FilterGroup(2);
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecTextFilterPct1(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetFilter(Txt, '%1', V);
        exit(Rec.GetFilter(Txt));
    end;

    procedure RecFlowFilter(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetRange(FF, V);
        exit(Rec.GetFilter(FF));
    end;

    procedure RecFilterOr(): Text
    var Rec: Record NIC; V: Variant; V2: Variant; I: Integer;
    begin
        I := 5; V := I; I := 12; V2 := I;
        Rec.SetFilter(Cod, '%1|%2', V, V2);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecTemporaryFilterPct1(): Text
    var Rec: Record NIC temporary; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrVariantFilterNe(): Text
    var R: RecordRef; V: Variant; I: Integer;
    begin
        R.Open(Database::NIC);
        I := 5; V := I;
        R.Field(2).SetFilter('<>%1', V);
        exit(R.Field(2).GetFilter());
    end;

    procedure RecBigIntegerPastMeasured(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 123456790L; V := B;
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrBigIntegerIntoText(): Text
    var R: RecordRef;
    begin
        R.Open(Database::NIC);
        R.Field(4).SetRange(123456789L);
        exit(R.Field(4).GetFilter());
    end;

    procedure RecCod3LongerFilterPct1(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 12345; V := I;
        Rec.SetFilter(Cod3, '%1', V);
        exit(Rec.GetFilter(Cod3));
    end;

    procedure RecVariantAndFieldRefValue(): Text
    var Rec: Record NIC; Src: RecordRef; V: Variant; I: Integer;
    begin
        Src := Seed();
        I := 1; V := I;
        Rec.SetRange(Cod, V, Src.Field(5).Value());
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecGuidCodeFromFieldRefValue(): Text
    var Rec: Record NIC; Src: Record NIC; R: RecordRef;
    begin
        Src.DeleteAll();
        Src.Id := 1;
        Src.Cod50 := '1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9';
        Src.Insert();
        R.Open(Database::NIC);
        R.FindFirst();
        Rec.SetRange(G, R.Field(8).Value());
        exit(Rec.GetFilter(G));
    end;

    procedure RecBigIntegerFilterPct1(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 5L; V := B;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecDecimalFromFieldRefValue(): Text
    var Rec: Record NIC; Src: Record NIC; R: RecordRef;
    begin
        Src.DeleteAll();
        Src.Id := 1; Src.Dec := 1.25; Src.Insert();
        R.Open(Database::NIC);
        R.FindFirst();
        Rec.SetRange(Cod, R.Field(9).Value());
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrNegativeFilterNe(): Text
    var R: RecordRef; I: Integer;
    begin
        R.Open(Database::NIC);
        I := -7;
        R.Field(2).SetFilter('<>%1', I);
        exit(R.Field(2).GetFilter());
    end;

    procedure FrBigIntegerLargeFilterPct1(): Text
    var R: RecordRef; B: BigInteger;
    begin
        R.Open(Database::NIC);
        B := 123456789L;
        R.Field(2).SetFilter('%1', B);
        exit(R.Field(2).GetFilter());
    end;

    procedure FrOpenTemporary(): Text
    var R: RecordRef; I: Integer;
    begin
        R.Open(Database::NIC, true);
        I := 5;
        R.Field(2).SetRange(I);
        exit(R.Field(2).GetFilter());
    end;

    procedure RecTemporaryNegative(): Text
    var Rec: Record NIC temporary; V: Variant; I: Integer;
    begin
        I := -7; V := I;
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecDecimalLongerThanCode3(): Text
    var Rec: Record NIC; V: Variant; D: Decimal;
    begin
        D := 12.25; V := D;
        Rec.SetRange(Cod3, V);
        exit(Rec.GetFilter(Cod3));
    end;

    procedure RecBigLargeFilterPct1(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 123456789L; V := B;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecBigNoRowFilterPct1(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 123456790L; V := B;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecBigPastNoRowFilterPct1(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 123456791L; V := B;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecTxtBigFilterPct1(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 123456789L; V := B;
        Rec.SetFilter(Txt, '%1', V);
        exit(Rec.GetFilter(Txt));
    end;

    procedure RecTextFilterNe(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.SetFilter(Txt, '<>%1', V);
        exit(Rec.GetFilter(Txt));
    end;

    procedure FrCod3LongerFilterPct1(): Text
    var R: RecordRef; I: Integer;
    begin
        R.Open(Database::NIC);
        I := 12345;
        R.Field(3).SetFilter('%1', I);
        exit(R.Field(3).GetFilter());
    end;

    procedure RecFilterGroup3(): Text
    var Rec: Record NIC; V: Variant; I: Integer;
    begin
        I := 5; V := I;
        Rec.FilterGroup(3);
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure RecDecimalFilterPct1(): Text
    var Rec: Record NIC; V: Variant; D: Decimal;
    begin
        D := 1.25; V := D;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrRangeVariantFieldRefValue(): Text
    var R: RecordRef; Src: RecordRef; V: Variant; I: Integer;
    begin
        Src := Seed();
        R.Open(Database::NIC);
        I := 1; V := I;
        R.Field(2).SetRange(V, Src.Field(5).Value());
        exit(R.Field(2).GetFilter());
    end;

    procedure RecBigOneMillion(): Text
    var Rec: Record NIC; V: Variant; B: BigInteger;
    begin
        B := 1000000L; V := B;
        Rec.SetRange(Cod, V);
        exit(Rec.GetFilter(Cod));
    end;

    procedure FrBigFiveMillionFilterPct1(): Text
    var R: RecordRef;
    begin
        R.Open(Database::NIC);
        R.Field(2).SetFilter('%1', 5000000L);
        exit(R.Field(2).GetFilter());
    end;

    procedure RecCodeVariantFilterPct1(): Text
    var Rec: Record NIC; V: Variant; C: Code[20];
    begin
        C := 'ABC'; V := C;
        Rec.SetFilter(Cod, '%1', V);
        exit(Rec.GetFilter(Cod));
    end;
}
"#;

fn refused(routine: &str) {
    match run_in(SRC, "T", routine) {
        Err(Signal::Unsupported(reason)) => {
            assert!(reason.contains("in a shape no cell measures"), "{routine}: {reason}");
            assert!(
                reason.contains("(assumption setrange-other-type-convert)"),
                "{routine}: {reason}"
            );
        }
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

fn flagged_filter(routine: &str) -> String {
    clear_hits();
    let got = match run_in(SRC, "T", routine) {
        Ok(Value::Text(s)) => s.to_string(),
        other => panic!("{routine}: expected a filter, got {other:?}"),
    };
    assert!(
        take_hits().contains(&Assumption::SetRangeOtherTypeConvert),
        "{routine}: not flagged"
    );
    got
}

/// The Format text, through the entry, in the rows of corpus PR 1677 (SrcIntegerIntoCodeShapes.al): RecordForms,
/// FieldRefForms, ValueKinds, TemporaryRecord, FieldRefValueAsValue, OpenTemporaryRecordRef, ExtraRecordShapes1 and 2,
/// ExtraFieldRefShapes, and codeunit 57412 for filter group 1.
#[test]
fn a_number_into_a_code_or_text_field_in_the_measured_rows_is_its_format_text() {
    for (routine, expected) in [
        ("RecRange", "5..12"),
        ("RecFilterPct1", "5"),
        ("RecFilterRange", "5..12"),
        ("RecFilterNe", "<>5"),
        ("FrFilterNe", "<>5"),
        ("FrFilterOr", "5|12"),
        ("RecBigInteger", "123456789"),
        ("FrBigInteger", "123456789"),
        ("RecTemporary", "5"),
        ("FrTemporary", "5"),
        ("FrOpenTemporary", "5"),
        ("RecTemporaryFilterPct1", "5"),
        ("RecTemporaryNegative", "-7"),
        ("RecFilterGroup1", "5"),
        ("FrFilterGroup1", "5"),
        ("RecFilterGroup2", "5"),
        ("RecFieldRefValue", "5"),
        ("FrFieldRefValue", "5"),
        ("RecDecimalFromFieldRefValue", "1.25"),
        ("RecFilterOr", "5|12"),
        ("RecVariantAndFieldRefValue", "1..5"),
        ("RecBigLargeFilterPct1", "123456789"),
        ("RecBigNoRowFilterPct1", "123456790"),
        ("FrBigIntegerLargeFilterPct1", "123456789"),
        ("FrNegativeFilterNe", "<>-7"),
        ("FrVariantFilterNe", "<>5"),
        ("RecTextFilterPct1", "5"),
        ("RecTxtBigFilterPct1", "123456789"),
    ] {
        assert_eq!(flagged_filter(routine), expected, "{routine}");
    }
}

/// Lengths (rec_cod3_longer, fr_cod3_longer) and ExtraRecordShapes2 and ExtraFieldRefShapes (rec_decimal_cod3_longer,
/// rec_setfilter_cod3_longer, fr_setfilter_cod3_longer): a Format text longer than the field raises the string-length error
/// with that text.
#[test]
fn a_number_longer_than_the_code_field_raises_the_length_error() {
    let five = "The length of the string is 5, but it must be less than or equal to 3 characters. Value: 12345";
    for (routine, message) in [
        ("RecCod3Longer", five),
        ("FrCod3Longer", five),
        ("RecCod3LongerFilterPct1", five),
        ("FrCod3LongerFilterPct1", five),
        (
            "RecDecimalLongerThanCode3",
            "The length of the string is 5, but it must be less than or equal to 3 characters. Value: 12.25",
        ),
    ] {
        clear_hits();
        match run_in(SRC, "T", routine) {
            Err(Signal::Error(e)) => {
                assert_eq!(e.code, "StringLengthExceeded", "{routine}");
                assert_eq!(e.message, message, "{routine}");
            }
            other => panic!("{routine}: expected the length error, got {other:?}"),
        }
        assert!(take_hits().contains(&Assumption::SetRangeOtherTypeConvert), "{routine}");
    }
}

/// Rows no cell measures keep their refusal: a FlowFilter; filter group 3; a BigInteger 123456790 in a single-value SetRange
/// form, 123456791 in Record.SetFilter, and BigIntegers of other sizes past 999,999 (1,000,000, 5,000,000: only
/// 123456789 and 123456790 are measured); a BigInteger under 1,000,000 or a Decimal in Record.SetFilter('%1'); a BigInteger
/// into a Text field through FieldRef.SetRange, and an Integer into a Text field through Record.SetFilter('<>%1'); a
/// FieldRef.SetRange range of a Variant and a `FieldRef.Value()`.
#[test]
fn a_number_in_a_row_no_cell_measures_is_refused() {
    for routine in [
        "RecFlowFilter",
        "RecFilterGroup3",
        "RecBigIntegerPastMeasured",
        "RecBigPastNoRowFilterPct1",
        "RecBigIntegerFilterPct1",
        "RecDecimalFilterPct1",
        "FrBigIntegerIntoText",
        "RecTextFilterNe",
        "FrRangeVariantFieldRefValue",
        "RecBigOneMillion",
        "FrBigFiveMillionFilterPct1",
    ] {
        refused(routine);
    }
}

/// A Code in a Variant into a Code field is no pair the cells measure: main's filter in a Record.SetFilter form, unflagged.
#[test]
fn a_code_into_a_code_field_keeps_main() {
    clear_hits();
    match run_in(SRC, "T", "RecCodeVariantFilterPct1") {
        Ok(Value::Text(s)) => assert_eq!(s.as_str(), "ABC"),
        other => panic!("expected a filter, got {other:?}"),
    }
    assert!(!take_hits().contains(&Assumption::SetRangeOtherTypeConvert));
}

/// `Record.SetRange(Field, FR.Value())` of a Code that holds a Guid into a Guid field keeps main's answer, the Guid filter,
/// unflagged: main gives it for one value written in any way but a Variant, and lowering now names this call apart.
#[test]
fn a_guid_code_from_fieldref_value_into_a_guid_field_keeps_main() {
    clear_hits();
    match run_in(SRC, "T", "RecGuidCodeFromFieldRefValue") {
        Ok(Value::Text(s)) => assert_eq!(s.as_str(), "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}"),
        other => panic!("expected a filter, got {other:?}"),
    }
    assert!(!take_hits().contains(&Assumption::SetRangeOtherTypeConvert));
}
