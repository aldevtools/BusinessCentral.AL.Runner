//! The range of a record Decimal field. Entry point: `field_write_range`.
//!
//! BC checks a Decimal field's range, -999,999,999,999,999.99 to 999,999,999,999,999.99, when AL code writes a value to the
//! field ([`FieldWrite`]; a record copied whole and the sums of `CalcSums` and `CalcFields` are not checked), whatever the
//! value's sign, the record's kind and the field's properties are, and raises the range error
//! of `Format` (`format::decimal_range_error`; the value as it is kept to 18 digits, so a compound assignment shows the
//! computed value) before the field changes. `pinned` names the writes a cell of the pinned corpus shows; every other write
//! passes through assumption `decimal-field-write-range`. Cells, by name: corpus:"LT DOV Boundary Tests",
//! corpus:"LT DOX Overflow Tests", corpus:"LT DOX Var Tests" and corpus:"DEC FieldShapes Tests".

use super::super::Arith;
use crate::assumptions::{Assumption, assume};
use crate::native::{AlError, Signal};
use rust_decimal::Decimal;

/// The writer of a record field value.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum FieldWrite {
    /// `Rec.Field := X`.
    Assign,
    /// `Rec.Field += X` and the other compound forms, with their operator.
    Compound(Arith),
    /// Any other writer, always with the mark: `Rec.Validate`, `FieldRef.Value`, `FieldRef.Validate` (the pinned corpus has cells
    /// of them, `field_validate_1e15`, `fieldref_value_1e15`, but these writers do not know the record variable they write to),
    /// `List.Get(I, Rec.Field)`, `Dictionary.Get(K, Rec.Field)`, `Rec.ModifyAll` and the variable of a `for` (no cell).
    Other,
    /// A write inside a callee to its `var` Decimal parameter bound to the field (al-vm `var_decimal_field.rs` owns the
    /// binding).
    VarArgument(VarStore),
}

/// The write to a `var` Decimal parameter bound to a field (`FieldWrite::VarArgument`), as the cells of
/// corpus:"LT DOX Var Tests" tell them apart.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum VarStore {
    /// `X := V`, `V` a by-value Decimal parameter (`SetTo`).
    Param,
    /// `X := 10000000000000000.0` (`SetPastAndBack`, the subscribers of codeunit 73115).
    Literal,
    /// `X += V` (`AddTo`).
    Add,
    /// `X := V * 10` (`SetTimes10`).
    Product,
    /// `L.Get(1, X)` as a statement, the index 1 (`ListGet`).
    ListGet,
    /// Any other write: no cell of the pinned corpus has one.
    Other,
}

/// The record a written field belongs to.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum FieldRecord {
    Normal,
    /// A record variable declared `temporary`.
    TemporaryVariable,
    /// A record of a table with `TableType = Temporary`.
    TemporaryTable,
}

/// The one property of a written field, as far as a cell of the pinned corpus has it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum FieldProperty {
    None,
    Caption,
    /// `MaxValue = 100`.
    MaxValue100,
    /// `MinValue = -100`.
    MinValueNeg100,
    /// `DecimalPlaces = 0 : 2` or `2 : 5`.
    DecimalPlaces,
    /// Any other property or value, two properties, a field of a table extension, a FlowField or a FlowFilter.
    Other,
}

/// The field a write goes to, as [`pinned`] tells fields apart.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct WrittenField {
    pub record: FieldRecord,
    pub property: FieldProperty,
    /// The writing procedure and the record variable are ones a cell has. For a `var` parameter the field is bound to: so are
    /// the caller and the callee, and the parameter was not written before.
    pub route_pinned: bool,
}

/// The largest Decimal a record field takes, 999,999,999,999,999.99.
const FIELD_MAX: Decimal = Decimal::from_parts(0x5d89_ffff, 0x0163_4578, 0, false, 2);

/// The value just past the range whose error text a cell shows, 999,999,999,999,999.995 (`field_assign_995`).
pub(crate) const PAST_995: Decimal = Decimal::from_parts(0xa763_fffb, 0x0de0_b6b3, 0, false, 3);

/// The range check of writer `write` putting `d` into a record Decimal field, for a session with the global language
/// `language`. `field` says which field; it is asked only for a value past the range.
pub fn field_write_range(
    d: Decimal,
    write: FieldWrite,
    language: i32,
    field: impl FnOnce() -> WrittenField,
) -> Result<(), Signal> {
    if !past_field_range(&d) {
        return Ok(());
    }
    out_of_range(d, write, language, field())
}

/// Whether `d` is past the range of a record Decimal field, either sign.
pub fn past_field_range(d: &Decimal) -> bool {
    // A mantissa below 10^15 is below FIELD_MAX at every scale: the comparison, which rescales, is not needed.
    d.mantissa().unsigned_abs() >= 1_000_000_000_000_000 && d.abs() > FIELD_MAX
}

/// The range error of a stored Decimal field that holds `d` when its record is written to the database (al-vm
/// `records/stored_decimal_range.rs`, assumption `stored-decimal-range`). A value in range when kept to 18 digits has none:
/// corpus PR 2896 follow-up, DecimalStoredRangeShapes.al `value 00001`.
pub fn stored_range_error(d: &Decimal, language: i32) -> Option<AlError> {
    if !past_field_range(d) {
        return None;
    }
    let Some(crate::format::FormatFail::Error { message, code }) = crate::format::decimal_range_error(d, language)
    else {
        return None;
    };
    assume(Assumption::StoredDecimalRange);
    Some(AlError {
        message,
        code,
        ..Default::default()
    })
}

/// `OutStream.Write(d)`: the range error names a Numeric parameter (assumption `stored-decimal-range`). Its text is measured in
/// English only.
pub(crate) fn stream_write_range(d: &Decimal, language: i32) -> Result<(), Signal> {
    let Some(e) = stored_range_error(d, language) else {
        return Ok(());
    };
    if crate::format::decimal_range::translated(language) {
        return Err(Signal::unsupported(
            "OutStream.Write of a Decimal past its range under a global language other than English: the text of the error is not measured",
        ));
    }
    crate::native::raise(e.message.replacen("Decimal parameter", "Numeric parameter", 1), &e.code)
}

#[cold]
#[inline(never)]
fn out_of_range(d: Decimal, write: FieldWrite, language: i32, field: WrittenField) -> Result<(), Signal> {
    match crate::format::decimal_range_error(&d, language) {
        Some(crate::format::FormatFail::Error { message, code }) => {
            if !crate::format::decimal_range::pinned(language) || !pinned(write, field, d) {
                assume(Assumption::DecimalFieldWriteRange);
            }
            crate::native::raise(message, &code)
        }
        Some(crate::format::FormatFail::Unsupported(why)) => Err(Signal::unsupported(why)),
        None => Ok(()),
    }
}

/// Whether a cell of the pinned corpus shows the range error of `write` putting `d` into `field`: a value of
/// 1,000,000,000,000,000 and beyond, or exactly 999,999,999,999,999.995, of either sign.
fn pinned(write: FieldWrite, field: WrittenField, d: Decimal) -> bool {
    use FieldRecord as R;
    use FieldWrite as W;
    let positive = d.is_sign_positive();
    let at_995 = d.abs() == PAST_995;
    if !field.route_pinned || (!at_995 && d.abs() < Decimal::from(1_000_000_000_000_000_i64)) {
        return false;
    }
    let param = W::VarArgument(VarStore::Param);
    match field.property {
        FieldProperty::None => {}
        // `prop_caption_1e16`.
        FieldProperty::Caption => return write == param && field.record == R::Normal && positive && !at_995,
        // MaxValue_Cells, MinValue_Cells.
        FieldProperty::MaxValue100 | FieldProperty::MinValueNeg100 => {
            let sign = positive == (field.property == FieldProperty::MaxValue100);
            return (write == W::Assign || write == param) && field.record == R::Normal && sign && !at_995;
        }
        // DecimalPlaces_PastRange_Cells, DecimalPlaces25_PastRange_Cells.
        FieldProperty::DecimalPlaces => {
            return (write == W::Assign || write == param) && field.record == R::Normal && !at_995;
        }
        FieldProperty::Other => return false,
    }
    let temporary = match field.record {
        R::Normal => false,
        R::TemporaryVariable => true,
        // TemporaryTable_Cells.
        R::TemporaryTable => return (write == W::Assign || write == param) && !at_995,
    };
    match (write, temporary, at_995) {
        // `field_assign_max`, `field_assign_1e15`, `field_minusassign_negmax_max` (-MAX), `field_assign_995`,
        // `field_assign_neg995`.
        (W::Assign, false, _) => true,
        // `temp_assign_1e15`, `temp_assign_neg1e15`.
        (W::Assign, true, false) => true,
        // `temp_assign_995`.
        (W::Assign, true, true) => positive,
        // `field_plusassign_9e14`, `field_mulassign_9e14`, `field_divassign_9e14`.
        (W::Compound(Arith::Add | Arith::Mul | Arith::Div), false, false) => positive,
        // `field_minusassign_neg9e14`.
        (W::Compound(Arith::Sub), false, false) => !positive,
        // `temp_plusassign_9e14`.
        (W::Compound(Arith::Add), true, false) => positive,
        // `field_varset_1e16`, `field_varset_neg1e16`.
        (W::VarArgument(VarStore::Param), false, false) => true,
        // `temp_varset_1e16`.
        (W::VarArgument(VarStore::Param), true, false) => positive,
        // `field_varset_995`.
        (W::VarArgument(VarStore::Param), false, true) => positive,
        // `field_varset_back`, `field_event_1e16`; `field_plusassign_1e16`; `field_times10_1e15`; `field_listget_1e16`.
        (W::VarArgument(VarStore::Literal | VarStore::Add | VarStore::Product | VarStore::ListGet), false, false) => {
            positive
        }
        _ => false,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn d(s: &str) -> Decimal {
        s.parse().unwrap()
    }

    fn range_text(r: Result<(), Signal>) -> Option<String> {
        match r {
            Err(Signal::Error(e)) if e.code == "OutsidePermittedRange" => Some(e.message),
            Ok(()) => None,
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn the_bounds_are_the_measured_values() {
        assert_eq!(FIELD_MAX, d("999999999999999.99"));
        assert_eq!(PAST_995, d("999999999999999.995"));
    }

    #[test]
    fn the_short_mantissa_exit_answers_as_the_comparison() {
        for (v, past) in [
            ("999999999999999", false),
            ("-999999999999999", false),
            ("99999999999999.9", false),
            ("999999999999999.99", false),
            ("-999999999999999.99", false),
            ("999999999999999.991", true),
            ("1000000000000000", true),
            ("-1000000000000000", true),
            ("10000000000000.00", false),
        ] {
            assert_eq!(past_field_range(&d(v)), past, "{v}");
            assert_eq!(d(v).abs() > FIELD_MAX, past, "{v}");
        }
    }

    const PLAIN: WrittenField = WrittenField {
        record: FieldRecord::Normal,
        property: FieldProperty::None,
        route_pinned: true,
    };

    #[test]
    fn the_value_is_tested_before_the_field_is_asked_for() {
        assert!(field_write_range(d("1"), FieldWrite::Assign, 1033, || panic!("asked in range")).is_ok());
    }

    #[test]
    fn every_writer_raises_with_the_value_as_it_is() {
        let every = [
            FieldWrite::Assign,
            FieldWrite::Compound(Arith::Div),
            FieldWrite::Other,
            FieldWrite::VarArgument(VarStore::Other),
        ];
        for write in every {
            for (v, shown) in [
                ("1e15", "is: 1,000,000,000,000,000."),
                ("-1e16", "is: -10,000,000,000,000,000."),
                ("999999999999999.991", "is: 999,999,999,999,999.991."),
                ("-999999999999999.995", "is: -999,999,999,999,999.995."),
            ] {
                let text = range_text(field_write_range(d(v), write, 1033, || PLAIN)).expect("raises");
                assert!(text.contains(shown), "{write:?} {v}: {text}");
            }
        }
    }

    #[test]
    fn the_text_is_german_under_1031() {
        let r = field_write_range(d("-1e16"), FieldWrite::Assign, 1031, || PLAIN);
        let text = range_text(r).expect("raises");
        assert!(text.starts_with("Der Wert des Decimal-Parameters  liegt"), "{text}");
        assert!(text.contains("ist: -10,000,000,000,000,000. Der"), "{text}");
    }

    #[test]
    fn only_the_shapes_of_a_cell_are_pinned() {
        let temp = WrittenField {
            record: FieldRecord::TemporaryVariable,
            ..PLAIN
        };
        let table = WrittenField {
            record: FieldRecord::TemporaryTable,
            ..PLAIN
        };
        let unmeasured_route = WrittenField {
            route_pinned: false,
            ..PLAIN
        };
        let with = |property| WrittenField { property, ..PLAIN };
        let param = FieldWrite::VarArgument(VarStore::Param);
        let add = FieldWrite::VarArgument(VarStore::Add);
        for (write, field, value, expected) in [
            // Values between the limit and 1e15 other than .995 have no cell.
            (FieldWrite::Assign, PLAIN, "999999999999999.995", true),
            (FieldWrite::Assign, PLAIN, "999999999999999.991", false),
            // The sign, per writer and record.
            (param, PLAIN, "-1e16", true),
            (param, temp, "1e16", true),
            (param, temp, "-1e16", false),
            (add, PLAIN, "1e16", true),
            (add, PLAIN, "-1e16", false),
            (FieldWrite::Compound(Arith::Mul), temp, "1e16", false),
            (FieldWrite::Other, PLAIN, "1e16", false),
            // The record and the route.
            (param, table, "-1e16", true),
            (add, table, "1e16", false),
            (param, unmeasured_route, "1e16", false),
            // The property.
            (param, with(FieldProperty::Caption), "1e16", true),
            (FieldWrite::Assign, with(FieldProperty::Caption), "1e16", false),
            (FieldWrite::Assign, with(FieldProperty::MinValueNeg100), "-1e16", true),
            (param, with(FieldProperty::MinValueNeg100), "1e16", false),
            (param, with(FieldProperty::DecimalPlaces), "-1e16", true),
            (param, with(FieldProperty::Other), "1e16", false),
        ] {
            assert_eq!(pinned(write, field, d(value)), expected, "{write:?} {field:?} {value}");
        }
    }
}
