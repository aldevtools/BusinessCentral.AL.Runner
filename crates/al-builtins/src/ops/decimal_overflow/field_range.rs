//! The range of a record Decimal field: the writers, record kinds and signs whose range error a cell measures. Entry
//! point: `field_write_range`.
//!
//! BC checks a Decimal field's range, -999,999,999,999,999.99 to 999,999,999,999,999.99, where a value is written, and
//! raises the range error of `Format` (`format::decimal_range_error`; the value as it is kept to 18 digits, so a compound
//! assignment shows the computed value) before the field changes. Cells: corpus pull request 1630 (merged,
//! DecimalOverflowCells.al) and corpus pull request 1669 (merged as cd48874a, not yet in the pin,
//! DecimalOverflowMore.al), by cell name.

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
    /// A write inside a callee to its `var` Decimal parameter bound to the field, in the shapes of assumption
    /// `decimal-var-field-range` (al-vm `var_decimal_field.rs` owns the binding; BC checks at the write, issue 9548).
    VarArgument(VarStore),
}

/// The write to a `var` Decimal parameter bound to a field (`FieldWrite::VarArgument`), as the cells of corpus pull
/// request 1669 (DecimalOverflowMore.al, codeunit 73113) tell them apart.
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
}

/// The largest Decimal a record field takes, 999,999,999,999,999.99.
const FIELD_MAX: Decimal = Decimal::from_parts(0x5d89_ffff, 0x0163_4578, 0, false, 2);

/// The value just past the range whose error text 1669 measures, 999,999,999,999,999.995 (`field_assign_995`).
const PAST_995: Decimal = Decimal::from_parts(0xa763_fffb, 0x0de0_b6b3, 0, false, 3);

/// The range check of writer `write` putting `d` into a record Decimal field. `temporary` gives `Some` with the
/// record's kind for a stored field, `None` for every other field; it is asked only for a value past the range. A
/// shape no cell measures keeps main's store.
pub fn field_write_range(
    d: Decimal,
    write: FieldWrite,
    temporary: impl FnOnce() -> Option<bool>,
) -> Result<(), Signal> {
    if !past_field_range(&d) {
        return Ok(());
    }
    out_of_range(d, write, temporary)
}

/// Whether `d` is past the range of a record Decimal field, either sign.
pub fn past_field_range(d: &Decimal) -> bool {
    // A mantissa below 10^15 is below FIELD_MAX at every scale: the comparison, which rescales, is not needed.
    d.mantissa().unsigned_abs() >= 1_000_000_000_000_000 && d.abs() > FIELD_MAX
}

#[cold]
#[inline(never)]
fn out_of_range(d: Decimal, write: FieldWrite, temporary: impl FnOnce() -> Option<bool>) -> Result<(), Signal> {
    let at_995 = d.abs() == PAST_995;
    let text = if at_995 {
        crate::format::range_error_at_995(&d)
    } else {
        crate::format::decimal_range_error(&d)
    };
    let Some(crate::format::FormatFail::Error { message, code }) = text else {
        return Ok(());
    };
    let Some(temporary) = temporary() else {
        return Ok(());
    };
    if !measured(write, temporary, d.is_sign_positive(), at_995) {
        return Ok(());
    }
    assume(match write {
        FieldWrite::VarArgument(_) => Assumption::DecimalVarFieldRange,
        _ => Assumption::DecimalFieldAssignRange,
    });
    crate::native::raise(message, &code)
}

/// Whether a cell measures the range error of `write` into a field of a record that is `temporary` or not, for a
/// positive or negative value, past 999,999,999,999,999.995 (`at_995` false: 1,000,000,000,000,000 and beyond) or at
/// 999,999,999,999,999.995.
fn measured(write: FieldWrite, temporary: bool, positive: bool, at_995: bool) -> bool {
    use FieldWrite as W;
    match (write, temporary, at_995) {
        // 1630 `field_assign_max`, `field_assign_1e15`, `field_minusassign_negmax_max` (-MAX); 1669 `field_assign_995`,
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
        // 1669 `field_varset_1e16`, `field_varset_neg1e16`.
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
