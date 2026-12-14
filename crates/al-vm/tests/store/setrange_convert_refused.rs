//! A value of a pair of types the cells of corpus PR 1552 measure (recordref-fieldref/fieldref/SrcSetRangeConvert.al,
//! SrcFilterConvertKinds.al) is refused in a shape or of a size those cells do not measure (al-vm `setrange_convert`); a value
//! whose cell passes on the earlier conversion keeps it in the measured shape, flagged unless a pin covers that call, and in
//! every shape where a pin or another assumption covers it.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::run_in;

const SRC: &str = r#"
table 50290 SRC
{
    fields
    {
        field(1; Id; Integer) { }
        field(3; Cod; Code[20]) { }
        field(4; Int; Integer) { }
        field(5; Bool; Boolean) { }
        field(6; D; Date) { }
        field(7; G; Guid) { }
        field(8; Dec; Decimal) { }
        field(9; DT; DateTime) { }
        field(10; Cod1; Code[1]) { }
        field(11; Txt2; Text[2]) { }
        field(12; Cod10; Code[10]) { }
        field(13; Cod50; Code[50]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50291 T
{
    procedure GuidSetFilterLetters(): Text
    var R: RecordRef; F: FieldRef; X: Code[20];
    begin
        R.Open(Database::SRC);
        F := R.Field(7);
        X := 'ABC';
        F.SetFilter('%1', X);
        exit(F.GetFilter());
    end;

    procedure GuidSetFilterDigits(): Text
    var R: RecordRef; F: FieldRef; X: Code[20];
    begin
        R.Open(Database::SRC);
        F := R.Field(7);
        X := '123';
        F.SetFilter('%1', X);
        exit(F.GetFilter());
    end;

    procedure GuidSetFilterMixed(): Text
    var R: RecordRef; F: FieldRef; X: Code[20];
    begin
        R.Open(Database::SRC);
        F := R.Field(7);
        X := '1A2B-3C';
        F.SetFilter('%1', X);
        exit(F.GetFilter());
    end;


    procedure GuidSetFilterTextOnTemporary(): Text
    var R: RecordRef; F: FieldRef; T: Text;
    begin
        R.Open(Database::SRC, true);
        F := R.Field(7);
        T := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        F.SetFilter('%1', T);
        exit(F.GetFilter());
    end;

    procedure TrueIntoCodeOnTemporary(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC, true);
        F := R.Field(3);
        B := true;
        F.SetRange(B);
        exit(F.GetFilter());
    end;

    procedure DecimalTextIntoDecimalOnTemporary(): Text
    var R: RecordRef; F: FieldRef; T: Text;
    begin
        R.Open(Database::SRC, true);
        F := R.Field(8);
        T := '1.5';
        F.SetRange(T);
        exit(F.GetFilter());
    end;

    procedure DateIntoDateTimeOnTemporary(): Text
    var R: RecordRef; F: FieldRef; D: Date;
    begin
        R.Open(Database::SRC, true);
        F := R.Field(9);
        D := 20240101D;
        F.SetRange(D);
        exit(F.GetFilter());
    end;

    procedure BlankOptionIntoDate(): Text
    var R: RecordRef; F: FieldRef; O: Option " ",One;
    begin
        R.Open(Database::SRC);
        F := R.Field(6);
        O := O::" ";
        F.SetRange(O);
        exit(F.GetFilter());
    end;

    procedure RecordTyped(): Text
    var Rec: Record SRC; C: Code[20];
    begin
        C := 'ABC';
        Rec.SetRange(Int, C);
        exit(Rec.GetFilter(Int));
    end;

    procedure RecordTwoVariants(): Text
    var Rec: Record SRC; V: Variant;
    begin
        V := 'ABC';
        Rec.SetRange(Int, V, V);
        exit(Rec.GetFilter(Int));
    end;

    procedure RecordSetFilterVariant(): Text
    var Rec: Record SRC; V: Variant;
    begin
        V := 'ABC';
        Rec.SetFilter(Int, '%1', V);
        exit(Rec.GetFilter(Int));
    end;

    procedure RecordSetFilterIntegerIntoCode(): Text
    var Rec: Record SRC; I: Integer;
    begin
        I := 5;
        Rec.SetFilter(Cod, '%1', I);
        exit(Rec.GetFilter(Cod));
    end;

    procedure Temporary(): Text
    var R: RecordRef; F: FieldRef; C: Code[20];
    begin
        R.Open(Database::SRC, true);
        F := R.Field(4);
        C := 'ABC';
        F.SetRange(C);
        exit(F.GetFilter());
    end;

    procedure FilterGroupTwo(): Text
    var R: RecordRef; F: FieldRef; C: Code[20];
    begin
        R.Open(Database::SRC);
        R.FilterGroup(2);
        F := R.Field(4);
        C := 'ABC';
        F.SetRange(C);
        exit(F.GetFilter());
    end;

    procedure OtherFilterText(): Text
    var R: RecordRef; F: FieldRef; C: Code[20];
    begin
        R.Open(Database::SRC);
        F := R.Field(4);
        C := 'ABC';
        F.SetFilter('<>%1', C);
        exit(F.GetFilter());
    end;

    procedure KeyRefField(): Text
    var R: RecordRef; K: KeyRef; F: FieldRef; C: Code[20];
    begin
        R.Open(Database::SRC);
        K := R.KeyIndex(1);
        F := K.FieldIndex(1);
        C := 'ABC';
        F.SetRange(C);
        exit(F.GetFilter());
    end;

    procedure IntegerTwoIntoBoolean(): Text
    var R: RecordRef; F: FieldRef; I: Integer;
    begin
        R.Open(Database::SRC);
        F := R.Field(5);
        I := 2;
        F.SetRange(I);
        exit(F.GetFilter());
    end;

    procedure DecimalThreePlacesIntoCode(): Text
    var R: RecordRef; F: FieldRef; X: Decimal;
    begin
        R.Open(Database::SRC);
        F := R.Field(3);
        X := 1.125;
        F.SetRange(X);
        exit(F.GetFilter());
    end;

    procedure EmptyTextIntoGuid(): Text
    var R: RecordRef; F: FieldRef; T: Text;
    begin
        R.Open(Database::SRC);
        F := R.Field(7);
        T := '';
        F.SetRange(T);
        exit(F.GetFilter());
    end;

    procedure NegativeIntegerIntoDate(): Text
    var R: RecordRef; F: FieldRef; I: Integer;
    begin
        R.Open(Database::SRC);
        F := R.Field(6);
        I := -3;
        F.SetRange(I);
        exit(F.GetFilter());
    end;

    procedure DigitsIntoIntegerOnTemporary(): Text
    var R: RecordRef; F: FieldRef; C: Code[20];
    begin
        R.Open(Database::SRC, true);
        F := R.Field(4);
        C := '123';
        F.SetRange(C);
        exit(F.GetFilter());
    end;

    procedure TextIntoCodeOnRecord(): Text
    var Rec: Record SRC; T: Text;
    begin
        T := 'abc';
        Rec.SetRange(Cod, T);
        exit(Rec.GetFilter(Cod));
    end;
    procedure DigitsIntoDecimalOnTemporary(): Text
    var R: RecordRef; F: FieldRef; T: Text;
    begin
        R.Open(Database::SRC, true);
        F := R.Field(8);
        T := '5';
        F.SetRange(T);
        exit(F.GetFilter());
    end;

    procedure GuidSetFilterHexNoHyphens(): Text
    var R: RecordRef; F: FieldRef; T: Text;
    begin
        R.Open(Database::SRC);
        F := R.Field(7);
        T := 'ABCDEFABCDEFABCDEFABCDEFABCDEFAB';
        F.SetFilter('%1', T);
        exit(F.GetFilter());
    end;

    procedure GuidSetFilterHexNoHyphensPadded(): Text
    var R: RecordRef; F: FieldRef; T: Text;
    begin
        R.Open(Database::SRC);
        F := R.Field(7);
        T := ' ABCDEFABCDEFABCDEFABCDEFABCDEFAB';
        F.SetFilter('%1', T);
        exit(F.GetFilter());
    end;

    procedure FalseIntoCode(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC);
        F := R.Field(3);
        B := false;
        F.SetFilter('%1', B);
        exit(F.GetFilter());
    end;

    procedure FalseIntoCode1(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC);
        F := R.Field(10);
        B := false;
        F.SetRange(B);
        exit(F.GetFilter());
    end;

    procedure TrueIntoCode1(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC);
        F := R.Field(10);
        B := true;
        F.SetRange(B);
        exit(F.GetFilter());
    end;

    procedure FalseIntoCodeOnTemporary(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC, true);
        F := R.Field(3);
        B := false;
        F.SetRange(B);
        exit(F.GetFilter());
    end;

    procedure TrueIntoText2(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC);
        F := R.Field(11);
        B := true;
        F.SetRange(B);
        exit(F.GetFilter());
    end;

    procedure FalseIntoCode10(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC);
        F := R.Field(12);
        B := false;
        F.SetRange(B);
        exit(F.GetFilter());
    end;

    procedure TrueIntoCode(): Text
    var R: RecordRef; F: FieldRef; B: Boolean;
    begin
        R.Open(Database::SRC);
        F := R.Field(3);
        B := true;
        F.SetRange(B);
        exit(F.GetFilter());
    end;

    procedure DecimalTextVariant(): Text
    var R: RecordRef; F: FieldRef; V: Variant;
    begin
        R.Open(Database::SRC);
        F := R.Field(8);
        V := '1.5';
        F.SetRange(V);
        exit(F.GetFilter());
    end;

    procedure DecimalCodeVariant(): Text
    var R: RecordRef; F: FieldRef; V: Variant; C: Code[10];
    begin
        R.Open(Database::SRC);
        F := R.Field(8);
        C := '1.5';
        V := C;
        F.SetRange(V);
        exit(F.GetFilter());
    end;

    procedure DecimalOtherTextVariant(): Text
    var R: RecordRef; F: FieldRef; V: Variant;
    begin
        R.Open(Database::SRC);
        F := R.Field(8);
        V := '2.25';
        F.SetRange(V);
        exit(F.GetFilter());
    end;

    procedure DecimalTextVariantOnTemporary(): Text
    var R: RecordRef; F: FieldRef; V: Variant;
    begin
        R.Open(Database::SRC, true);
        F := R.Field(8);
        V := '1.5';
        F.SetRange(V);
        exit(F.GetFilter());
    end;
    procedure GuidRecFilterGroup1(): Text
    var R: Record SRC; T: Text;
    begin
        T := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.FilterGroup(1);
        R.SetFilter(G, '<>%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterOtherText(): Text
    var R: Record SRC; T: Text;
    begin
        T := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter(G, '<%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterOtherInvalid(): Text
    var R: Record SRC; T: Text;
    begin
        T := '1A2B-3C';
        R.SetFilter(G, '<>%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterPadded(): Text
    var R: Record SRC; T: Text;
    begin
        T := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        R.SetFilter(G, '<>%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterPaddedLabel(): Text
    var R: Record SRC; L: Label ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}', Locked = true;
    begin
        R.SetFilter(G, '<>%1', L);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterPairPadded(): Text
    var R: Record SRC; T: Text; G1: Guid;
    begin
        T := '  {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}  ';
        Evaluate(G1, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter(G, '%1|%2', G1, T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterPairLowerNoBraces(): Text
    var R: Record SRC; T: Text; T2: Text;
    begin
        T := '1f2e3d4c-5b6a-4978-8695-a4b3c2d1e0f9';
        T2 := '{00000000-0000-0000-0000-000000000000}';
        R.SetFilter(G, '%1|%2', T2, T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterPairPaddedBesideNull(): Text
    var R: Record SRC; T: Text; G1: Guid;
    begin
        T := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Evaluate(G1, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter(G, '%1|%2', G1, T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterPairXyVariable(): Text
    var R: Record SRC; C: Code[50]; G1: Guid;
    begin
        C := 'XY';
        Evaluate(G1, '{00000000-0000-0000-0000-000000000000}');
        R.SetFilter(G, '%1|%2', G1, C);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterFourLetters(): Text
    var R: Record SRC; T: Text;
    begin
        T := 'ABCD';
        R.SetFilter(G, '%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidFieldRefFilterHex32Lower(): Text
    var R: RecordRef; F: FieldRef; T: Text;
    begin
        R.Open(Database::SRC);
        F := R.Field(7);
        T := '1f2e3d4c5b6a49788695a4b3c2d1e0f9';
        F.SetFilter('%1', T);
        exit(F.GetFilter());
    end;

    procedure GuidRecFilterNotEqualMeasured(): Text
    var R: Record SRC; T: Text;
    begin
        T := '1f2e3d4c5b6a49788695a4b3c2d1e0f9';
        R.SetFilter(G, '<>%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterFieldRefValue(): Text
    var R: Record SRC; RR: RecordRef; FR: FieldRef;
    begin
        R.Cod50 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        RR.GetTable(R);
        FR := RR.Field(13);
        R.SetFilter(G, '<>%1', FR.Value());
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterFieldRefValueInvalid(): Text
    var R: Record SRC; RR: RecordRef; FR: FieldRef;
    begin
        R.Cod50 := 'XY';
        RR.GetTable(R);
        FR := RR.Field(13);
        R.SetFilter(G, '>%1', FR.Value());
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterFieldRefValueGroup1(): Text
    var R: Record SRC; RR: RecordRef; FR: FieldRef;
    begin
        R.Cod50 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        RR.GetTable(R);
        FR := RR.Field(13);
        R.FilterGroup(1);
        R.SetFilter(G, '<>%1', FR.Value());
        exit(R.GetFilter(G));
    end;

    procedure GuidFieldRefFilterPct1FieldRefValue(): Text
    var R: Record SRC; RR: RecordRef; FR: FieldRef; F: FieldRef;
    begin
        R.Cod50 := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        RR.GetTable(R);
        FR := RR.Field(13);
        F := RR.Field(7);
        F.SetFilter('%1', FR.Value());
        exit(F.GetFilter());
    end;

    procedure GuidFieldRefFilterNotEqualFieldRefValue(): Text
    var R: Record SRC; RR: RecordRef; FR: FieldRef; F: FieldRef;
    begin
        R.Cod50 := '1f2e3d4c5b6a49788695a4b3c2d1e0f9';
        RR.GetTable(R);
        FR := RR.Field(13);
        F := RR.Field(7);
        F.SetFilter('<>%1', FR.Value());
        exit(F.GetFilter());
    end;

    procedure GuidTemporaryRecGreater(): Text
    var R: Record SRC temporary; T: Text[100];
    begin
        T := '1f2e3d4c5b6a49788695a4b3c2d1e0f9';
        R.SetFilter(G, '>%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidTemporaryRecRangeInvalid(): Text
    var R: Record SRC temporary; T: Code[20];
    begin
        T := 'XY';
        R.SetRange(G, T);
        exit(R.GetFilter(G));
    end;
    procedure GuidRecFilterLowerLetters(): Text
    var R: Record SRC; T: Text;
    begin
        T := 'abcd';
        R.SetFilter(G, '%1', T);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterLabelLetters(): Text
    var R: Record SRC; L: Label 'ABCD', Locked = true;
    begin
        R.SetFilter(G, '%1', L);
        exit(R.GetFilter(G));
    end;

    procedure GuidRecFilterPairPaddedXy(): Text
    var R: Record SRC; T: Text; X: Text;
    begin
        T := ' {1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        X := 'XY';
        R.SetFilter(G, '%1|%2', T, X);
        exit(R.GetFilter(G));
    end;
}
"#;

fn refused(routine: &str) {
    match run_in(SRC, "T", routine) {
        Err(Signal::Unsupported(reason)) => {
            assert!(reason.contains("in a shape no cell measures"), "{routine}: {reason}")
        }
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

fn filter(routine: &str) -> String {
    match run_in(SRC, "T", routine) {
        Ok(Value::Text(s)) => s.to_string(),
        other => panic!("{routine}: expected a filter, got {other:?}"),
    }
}

#[test]
fn a_measured_pair_in_another_shape_is_refused() {
    for routine in [
        "RecordTyped",
        "RecordTwoVariants",
        "RecordSetFilterVariant",
        "RecordSetFilterIntegerIntoCode",
        "Temporary",
        "FilterGroupTwo",
        "OtherFilterText",
        "KeyRefField",
    ] {
        refused(routine);
    }
}

#[test]
fn a_value_no_cell_measures_is_refused() {
    for routine in [
        "IntegerTwoIntoBoolean",
        "DecimalThreePlacesIntoCode",
        "EmptyTextIntoGuid",
        "NegativeIntegerIntoDate",
    ] {
        refused(routine);
    }
}

#[test]
fn a_cell_that_passes_on_the_earlier_conversion_keeps_it() {
    // Code123_Int: digits into an Integer field are that number, also on a temporary table, through the assumption
    // text-digits-to-integer (the cover `Cell::MainEveryShape` names for this arm).
    clear_hits();
    assert_eq!(filter("DigitsIntoIntegerOnTemporary"), "123");
    assert!(take_hits().contains(&Assumption::TextDigitsToInteger));
    // A Text into a Code field is no pair the cells measure.
    assert_eq!(filter("TextIntoCodeOnRecord"), "ABC");
}

/// SrcFilterConvertKinds.al:1730-1819 (CodeABC_G, Code123_G, TxtXY_G) route e: `FieldRef.SetFilter('%1', X)` of a typed text that
/// is no Guid raises the Guid format error itself, without the filter error around it.
#[test]
fn a_typed_text_that_is_no_guid_in_setfilter_raises_the_guid_format_error() {
    for x in ["GuidSetFilterLetters", "GuidSetFilterDigits"] {
        match run_in(SRC, "T", x) {
            Err(Signal::Error(e)) => {
                assert_eq!(e.code, "InvalidGuidFormat", "{x}");
                assert_eq!(e.message, al_builtins::native::INVALID_GUID_FORMAT, "{x}");
            }
            other => panic!("{x}: expected the Guid format error, got {other:?}"),
        }
    }
    // A text of another form than letters or digits (here: hex digits and a hyphen) is not measured, nor are 32 hexadecimal
    // characters without hyphens with a blank around them. Exactly 32 are a Guid (corpus PR 1985 GuidSetFilterMixedCells.al
    // Fr_Hex32Letters_Txt, line 2052; assumption setrange-guid-text-setfilter).
    refused("GuidSetFilterMixed");
    refused("GuidSetFilterHexNoHyphensPadded");
    clear_hits();
    assert_eq!(
        filter("GuidSetFilterHexNoHyphens"),
        "{ABCDEFAB-CDEF-ABCD-EFAB-CDEFABCDEFAB}"
    );
    assert!(take_hits().contains(&Assumption::SetRangeGuidTextSetFilter));
}

/// The cells that pass on the earlier conversion are measured on a table that is not temporary only.
#[test]
fn a_cell_of_the_earlier_conversion_in_another_shape_is_refused() {
    for routine in [
        "GuidSetFilterTextOnTemporary",
        "TrueIntoCodeOnTemporary",
        "FalseIntoCodeOnTemporary",
        "DecimalTextIntoDecimalOnTemporary",
        "DateIntoDateTimeOnTemporary",
        "DigitsIntoDecimalOnTemporary",
        "DecimalTextVariantOnTemporary",
    ] {
        refused(routine);
    }
}

/// In the measured shape a cell that passes on the earlier conversion runs through its entry: true into a Code[20] field
/// (BoolTrue_Cod, open corpus PR 1552) through setrange-bool-into-text, which owns every Boolean into a Code or Text field; a
/// Decimal text through setrange-other-type-convert, unless a pin covers that call: `1.5` in a Variant given to
/// FieldRef.SetRange (corpus:"LT FRM Numeric Tests"/Filter_Dec_Range).
#[test]
fn a_cell_of_the_earlier_conversion_in_the_measured_shape_is_flagged_unless_pinned() {
    clear_hits();
    assert_eq!(filter("TrueIntoCode"), "YES");
    let hits = take_hits();
    assert!(hits.contains(&Assumption::SetRangeBoolIntoText), "{hits:?}");
    assert!(!hits.contains(&Assumption::SetRangeOtherTypeConvert), "{hits:?}");
    clear_hits();
    assert_eq!(filter("DecimalTextVariant"), "1.5");
    assert!(!take_hits().contains(&Assumption::SetRangeOtherTypeConvert));
    // The pin measures the Text '1.5' only: a Code, or another Decimal text, in the same call runs through the entry.
    for (routine, expected) in [("DecimalCodeVariant", "1.5"), ("DecimalOtherTextVariant", "2.25")] {
        clear_hits();
        assert_eq!(filter(routine), expected, "{routine}");
        assert!(take_hits().contains(&Assumption::SetRangeOtherTypeConvert), "{routine}");
    }
}

/// SrcSetRangeConvert.al Opt_D_* measures the Option member `One`; a blank member is not measured.
#[test]
fn a_blank_option_member_into_a_date_is_refused() {
    refused("BlankOptionIntoDate");
}

/// False into a Code field is main's answer, `NO` (SrcFilterBoolIntoText.al:178-192 BoolFalse_Cod, corpus PR 1575, al-runner issue 9026),
/// in the measured shape through the entry setrange-bool-into-text; refused on a temporary table
/// (`a_cell_of_the_earlier_conversion_in_another_shape_is_refused`).
#[test]
fn false_into_a_code_field_is_its_format_text_through_its_own_entry() {
    clear_hits();
    assert_eq!(filter("FalseIntoCode"), "NO");
    let hits = take_hits();
    assert!(hits.contains(&Assumption::SetRangeBoolIntoText), "{hits:?}");
    assert!(!hits.contains(&Assumption::SetRangeOtherTypeConvert), "{hits:?}");
}

/// SrcFilterBoolIntoText.al:421-436 (BoolFalse_Cod10) and 533-548 (BoolTrue_Txt2, corpus PR 1575, al-runner issue 9205): false into
/// a Code[10] field is `NO`; true into a Text[2] field raises the string-length error with `Yes`; both through the entry
/// setrange-bool-into-text.
#[test]
fn a_boolean_into_a_code_or_text_field_of_any_length_follows_the_measured_rule() {
    clear_hits();
    assert_eq!(filter("FalseIntoCode10"), "NO");
    assert!(take_hits().contains(&Assumption::SetRangeBoolIntoText));
    clear_hits();
    match run_in(SRC, "T", "TrueIntoText2") {
        Err(Signal::Error(e)) => {
            assert_eq!(e.code, "StringLengthExceeded");
            assert_eq!(
                e.message,
                "The length of the string is 3, but it must be less than or equal to 2 characters. Value: Yes"
            );
        }
        other => panic!("expected the length error, got {other:?}"),
    }
    assert!(take_hits().contains(&Assumption::SetRangeBoolIntoText));
}

/// A Boolean into a Code field on a temporary table is a shape no cell of setrange-bool-into-text measures: the refusal names
/// that entry (al-runner issue 9205), for false and for true.
#[test]
fn a_boolean_into_a_code_field_in_another_shape_is_refused_naming_its_entry() {
    for routine in ["TrueIntoCodeOnTemporary", "FalseIntoCodeOnTemporary"] {
        match run_in(SRC, "T", routine) {
            Err(Signal::Unsupported(reason)) => {
                assert!(reason.contains("in a shape no cell measures"), "{routine}: {reason}");
                assert!(
                    reason.contains("(assumption setrange-bool-into-text)"),
                    "{routine}: {reason}"
                );
            }
            other => panic!("{routine}: expected a refusal, got {other:?}"),
        }
    }
}

/// SrcFilterBoolIntoText.al:226-240 (BoolFalse_Cod1) and 274-288 (BoolTrue_Cod1, corpus PR 1575): a Boolean into a Code[1] field
/// raises the string-length error with the Format text of the value (`No`, `Yes`, not upper case), through the entry
/// setrange-bool-into-text.
#[test]
fn a_boolean_longer_than_a_code_field_raises_the_length_error_with_its_format_text() {
    for (routine, message) in [
        (
            "FalseIntoCode1",
            "The length of the string is 2, but it must be less than or equal to 1 characters. Value: No",
        ),
        (
            "TrueIntoCode1",
            "The length of the string is 3, but it must be less than or equal to 1 characters. Value: Yes",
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
        let hits = take_hits();
        assert!(hits.contains(&Assumption::SetRangeBoolIntoText), "{routine}: {hits:?}");
        assert!(
            !hits.contains(&Assumption::SetRangeOtherTypeConvert),
            "{routine}: {hits:?}"
        );
    }
}

/// GuidFieldTextFilter.al (corpus PR 2022, assumption guid-field-text-filter) measures filter group 0, the filter texts `%1`,
/// `<>%1` and `>%1` and eleven texts: another filter group, another filter text and another invalid text refuse. (A padded
/// text is measured by corpus PR 1985, the entry setrange-guid-text-setfilter: the test below.)
#[test]
fn a_text_into_a_guid_field_outside_the_measured_shape_is_refused() {
    for routine in [
        "GuidRecFilterGroup1",
        "GuidRecFilterOtherText",
        "GuidRecFilterOtherInvalid",
    ] {
        refused(routine);
    }
}

/// A Text of 32 hexadecimal digits in `Record.SetFilter(G, '<>%1', T)` is served through the entry guid-field-text-filter.
#[test]
fn a_text_into_a_guid_field_in_the_measured_shape_is_flagged() {
    clear_hits();
    assert_eq!(
        filter("GuidRecFilterNotEqualMeasured"),
        "<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}"
    );
    assert!(take_hits().contains(&Assumption::GuidFieldTextFilter));
}

/// A Text with a blank at its start, a Guid, in `Record.SetFilter(G, '<>%1', T)`: not a text of corpus PR 2022, a cell of corpus PR
/// 1985 (GuidSetFilterTextCells.al Rec_Txt_Padded), served through the entry setrange-guid-text-setfilter.
#[test]
fn a_padded_text_into_a_guid_field_runs_through_the_entry_of_corpus_pr_1985() {
    clear_hits();
    assert_eq!(
        filter("GuidRecFilterPadded"),
        "<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}"
    );
    assert!(take_hits().contains(&Assumption::SetRangeGuidTextSetFilter));
}

/// GuidSetFilterShapeCells.al (corpus PR 1985, assumption setrange-guid-text-setfilter): a text `XY` in a pair (Rec_P1_*), a padded
/// text and a text without braces in a pair (Rec_P2_*, Rec_P3_*), a padded Label alone (Rec_S4_*), other letter lengths
/// (Rec_S5_*) and 32 lower-case hexadecimal characters in `FieldRef.SetFilter('%1')` (Fr_S6_*) are served.
#[test]
fn the_shapes_of_the_shape_cells_of_corpus_pr_1985_run_through_the_entry() {
    const PAIR: &str = "{00000000-0000-0000-0000-000000000000}|{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}";
    for (routine, want) in [
        (
            "GuidRecFilterPaddedLabel",
            Some("<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}"),
        ),
        ("GuidRecFilterPairPadded", Some(PAIR)),
        ("GuidRecFilterPairLowerNoBraces", Some(PAIR)),
        ("GuidRecFilterPairXyVariable", None),
        ("GuidRecFilterFourLetters", None),
        (
            "GuidFieldRefFilterHex32Lower",
            Some("{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}"),
        ),
    ] {
        clear_hits();
        match want {
            Some(want) => assert_eq!(filter(routine), want, "{routine}"),
            None => {
                let error = run_in(SRC, "T", routine).expect_err(routine);
                assert!(
                    format!("{error:?}").contains("Invalid format of GUID string"),
                    "{routine}: {error:?}"
                );
            }
        }
        assert!(
            take_hits().contains(&Assumption::SetRangeGuidTextSetFilter),
            "{routine}"
        );
    }
}

/// What the cells of corpus PR 1985 do not measure keeps refusing: a text of lower-case letters, a Label that holds no Guid, a padded
/// text next to `XY`.
#[test]
fn a_value_no_cell_of_corpus_pr_1985_measures_is_refused() {
    for routine in [
        "GuidRecFilterLowerLetters",
        "GuidRecFilterLabelLetters",
        "GuidRecFilterPairPaddedXy",
        // B10 beside a Guid variable: only B22 is measured there (P2).
        "GuidRecFilterPairPaddedBesideNull",
    ] {
        refused(routine);
    }
}

/// GuidFieldTextFilterMore.al (corpus PR 2022): one `FieldRef.Value()` of a Text or Code field, and a temporary record, in each
/// call of `GUID_TEXT_ROWS`, run through the entry guid-field-text-filter; a call that is no row (another filter group, `%1` of
/// `FieldRef.SetFilter`) keeps its refusal.
#[test]
fn a_fieldref_value_and_a_temporary_record_run_where_the_cells_measure_them() {
    for (routine, want) in [
        ("GuidRecFilterFieldRefValue", "<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}"),
        (
            "GuidFieldRefFilterNotEqualFieldRefValue",
            "<>{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}",
        ),
        ("GuidTemporaryRecGreater", ">{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}"),
    ] {
        clear_hits();
        assert_eq!(filter(routine), want, "{routine}");
        assert!(take_hits().contains(&Assumption::GuidFieldTextFilter), "{routine}");
    }
    for routine in ["GuidRecFilterFieldRefValueInvalid", "GuidTemporaryRecRangeInvalid"] {
        clear_hits();
        let error = run_in(SRC, "T", routine).expect_err(routine);
        assert!(
            format!("{error:?}").contains("Invalid format of GUID string"),
            "{routine}: {error:?}"
        );
        assert!(take_hits().contains(&Assumption::GuidFieldTextFilter), "{routine}");
    }
    for routine in [
        "GuidRecFilterFieldRefValueGroup1",
        "GuidFieldRefFilterPct1FieldRefValue",
    ] {
        refused(routine);
    }
}
