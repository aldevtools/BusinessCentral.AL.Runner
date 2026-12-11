//! The Boolean result of `Dictionary.Set(Key, Value, var OldValue)`, `List.Set(Index, Value[, var OldValue])` and
//! `List.GetRange(Index, Count, var Result)` when AL code uses it. Measured by open corpus PR 1889 (al-runner issue 10181),
//! collections/CollSetResult.al (Text, Integer) and collections/CollSetResultTypes.al (Text, Integer, Decimal, BigInteger, Guid,
//! Boolean, Date, Code[10], Char and an enum: the item type changes no answer, :1-4059), on BC 27.5, 28.5 and 29.0; served
//! through the assumption entry `collection-set-getrange-result` until a bump pins the files:
//! - Dictionary.Set answers true when the key was present (also for the same value, and for a Code key given in other case) and
//!   false when it added the key (CollSetResult.al:23-154; CollSetResultTypes.al:3325-4059 for every pair of the ten kinds).
//! - List.Set (both forms) and List.GetRange answer true in range. Out of range they do not raise: they answer false and leave
//!   OldValue and Result as they were (CollSetResult.al:157-379; CollSetResultTypes.al:55-3324). GetRange of no items from the
//!   index Count + 1 is in range. The last error of a false answer is the list error (text `LIST_INVALID`): code
//!   ArgumentOutOfRange for Set at any index outside 1..Count (measured at -1, 0, Count + 1, 3 or 4 past Count and, on an empty
//!   list, 1 and 2; the index is the only thing Set checks), and for GetRange (0, 1) and (1, -1); code Argument for GetRange
//!   (Count + 1, 1), (Count, 2) and (Count + 2, 0), each measured on a list with items. After any
//!   other false answer the last error is one whose text and code are not pinned (`unpinned_error_for`).
//! - The runner does not know the declared item type of an empty list, so `List.GetRange` on an empty list keeps main's answer
//!   (`measured_list` needs an item to read the kind from); `Set` reads the kind from the value it is given.
//!
//! Entry points: `measured_list`, `measured_value`, `dictionary_set_measured`, `list_set`, `list_get_range` (called by `collections.rs`).

use super::{LIST_INVALID, read_list, with_list};
use crate::native::{AlError, Ctx, Signal};
use crate::value::Value;
use std::cell::RefCell;
use std::rc::Rc;

/// The kinds the probe measured as list items, dictionary keys and values (CollSetResultTypes.al:1-4059).
fn measured_kind(v: &Value) -> bool {
    matches!(
        v,
        Value::Text(_)
            | Value::Integer(_)
            | Value::Decimal(_)
            | Value::BigInteger(_)
            | Value::Guid(_)
            | Value::Boolean(_)
            | Value::Date(..)
            | Value::Code(_)
            | Value::Char(_)
            | Value::Enum(..)
    )
}

/// Whether the receiver `r` is a list the probe measured (one AL code built: `read_only` false, not the list of Enum.Names or
/// Enum.Ordinals) and every item is of a measured kind.
pub(super) fn measured_list(r: &Option<&mut Value>) -> bool {
    matches!(r, Some(Value::List(l)) if !l.borrow().read_only && l.borrow().iter().all(measured_kind))
}

/// `measured_list` with at least one item: the declared item kind of an empty list is not known to the runner.
fn measured_list_with_items(r: &Option<&mut Value>) -> bool {
    measured_list(r) && matches!(r, Some(Value::List(l)) if !l.borrow().is_empty())
}

/// Whether the value given to `List.Set` is of a measured kind and the index an Integer.
pub(super) fn measured_value(index: &Value, value: &Value) -> bool {
    matches!(index, Value::Integer(_)) && measured_kind(value)
}

/// Whether `List.Set(Index, Value)` is outside the list: the in-range answer (true) is main's, pinned for Integer
/// (ListInt.al:119) and not flagged.
pub(super) fn set_out_of_range(r: &Option<&mut Value>, index: &Value) -> bool {
    match (r, index) {
        (Some(Value::List(l)), Value::Integer(n)) => !(1..=l.borrow().len() as i64).contains(&i64::from(*n)),
        _ => false,
    }
}

/// Whether `Dictionary.Set(key, value, var OldValue)` with its result used is measured for these values (any two of the ten
/// kinds, CollSetResultTypes.al:3325-4059).
pub(super) fn dictionary_set_measured(key: &Value, value: &Value) -> bool {
    measured_kind(key) && measured_kind(value)
}

/// `List.Set(Index, Value)` (`old` None) or `List.Set(Index, Value, var OldValue)` (`old` the slot of OldValue) with its result
/// used.
pub(super) fn list_set(
    c: &mut dyn Ctx,
    mut r: Option<&mut Value>,
    a: &mut [Value],
    old: Option<usize>,
) -> Result<Value, Signal> {
    let Value::Integer(n) = a[0] else {
        unreachable!("`measured_value` gated the index")
    };
    crate::assumptions::assume(crate::assumptions::Assumption::CollectionSetGetRangeResult);
    let new = a[1].clone();
    // The index is checked before the list is borrowed mutably: a false answer leaves the list and its enumeration state alone.
    let at = read_list(r.as_mut().map(|v| &mut **v), |l| {
        Ok(usize::try_from(n).ok().filter(|i| (1..=l.len()).contains(i)))
    })?;
    let replaced = match at {
        Some(i) => Some(with_list(r, |l| Ok(std::mem::replace(&mut l[i - 1], new)))?),
        None => None,
    };
    match replaced {
        Some(value) => {
            if let Some(slot) = old {
                a[slot] = value;
            }
            Ok(Value::Boolean(true))
        }
        None => {
            c.set_last_error(last_error(Some("ArgumentOutOfRange")));
            Ok(Value::Boolean(false))
        }
    }
}

/// `List.GetRange(Index, Count, var Result)` with its result used.
pub(super) fn list_get_range(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let (Value::Integer(i), Value::Integer(n)) = (&a[0], &a[1]) else {
        unreachable!("`get_range_measured` gated the Integers")
    };
    let (i, n) = (i64::from(*i), i64::from(*n));
    crate::assumptions::assume(crate::assumptions::Assumption::CollectionSetGetRangeResult);
    let (items, len) = read_list(r, |l| {
        let range = (i >= 1 && n >= 0 && i - 1 + n <= l.len() as i64)
            .then(|| l[(i - 1) as usize..(i - 1 + n) as usize].to_vec());
        Ok((range, l.len()))
    })?;
    // `get_range_measured` gated a list with items, so `len` is at least 1 and (0, 0) is not a cell served.
    match items {
        Some(items) => {
            a[2] = Value::List(Rc::new(RefCell::new(items.into())));
            Ok(Value::Boolean(true))
        }
        None => {
            let len = len as i64;
            let code = match (i, n) {
                (0, 1) | (1, -1) => Some("ArgumentOutOfRange"),
                _ if (i, n) == (len + 1, 1) || (i, n) == (len, 2) || (i, n) == (len + 2, 0) => Some("Argument"),
                _ => None,
            };
            c.set_last_error(last_error(code));
            Ok(Value::Boolean(false))
        }
    }
}

/// The last error a false answer leaves: the list error with the measured `code`, else one whose text and code are not pinned.
fn last_error(code: Option<&str>) -> AlError {
    if let Some(code) = code {
        return AlError {
            message: LIST_INVALID.into(),
            code: code.into(),
            ..Default::default()
        };
    }
    crate::native::unpinned_error_for(
        "the last error of a List.Set or List.GetRange whose result is used, at an index or count the probe did not read it for",
    )
}

/// Whether `List.GetRange(Index, Count, var Result)` with its result used is measured: a list with items, all of measured kinds,
/// and Integer index and count.
pub(super) fn get_range_measured(r: &Option<&mut Value>, index: &Value, count: &Value) -> bool {
    measured_list_with_items(r) && matches!((index, count), (Value::Integer(_), Value::Integer(_)))
}
