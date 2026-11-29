//! An Integer, BigInteger or Decimal into a Code field in the shapes corpus PR 1677 measures
//! (recordref-fieldref/fieldref/SrcIntegerIntoCodeShapes.al, open: assumption setrange-other-type-convert): the Record forms with
//! a Variant, `Record.SetFilter` with `%1`, `%1..%2` and `<>%1`, `FieldRef.SetFilter` with `<>%1` and `%1|%2`, a temporary
//! record and filter group 1 in the single-value SetRange forms, and `FieldRef.Value()` as the value. Every other shape keeps
//! its refusal.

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

/// SrcIntegerIntoCodeShapes.al RecordForms, FieldRefForms, ValueKinds (rec_biginteger, fr_biginteger),
/// TemporaryAndFilterGroup (temp_setrange_int, rec_filtergroup1, fr_filtergroup1) and FieldRefValueAsValue: the Format text,
/// through the entry.
#[test]
fn a_number_into_a_code_field_in_the_measured_shapes_is_its_format_text() {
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
        ("RecFilterGroup1", "5"),
        ("FrFilterGroup1", "5"),
        ("RecFieldRefValue", "5"),
        ("FrFieldRefValue", "5"),
    ] {
        assert_eq!(flagged_filter(routine), expected, "{routine}");
    }
}

/// SrcIntegerIntoCodeShapes.al Lengths (rec_cod3_longer, fr_cod3_longer): a Format text longer than the field raises the
/// string-length error with that text.
#[test]
fn a_number_longer_than_the_code_field_raises_the_length_error() {
    for routine in ["RecCod3Longer", "FrCod3Longer"] {
        clear_hits();
        match run_in(SRC, "T", routine) {
            Err(Signal::Error(e)) => {
                assert_eq!(e.code, "StringLengthExceeded", "{routine}");
                assert_eq!(
                    e.message,
                    "The length of the string is 5, but it must be less than or equal to 3 characters. Value: 12345",
                    "{routine}"
                );
            }
            other => panic!("{routine}: expected the length error, got {other:?}"),
        }
        assert!(take_hits().contains(&Assumption::SetRangeOtherTypeConvert), "{routine}");
    }
}

/// Shapes neither corpus PR 1552 nor 1677 measures for a number into a Code field keep their refusal: another filter group, a
/// Text field in a Record form, a FlowFilter, another filter text, a temporary record or a Variant in a SetFilter form the
/// cells measure only on a stored record or with typed values, a BigInteger past the measured size, a BigInteger of that size
/// into a Text field, the length error in a SetFilter form, and a Variant with a `FieldRef.Value()` in one range.
#[test]
fn a_number_into_a_code_field_in_another_shape_is_refused() {
    for routine in [
        "RecFilterGroup2",
        "RecTextFilterPct1",
        "RecFlowFilter",
        "RecFilterOr",
        "RecTemporaryFilterPct1",
        "FrVariantFilterNe",
        "RecBigIntegerPastMeasured",
        "FrBigIntegerIntoText",
        "RecCod3LongerFilterPct1",
        "RecVariantAndFieldRefValue",
    ] {
        refused(routine);
    }
}

/// The value kinds the cells use in each shape: a BigInteger, a negative Integer and a Decimal only in the single-value
/// SetRange forms on a stored record in filter group 0 (ValueKinds), an Integer in the other shapes of corpus PR 1677; the
/// BigInteger 123456789 only in those single-value forms; the length error only with an Integer (Lengths). A temporary
/// RecordRef is refused: the cell temp_fr_setrange_int takes it through GetTable of a temporary Record, which the RecordRef
/// does not tell apart from `Open(Table, true)`.
#[test]
fn a_number_kind_no_cell_measures_in_that_shape_is_refused() {
    for routine in [
        "RecBigIntegerFilterPct1",
        "RecDecimalFromFieldRefValue",
        "FrNegativeFilterNe",
        "FrBigIntegerLargeFilterPct1",
        "FrOpenTemporary",
        "FrTemporary",
        "RecTemporaryNegative",
        "RecDecimalLongerThanCode3",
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
