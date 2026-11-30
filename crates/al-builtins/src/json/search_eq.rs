//! Whether two JSON values are equal for a search of a List of JsonObject, JsonArray, JsonValue or JsonToken
//! (`List.Contains`, `IndexOf`, `LastIndexOf`, `Remove`; the call site is `collections.rs`). Measured by corpus PR 1742
//! (open; collections/ListSearchJson.al, assumption `list-search-json`): BC compares the content, not the handle. The
//! cells below cite its lines. Every pair no cell measures answers `None`, and the search refuses as main did.
//! Entry: `list_search_equal`.

use super::{Handle, JsonNode, Scalar, handle_of};
use crate::library_kind::LibraryKind as K;
use crate::native::Signal;
use crate::value::{LibraryValue, Value};
use std::rc::Rc;

/// `stored`, an element of a List of a JSON type, against `needle`, the value searched: `Some(equal)` in the measured
/// cells, `None` elsewhere. The list holds one type, so both are of the same JSON type.
pub(crate) fn list_search_equal(stored: &Value, needle: &Value) -> Result<Option<bool>, Signal> {
    let (Value::Library(kind, _), Value::Library(needle_kind, _)) = (stored, needle) else {
        return Ok(None);
    };
    if kind != needle_kind || !matches!(kind, K::JsonObject | K::JsonArray | K::JsonValue | K::JsonToken) {
        return Ok(None);
    }
    let (a, b) = (handle_of(stored)?, handle_of(needle)?);
    // The same handle: :97-:110 (JsonObject), :504-:526 (JsonArray), :539-:561 (JsonValue), :574-:601 (JsonToken); an object
    // read back through a JsonArray, a JsonToken or the list (:372-:416).
    if Rc::ptr_eq(&a, &b) {
        return Ok(Some(true));
    }
    // A List of JsonToken is measured only on tokens of objects (:574-:610).
    if *kind == K::JsonToken && !(is_object(&a) && is_object(&b)) {
        return Ok(None);
    }
    Ok(node_eq(&a, &b))
}

fn is_object(h: &Handle) -> bool {
    matches!(&*h.borrow(), LibraryValue::Json(c) if matches!(c.node, JsonNode::Object(_)))
}

/// Two nodes by content; `None` when a part of them is in no cell.
fn node_eq(a: &Handle, b: &Handle) -> Option<bool> {
    if Rc::ptr_eq(a, b) {
        return Some(true);
    }
    let (x, y) = (a.borrow(), b.borrow());
    let (LibraryValue::Json(x), LibraryValue::Json(y)) = (&*x, &*y) else {
        return None;
    };
    if x.unpinned.is_some() || y.unpinned.is_some() {
        return None;
    }
    match (&x.node, &y.node) {
        (JsonNode::Object(p), JsonNode::Object(q)) => object_eq(p, q),
        // Element by element, in order: `[1]` equals `[1]` (:504-:531), `[1,2]` does not equal `[2,1]` (:480, :640).
        (JsonNode::Array(p), JsonNode::Array(q)) if p.len() == q.len() => all_eq(p.iter().zip(q)),
        (JsonNode::Scalar(s), JsonNode::Scalar(t)) => scalar_eq(s, t),
        _ => None,
    }
}

/// Two objects: the same keys, compared case by case, in any order (:302-:342), each with an equal value. Another key set
/// is not equal: a key `a` against `A`, a subset, a superset, a null key against no key (:474-:478); two empty objects are
/// equal (:265-:278).
fn object_eq(p: &[(String, Handle)], q: &[(String, Handle)]) -> Option<bool> {
    if p.len() != q.len() {
        return Some(false);
    }
    let mut pairs = Vec::with_capacity(p.len());
    for (key, value) in p {
        let Some((_, other)) = q.iter().find(|(k, _)| k == key) else {
            return Some(false);
        };
        pairs.push((value, other));
    }
    all_eq(pairs.into_iter())
}

/// All pairs equal: `Some(true)`; a pair not equal while every pair is measured: `Some(false)`; a pair in no cell: `None`.
fn all_eq<'a>(pairs: impl Iterator<Item = (&'a Handle, &'a Handle)>) -> Option<bool> {
    let mut equal = true;
    for (a, b) in pairs {
        equal &= node_eq(a, b)?;
    }
    Some(equal)
}

/// Two scalars, the stored one first, in the measured pairs only. A number ReadFrom reads is a BigInteger or a Decimal
/// (`parse.rs`), one `Add` or `SetValue` takes from an Integer stays an Integer.
fn scalar_eq(s: &Scalar, t: &Scalar) -> Option<bool> {
    use Value::{BigInteger, Boolean, Decimal, Integer, Text};
    Some(match (s, t) {
        // :469 (1 against 2, read), :479 (nested, read), :481 (read 1 against an added 1), :152-:167, :559-:566 and :643 (added).
        (Scalar::Val(BigInteger(m)), Scalar::Val(BigInteger(n))) => m == n,
        (Scalar::Val(BigInteger(m)), Scalar::Val(Integer(n))) => *m == i64::from(*n),
        (Scalar::Val(Integer(m)), Scalar::Val(Integer(n))) => m == n,
        // Case and a trailing blank count (:473, :483); the reported loop (:116-:146).
        (Scalar::Val(Text(m)), Scalar::Val(Text(n))) => m == n,
        // A number never equals a text or a number with a fraction, nor true the text "true" (:470-:472, :482, :641-:642).
        (Scalar::Val(BigInteger(_) | Integer(_)), Scalar::Val(Text(_) | Decimal(_))) => false,
        (Scalar::Val(Boolean(_)), Scalar::Val(Text(_))) => false,
        // null equals null (:477); a number is not null (:644).
        (Scalar::Null, Scalar::Null) => true,
        (Scalar::Val(Integer(_)), Scalar::Null) => false,
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn obj(text: &str) -> Value {
        super::super::object_from_text(text).unwrap().unwrap()
    }

    fn eq(a: &str, b: &str) -> Option<bool> {
        list_search_equal(&obj(a), &obj(b)).unwrap()
    }

    /// The measured objects of corpus PR 1742 (ListSearchJson.al:469-:483) by content, and pairs no cell measures as `None`.
    #[test]
    fn objects_compare_by_content_in_the_measured_pairs_only() {
        assert_eq!(eq(r#"{"a":1,"b":2}"#, r#"{"b":2,"a":1}"#), Some(true));
        assert_eq!(
            eq(r#"{"n":{"x":1,"y":[1,2]}}"#, r#"{"n":{"y":[1,2],"x":1}}"#),
            Some(true)
        );
        assert_eq!(eq(r#"{"a":null}"#, r#"{"a":null}"#), Some(true));
        for (a, b) in [
            (r#"{"a":1}"#, r#"{"a":2}"#),
            (r#"{"a":1}"#, r#"{"a":"1"}"#),
            (r#"{"a":1}"#, r#"{"a":1.0}"#),
            (r#"{"a":true}"#, r#"{"a":"true"}"#),
            (r#"{"a":"x"}"#, r#"{"a":"X"}"#),
            (r#"{"a":1}"#, r#"{"A":1}"#),
            (r#"{"a":1}"#, r#"{"a":1,"b":2}"#),
            (r#"{"a":null}"#, r#"{}"#),
            (r#"{"n":[1,2]}"#, r#"{"n":[2,1]}"#),
        ] {
            assert_eq!(eq(a, b), Some(false), "{a} {b}");
        }
        for (a, b) in [
            (r#"{"a":1.5}"#, r#"{"a":1.5}"#),
            (r#"{"a":true}"#, r#"{"a":true}"#),
            (r#"{"a":"1"}"#, r#"{"a":1}"#),
            (r#"{"n":[1]}"#, r#"{"n":[1,2]}"#),
            (r#"{"n":{}}"#, r#"{"n":[]}"#),
        ] {
            assert_eq!(eq(a, b), None, "{a} {b}");
        }
    }

    /// The same handle is equal without a look at its content.
    #[test]
    fn the_same_handle_is_equal() {
        let o = obj(r#"{"a":1.5}"#);
        assert_eq!(list_search_equal(&o, &o.clone()).unwrap(), Some(true));
    }
}
