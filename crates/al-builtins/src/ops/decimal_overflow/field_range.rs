//! The range of a record Decimal field. Entry point: `field_write_range`.
//!
//! BC checks a Decimal field's range, -999,999,999,999,999.99 to 999,999,999,999,999.99, at every write of AL code to the
//! field, whatever the writer, the value's sign, the record's kind and the field's properties are, and raises the range error
//! of `Format` (`format::decimal_range_error`; the value as it is kept to 18 digits, so a compound assignment shows the
//! computed value) before the field changes. `pinned` names the writes a cell of the pinned corpus shows; every other write
//! passes through assumption `decimal-field-write-range`. Cells, by name: corpus:"LT DOV Boundary Tests",
//! corpus:"LT DOX Overflow Tests", corpus:"LT DOX Var Tests" and corpus:"DEC FieldShapes Tests".

use super::super::Arith;
use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use rust_decimal::Decimal;

/// The writer of a record field value.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum FieldWrite {
    /// `Rec.Field := X`.
    Assign,
    /// `Rec.Field += X` and the other compound forms, with their operator.
    Compound(Arith),
    /// `Rec.Validate(Field, X)`.
    Validate,
    /// `FieldRef.Value := X`.
    FieldRefValue,
    /// `FieldRef.Validate(X)`.
    FieldRefValidate,
    /// `List.Get(I, Rec.Field)` or `Dictionary.Get(K, Rec.Field)`.
    Get,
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
    /// A `var` parameter the field is bound to: the caller, the callee and the record variable are ones a cell has, and the
    /// parameter was not written before. True for every other writer.
    pub route_pinned: bool,
}

/// The largest Decimal a record field takes, 999,999,999,999,999.99.
const FIELD_MAX: Decimal = Decimal::from_parts(0x5d89_ffff, 0x0163_4578, 0, false, 2);

/// The value just past the range whose error text a cell shows, 999,999,999,999,999.995 (`field_assign_995`).
pub(crate) const PAST_995: Decimal = Decimal::from_parts(0xa763_fffb, 0x0de0_b6b3, 0, false, 3);

/// The range check of writer `write` putting `d` into a record Decimal field. `field` says which field; it is asked only
/// for a value past the range.
pub fn field_write_range(d: Decimal, write: FieldWrite, field: impl FnOnce() -> WrittenField) -> Result<(), Signal> {
    if !past_field_range(&d) {
        return Ok(());
    }
    out_of_range(d, write, field())
}

/// Whether `d` is past the range of a record Decimal field, either sign.
pub fn past_field_range(d: &Decimal) -> bool {
    // A mantissa below 10^15 is below FIELD_MAX at every scale: the comparison, which rescales, is not needed.
    d.mantissa().unsigned_abs() >= 1_000_000_000_000_000 && d.abs() > FIELD_MAX
}

#[cold]
#[inline(never)]
fn out_of_range(d: Decimal, write: FieldWrite, field: WrittenField) -> Result<(), Signal> {
    match crate::format::decimal_range_error(&d) {
        Some(crate::format::FormatFail::Error { message, code }) => {
            if !pinned(write, field, d) {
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
            return (matches!(write, W::Assign | W::Validate) || write == param)
                && field.record == R::Normal
                && sign
                && !at_995;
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
        // `field_validate_1e15`, `field_validate_neg1e15`.
        (W::Validate, false, false) => true,
        // `field_validate_995`, and `temp_validate_1e15`.
        (W::Validate, false, true) | (W::Validate, true, false) => positive,
        // `fieldref_value_1e15`, `fieldref_value_neg1e15`.
        (W::FieldRefValue, false, false) => true,
        // `fieldref_value_995`.
        (W::FieldRefValue, false, true) => positive,
        // `fieldref_validate_1e15`.
        (W::FieldRefValidate, false, false) => positive,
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

    #[test]
    fn each_measured_writer_raises_and_the_value_is_tested_first() {
        let normal = || Some(false);
        let temp = || Some(true);
        assert!(field_write_range(d("1"), FieldWrite::Assign, || panic!("asked in range")).is_ok());
        let shown = |r| range_text(r).expect("raises");
        assert!(
            shown(field_write_range(d("1e15"), FieldWrite::Validate, normal)).contains("is: 1,000,000,000,000,000.")
        );
        assert!(
            shown(field_write_range(d("-999999999999999.995"), FieldWrite::Assign, normal))
                .contains("is: -999,999,999,999,999.995.")
        );
        assert!(
            shown(field_write_range(
                d("1800000000000000"),
                FieldWrite::Compound(Arith::Add),
                temp
            ))
            .contains("is: 1,800,000,000,000,000.")
        );
        assert!(!shown(field_write_range(d("1e15"), FieldWrite::FieldRefValidate, normal)).is_empty());
    }

    #[test]
    fn a_var_argument_raises_only_past_the_measured_values() {
        let normal = || Some(false);
        let temp = || Some(true);
        let var = |d, s| field_write_range(d, FieldWrite::VarArgument(s), normal);
        // 1669 `field_varset_1e16`, `field_varset_neg1e16`, `field_varset_995`.
        assert!(range_text(var(d("1e16"), VarStore::Param)).is_some());
        assert!(range_text(var(d("-1e16"), VarStore::Param)).is_some());
        assert!(range_text(var(d("999999999999999.995"), VarStore::Param)).is_some());
        // `field_plusassign_1e16`, `field_listget_1e16`: positive only.
        assert!(range_text(var(d("1e16"), VarStore::Add)).is_some());
        assert!(range_text(var(d("1e16"), VarStore::ListGet)).is_some());
        // `temp_varset_1e16`: a temporary record, `X := V`, positive.
        let temp_var = |d, s| field_write_range(d, FieldWrite::VarArgument(s), temp);
        assert!(range_text(temp_var(d("1e16"), VarStore::Param)).is_some());
        // No cell: a negative or .995 value of the other writes, a temporary record of the other writes or negative.
        assert!(range_text(var(d("-1e16"), VarStore::Literal)).is_none());
        assert!(range_text(var(d("999999999999999.995"), VarStore::Product)).is_none());
        assert!(range_text(temp_var(d("-1e16"), VarStore::Param)).is_none());
        assert!(range_text(temp_var(d("1e16"), VarStore::Literal)).is_none());
        assert!(past_field_range(&d("999999999999999.991")) && !past_field_range(&d("-999999999999999.99")));
    }

    #[test]
    fn unmeasured_writers_keep_main_store() {
        let normal = || Some(false);
        let temp = || Some(true);
        // A temporary record at .995 negative, a temporary compound other than +=, FieldRef.Validate negative or at .995,
        // a temporary FieldRef, a value just past the range other than .995, a field that is not stored.
        assert!(range_text(field_write_range(d("-999999999999999.995"), FieldWrite::Assign, temp)).is_none());
        assert!(
            range_text(field_write_range(
                d("1800000000000000"),
                FieldWrite::Compound(Arith::Mul),
                temp
            ))
            .is_none()
        );
        assert!(range_text(field_write_range(d("-1e15"), FieldWrite::FieldRefValidate, normal)).is_none());
        assert!(
            range_text(field_write_range(
                d("999999999999999.995"),
                FieldWrite::FieldRefValidate,
                normal
            ))
            .is_none()
        );
        assert!(range_text(field_write_range(d("1e15"), FieldWrite::FieldRefValue, temp)).is_none());
        assert!(range_text(field_write_range(d("999999999999999.996"), FieldWrite::Assign, normal)).is_none());
        assert!(range_text(field_write_range(d("1e15"), FieldWrite::Assign, || None)).is_none());
        assert!(
            range_text(field_write_range(
                d("-1800000000000000"),
                FieldWrite::Compound(Arith::Add),
                normal
            ))
            .is_none()
        );
    }
}
