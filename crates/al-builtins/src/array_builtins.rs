//! `CompressArray` and `CopyArray`.
//!
//! Entry points: `compress_array`, `copy_array` (dispatched by `stream::native_for`), `copy_json_array` (the VM calls it for
//! an array of a Json type).

use crate::describe::Describe;
use crate::native::{Ctx, Signal, raise, unsupported};
use crate::value::Value;
use std::cell::RefCell;
use std::rc::Rc;

type NResult = Result<Value, Signal>;

fn array_of(v: &Value) -> Result<Rc<RefCell<Vec<Value>>>, Signal> {
    match v {
        Value::Array(a) => Ok(a.clone()),
        other => unsupported(format!("{} used as an array", other.describe())),
    }
}

/// `CompressArray(StringArray)`: empty strings are removed, the rest shifts left, and the tail is
/// blank; returns the number of non-empty strings (corpus:"Test Array Stream Contracts").
pub(crate) fn compress_array(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let arr = array_of(&a[0])?;
    let mut arr = arr.borrow_mut();
    let blank = |v: &Value| matches!(v, Value::Text(s) | Value::Code(s) if s.is_empty());
    let mut kept: Vec<Value> = arr.iter().filter(|v| !blank(v)).cloned().collect();
    let n = kept.len();
    for v in arr.iter().skip(n) {
        if !matches!(v, Value::Text(_) | Value::Code(_)) {
            return unsupported("CompressArray of an array that is not text");
        }
    }
    while kept.len() < arr.len() {
        kept.push(match &arr[kept.len()] {
            Value::Code(_) => Value::Code(String::new().into()),
            _ => Value::Text(String::new().into()),
        });
    }
    *arr = kept;
    Ok(Value::Integer(n as i32))
}

/// The CopyArray length error: `length` values for a destination array of `array` elements.
pub(crate) fn raise_length_mismatch<T>(length: i64, array: usize) -> Result<T, Signal> {
    raise(
        format!("CopyArray: The length parameter {length} does not match the length of the destination array {array}."),
        "ArrayLengthMismatch",
    )
}

/// `CopyArray(NewArray, Array, Position [, Length])` (1-based Position).
pub(crate) fn copy_array(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    copy_elements(a, Value::clone)
}

/// `CopyArray` of an array of a Json type: each element is a new object on the same node (`json/var.rs`).
pub fn copy_json_array(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    copy_elements(a, crate::json::array_element_copy)
}

/// The copy of `CopyArray`, where `copy` gives the copy of one element.
fn copy_elements(a: &[Value], copy: fn(&Value) -> Value) -> NResult {
    let (dst, src) = (array_of(&a[0])?, array_of(&a[1])?);
    let onto_itself = Rc::ptr_eq(&dst, &src);
    let len = dst.borrow().len();
    let Value::Integer(pos) = a[2] else {
        return unsupported("CopyArray position that is not an Integer");
    };
    let src = src.borrow();
    // The length parameter is the Length given, else what is left of the source from Position on. When it is not the length of
    // the destination, the copy raises (corpus:"LT SyT Arrays"/CopyArray_Forms `af30`, `af37`, `af44`, `into smaller`,
    // `from 6`, `from 0`, `count 6`, `count -1`, `from 5 count 2`; CopyArray_Texts). Position 0 and 6 of 5 are pinned, others outside are not.
    let length = match a.get(3) {
        Some(Value::Integer(n)) => i64::from(*n),
        None if (0..=src.len() as i64 + 1).contains(&i64::from(pos)) => src.len() as i64 + 1 - i64::from(pos),
        None => return unsupported("CopyArray from a position outside the source (not pinned)"),
        Some(other) => return unsupported(format!("CopyArray length {}", other.describe())),
    };
    if length != len as i64 {
        return raise_length_mismatch(length, len);
    }
    let Ok(pos) = usize::try_from(pos - 1) else {
        return unsupported("CopyArray position below 1 with a length that fits (not pinned)");
    };
    if pos + len > src.len() {
        return unsupported("CopyArray range outside the source (not pinned)");
    }
    // An array copied onto itself stays as it is (measured for issue 9891; assumption copyarray-record-element for records).
    if onto_itself {
        return Ok(Value::Null);
    }
    let mut dst = dst.borrow_mut();
    for i in 0..len {
        // The array a call returned may hold dead elements (al-vm `returned_array.rs`).
        if let Value::Unknown(why) = &src[pos + i] {
            return unsupported(why.to_string());
        }
        crate::xml::note_collected(&src[pos + i]);
        dst[i] = copy(&src[pos + i]);
    }
    Ok(Value::Null)
}
