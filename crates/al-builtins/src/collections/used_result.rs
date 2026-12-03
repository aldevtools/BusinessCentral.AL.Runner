//! The Boolean result of `Dictionary.Set(Key, Value, var OldValue)`, `List.Set(Index, Value[, var OldValue])` and
//! `List.GetRange(Index, Count, var Result)` when AL code uses it. Measured by open corpus PR 1889 (al-runner issue 10181),
//! collections/CollSetResult.al, on BC 27.5, 28.5 and 29.0; served through the assumption entry
//! `collection-set-getrange-result` until a bump pins the file:
//! - Dictionary.Set answers true when the key was present (also for the same value, and for a Code key given in other case) and
//!   false when it added the key (:23-66, :71-105, :110-125, :130-154). Measured keys: Text, Integer, Code; values: Integer, Text,
//!   Decimal.
//! - List.Set (both forms) and List.GetRange answer true in range. Out of range they do not raise: they answer false and leave
//!   OldValue and Result as they were (:157-214, :219-239, :244-278, :283-346, :351-379). GetRange of no items from the index
//!   Count + 1 is in range (:301, :361). The last error is the list error (text `LIST_INVALID`, code ArgumentOutOfRange) for the
//!   indexes the probe read it for: `Set(Index, Value, var OldValue)` at 0 and Count + 1 (:177-184), `Set(Index, Value)` at
//!   Count + 1 (:255-257), GetRange(0, 1) (:306-309). After any other false answer the last error is one whose text and
//!   code are not pinned (`unpinned_error_for`). Measured items: Text and Integer for `Set(.., var OldValue)` and GetRange,
//!   Text for `Set(Index, Value)`.
//!
//! Entry points: `measured_items`, `get_range_measured`, `dictionary_set_measured`, `list_set`, `list_get_range` (called by `collections.rs`).

use super::{LIST_INVALID, read_list, with_list};
use crate::native::{AlError, Ctx, Signal};
use crate::value::Value;
use std::cell::RefCell;
use std::rc::Rc;

/// The items `Set(Index, Value, var OldValue)` with its result used is measured with (:157 List of [Text], :219 List of [Integer]).
pub(super) const SET_OLD_VALUE_ITEMS: fn(&Value) -> bool = |v| matches!(v, Value::Text(_) | Value::Integer(_));
/// The items `Set(Index, Value)` with its result used is measured with (:244 List of [Text]).
pub(super) const SET_TWO_ARGS_ITEMS: fn(&Value) -> bool = |v| matches!(v, Value::Text(_));
/// The items GetRange with its result used is measured with (:283 List of [Integer], :351 List of [Text], also empty).
const GET_RANGE_ITEMS: fn(&Value) -> bool = |v| matches!(v, Value::Text(_) | Value::Integer(_));

/// Whether the receiver `r` is a list the probe measured (one AL code built: `read_only` false, not the list of Enum.Names or
/// Enum.Ordinals) and every one of `items` is of a kind it measured.
pub(super) fn measured_items(r: &Option<&mut Value>, items: &[Value], kind: fn(&Value) -> bool) -> bool {
    matches!(r, Some(Value::List(l)) if !l.borrow().read_only) && items.iter().all(kind)
}

/// [`measured_items`] for GetRange: the items of the receiver itself.
pub(super) fn get_range_measured(r: &Option<&mut Value>) -> bool {
    match r {
        Some(Value::List(l)) => measured_items(r, &l.borrow(), GET_RANGE_ITEMS),
        _ => false,
    }
}

/// Whether `Dictionary.Set(key, value, var OldValue)` with its result used is measured for these values: a Text, Integer or Code
/// key (:23, :71, :110) and an Integer, Text or Decimal value.
pub(super) fn dictionary_set_measured(key: &Value, value: &Value) -> bool {
    matches!(key, Value::Text(_) | Value::Integer(_) | Value::Code(_))
        && matches!(value, Value::Integer(_) | Value::Text(_) | Value::Decimal(_))
}

/// `List.Set(Index, Value)` (`old` None) or `List.Set(Index, Value, var OldValue)` (`old` the slot of OldValue) with its result
/// used.
pub(super) fn list_set(
    c: &mut dyn Ctx,
    r: Option<&mut Value>,
    a: &mut [Value],
    old: Option<usize>,
) -> Result<Value, Signal> {
    let Value::Integer(n) = a[0] else {
        return Err(Signal::unsupported(
            "the result of List.Set with an index that is no Integer (not pinned)",
        ));
    };
    crate::assumptions::assume(crate::assumptions::Assumption::CollectionSetGetRangeResult);
    let new = a[1].clone();
    let (replaced, len) = with_list(r, |l| {
        let len = l.len();
        let at = usize::try_from(n).ok().filter(|i| (1..=len).contains(i));
        Ok((at.map(|i| std::mem::replace(&mut l[i - 1], new)), len))
    })?;
    match replaced {
        Some(value) => {
            if let Some(slot) = old {
                a[slot] = value;
            }
            Ok(Value::Boolean(true))
        }
        None => {
            let past = i64::from(n) == len as i64 + 1;
            let measured = if old.is_some() { n == 0 || past } else { past };
            c.set_last_error(last_error(measured));
            Ok(Value::Boolean(false))
        }
    }
}

/// `List.GetRange(Index, Count, var Result)` with its result used.
pub(super) fn list_get_range(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let (Value::Integer(i), Value::Integer(n)) = (&a[0], &a[1]) else {
        return Err(Signal::unsupported(
            "the result of List.GetRange with an index or count that is no Integer (not pinned)",
        ));
    };
    let (i, n) = (i64::from(*i), i64::from(*n));
    crate::assumptions::assume(crate::assumptions::Assumption::CollectionSetGetRangeResult);
    let items = read_list(r, |l| {
        Ok((i >= 1 && n >= 0 && i - 1 + n <= l.len() as i64)
            .then(|| l[(i - 1) as usize..(i - 1 + n) as usize].to_vec()))
    })?;
    match items {
        Some(items) => {
            a[2] = Value::List(Rc::new(RefCell::new(items.into())));
            Ok(Value::Boolean(true))
        }
        None => {
            c.set_last_error(last_error(i == 0 && n == 1));
            Ok(Value::Boolean(false))
        }
    }
}

/// The last error a false answer leaves: the list error where the probe read it, else one whose text and code are not pinned.
fn last_error(measured: bool) -> AlError {
    if measured {
        return AlError {
            message: LIST_INVALID.into(),
            code: "ArgumentOutOfRange".into(),
            ..Default::default()
        };
    }
    crate::native::unpinned_error_for(
        "the last error of a List.Set or List.GetRange whose result is used, at an index or count the probe did not read it for",
    )
}
