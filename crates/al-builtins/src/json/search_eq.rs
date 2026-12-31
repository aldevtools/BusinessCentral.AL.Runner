//! Whether two JSON values are equal for a search of a List of JsonObject, JsonArray, JsonValue or JsonToken
//! (`List.Contains`, `IndexOf`, `LastIndexOf`, `Remove`; the call site is `collections.rs`). BC compares the content, not
//! the handle (corpus:"List Json Search", corpus:"List Json Search Neighbors"; the line numbers below are those of their file,
//! collections/ListSearchJson.al). Every pair no cell measures answers `None`, and the search refuses. An answer no cell
//! holds for the type of the list, or that skips a child of a kind no cell searches (the same handle, another key set,
//! another kind of token), is assumption `list-search-json` ([`Compared::assumed`]).
//! Entry: `list_search_equal`.

use super::{Handle, JsonCell, JsonNode, Scalar, handle_of};
use crate::library_kind::LibraryKind as K;
use crate::native::Signal;
use crate::value::{LibraryValue, Value};
use std::rc::Rc;

/// An answer of the comparison.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct Compared {
    pub(crate) equal: bool,
    /// No cell holds the answer: its cells search a List of another type, or it looked past a value whose kind no cell
    /// finds (a number with a fraction, a Boolean, a date that AL set). The call site flags it.
    pub(crate) assumed: bool,
}

impl Compared {
    /// An answer that is a cell when `pinned`.
    fn cell(equal: bool, pinned: bool) -> Self {
        Compared {
            equal,
            assumed: !pinned,
        }
    }

    /// An answer in a List of `kind` that did not compare the scalars of `trees`.
    fn unread<'a>(kind: &K, equal: bool, trees: impl IntoIterator<Item = &'a Handle>) -> Self {
        Compared::cell(equal, trees.into_iter().all(|h| searched_kinds(kind, h)))
    }
}

/// Every scalar under `h` is of a kind the cells of a List of `kind` search and find: an integer number, null, and a Text
/// except in a List of JsonArray. A date in a JSON text is
/// a Text like any other: a read keeps it as written (corpus:"LT P88 Value ReadFrom"/ReadFrom_Scalars#'string_datetime').
fn searched_kinds(kind: &K, h: &Handle) -> bool {
    match &*h.borrow() {
        LibraryValue::Json(c) => match &c.node {
            JsonNode::Object(fields) => fields.iter().all(|(_, kid)| searched_kinds(kind, kid)),
            JsonNode::Array(items) => items.iter().all(|kid| searched_kinds(kind, kid)),
            JsonNode::Scalar(s) => scalar_eq(kind, s, s) == Some(Compared::cell(true, true)),
        },
        _ => false,
    }
}

/// `stored`, an element of a List of a JSON type, against `needle`, the value searched: an answer in the measured cells,
/// `None` elsewhere. The list holds one type, so both are of the same JSON type.
pub(crate) fn list_search_equal(stored: &Value, needle: &Value) -> Result<Option<Compared>, Signal> {
    let (Value::Library(kind, _), Value::Library(needle_kind, _)) = (stored, needle) else {
        return Ok(None);
    };
    if kind != needle_kind || !matches!(kind, K::JsonObject | K::JsonArray | K::JsonValue | K::JsonToken) {
        return Ok(None);
    }
    // A never-assigned JsonToken is refused before `handle_of` could give it content.
    if !assigned(stored) || !assigned(needle) {
        return Ok(None);
    }
    let (a, b) = (handle_of(stored)?, handle_of(needle)?);
    // Both whole trees before any shortcut: the same handle, another key set, another kind or length answer without a
    // look at a child, and a child in no cell must refuse there too.
    if !measured_tree(&a) || !measured_tree(&b) {
        return Ok(None);
    }
    let top = top_level_eq(kind, &a, &b);
    // The same handle: :103-:120 (JsonObject), :510-:543 (JsonArray), :545-:578 (JsonValue), :580-:619 (JsonToken); an object
    // read back through a JsonArray, a JsonToken or the list (:379-:426).
    if top.is_none() && Rc::ptr_eq(&a, &b) {
        return Ok(Some(Compared::unread(kind, true, [&a])));
    }
    Ok(top.or_else(|| node_eq(kind, &a, &b)))
}

/// A value the cells measure: one that holds a cell, or a JsonObject, JsonArray or JsonValue never filled (two empty objects
/// :272-:288; an array "never filled" against itself and against `[]`, a value "never set" against itself and against null,
/// ListSearchJson.al C8 and the JsonArray and JsonValue cells that follow it). A never-assigned JsonToken is in no cell: refused,
/// also once a method touched it (`handle_of` then wrote a null, `JsonCell::unassigned_null`).
fn assigned(v: &Value) -> bool {
    match v {
        Value::Library(kind, h) => match &*super::node_handle(h).borrow() {
            // Every kind: a JsonValue that `AsValue` took from an untouched or touched token shares its handle and mark.
            LibraryValue::Json(c) => !c.unassigned_null,
            LibraryValue::Empty => matches!(kind, K::JsonObject | K::JsonArray | K::JsonValue),
            _ => false,
        },
        _ => false,
    }
}

/// Every node of the tree under `h` is in a state the cells measure: pinned, not the null `handle_of` wrote into a
/// never-assigned JsonToken or a copy of it (`JsonCell::unassigned_null`; no cell holds one, at any depth), and an object,
/// an array, null or a typed value. An undefined value, a raw number and an infinite value are refused ("an undefined or
/// infinite value" in the text), also against themselves and inside the same container. Which typed pairs are measured
/// is `scalar_eq`'s question; a Text with unknown characters is a known state whose characters only a comparison reads.
/// Every comparison walks both whole trees here first, so this also records what each node of an answer rests on.
fn measured_tree(h: &Handle) -> bool {
    super::var::note_assumed(h);
    match &*h.borrow() {
        LibraryValue::Json(JsonCell {
            node,
            unpinned: None,
            unassigned_null: false,
            ..
        }) => match node {
            JsonNode::Object(fields) => fields.iter().all(|(_, kid)| measured_tree(kid)),
            JsonNode::Array(items) => items.iter().all(measured_tree),
            JsonNode::Scalar(Scalar::Null | Scalar::Val(_) | Scalar::Double(_)) => true,
            JsonNode::Scalar(Scalar::Undefined | Scalar::Raw(_) | Scalar::Infinite { .. }) => false,
        },
        _ => false,
    }
}

/// The pairs only a search of the element type itself measures, for the whole element and not for a part of an object or
/// array: a Boolean true against true (:792 JsonToken, :1014 JsonValue), a Boolean false against the number 0 (:1015), the
/// empty Text against null (:795, :1013), an array shorter than the one searched ([1] against [1,1] :862 in a List of
/// JsonToken; [] against [null] :951 in a List of JsonArray; see `shorter_eq`), and, in a List of JsonToken, tokens of different kinds: an
/// object against an array (:913, :918) or against null (:915), an array against null (:914) or against a number
/// (:917), a number against an array (:916). Everything else: `None`.
fn top_level_eq(kind: &K, a: &Handle, b: &Handle) -> Option<Compared> {
    let (x, y) = (a.borrow(), b.borrow());
    let (LibraryValue::Json(x), LibraryValue::Json(y)) = (&*x, &*y) else {
        return None;
    };
    use JsonNode::{Array, Object, Scalar as S};
    let token = *kind == K::JsonToken;
    match (&x.node, &y.node) {
        (S(Scalar::Val(Value::Boolean(true))), S(Scalar::Val(Value::Boolean(true))))
            if token || *kind == K::JsonValue =>
        {
            Some(Compared::cell(true, true))
        }
        (S(Scalar::Val(Value::Boolean(false))), S(Scalar::Val(Value::BigInteger(0)))) if *kind == K::JsonValue => {
            Some(Compared::cell(false, true))
        }
        (S(Scalar::Val(Value::Text(t))), S(Scalar::Null)) if t.is_empty() && (token || *kind == K::JsonValue) => {
            Some(Compared::cell(false, true))
        }
        (Array(p), Array(q)) if p.len() < q.len() && (token || *kind == K::JsonArray) => shorter_eq(kind, p, q),
        (Object(_), Array(_) | S(Scalar::Null)) | (Array(_), S(Scalar::Null | Scalar::Val(Value::BigInteger(_))))
            if token =>
        {
            Some(Compared::unread(kind, false, [a, b]))
        }
        (S(Scalar::Val(Value::BigInteger(_))), Array(_)) if token => Some(Compared::unread(kind, false, [a, b])),
        _ => None,
    }
}

/// An array shorter than the one searched is not equal to it. Two cells: `[1]` against `[1,1]` in a List of JsonToken (:862)
/// and `[]` against `[null]` in a List of JsonArray (:951). Other lengths and contents are assumed while the shorter array
/// holds integer numbers only (none when empty) and the longer one integer numbers or null. An object, a text, a Decimal, a
/// Boolean or a nested array in either has no cell: `None`.
fn shorter_eq(kind: &K, shorter: &[Handle], longer: &[Handle]) -> Option<Compared> {
    // An integer number, or `None` for null.
    let element = |h: &Handle| match &*h.borrow() {
        LibraryValue::Json(c) => match &c.node {
            JsonNode::Scalar(Scalar::Val(Value::Integer(n))) => Some(Some(i64::from(*n))),
            JsonNode::Scalar(Scalar::Val(Value::BigInteger(n))) => Some(Some(*n)),
            JsonNode::Scalar(Scalar::Null) => Some(None),
            _ => None,
        },
        _ => None,
    };
    let elements = |items: &[Handle]| items.iter().map(element).collect::<Option<Vec<_>>>();
    let (p, q) = (elements(shorter)?, elements(longer)?);
    if p.contains(&None) {
        return None;
    }
    let pinned = match kind {
        K::JsonToken => p.len() == 1 && q == [p[0], p[0]],
        _ => p.is_empty() && q == [None],
    };
    Some(Compared::cell(false, pinned))
}

/// Two nodes of trees `measured_tree` passed, by content; `None` when a pair of their parts is in no cell.
fn node_eq(kind: &K, a: &Handle, b: &Handle) -> Option<Compared> {
    let (x, y) = (a.borrow(), b.borrow());
    let (LibraryValue::Json(x), LibraryValue::Json(y)) = (&*x, &*y) else {
        return None;
    };
    match (&x.node, &y.node) {
        (JsonNode::Object(p), JsonNode::Object(q)) => object_eq(kind, p, q),
        // Element by element, in order: `[1]` equals `[1]` (:510-:543), `[1,2]` does not equal `[2,1]` (:488, :649).
        (JsonNode::Array(p), JsonNode::Array(q)) if p.len() == q.len() => all_eq(kind, p.iter().zip(q)),
        (JsonNode::Scalar(s), JsonNode::Scalar(t)) => scalar_eq(kind, s, t),
        _ => None,
    }
}

/// Two objects: the same keys, compared case by case, in any order (:309-:352), each with an equal value. Another key set
/// is not equal: a key `a` against `A`, a subset, a superset, a null key against no key (:482-:486, all in a List of
/// JsonObject; assumed in the other lists); two empty objects are equal (:272-:288).
fn object_eq(kind: &K, p: &[(String, Handle)], q: &[(String, Handle)]) -> Option<Compared> {
    let other_keys = || {
        let mut other = Compared::unread(kind, false, p.iter().chain(q).map(|(_, value)| value));
        other.assumed |= *kind != K::JsonObject;
        Some(other)
    };
    if p.len() != q.len() {
        return other_keys();
    }
    let mut pairs = Vec::with_capacity(p.len());
    for (key, value) in p {
        let Some((_, other)) = q.iter().find(|(k, _)| k == key) else {
            return other_keys();
        };
        pairs.push((value, other));
    }
    all_eq(kind, pairs.into_iter())
}

/// The answer of all pairs together: equal when every pair is; `None` when a pair is in no cell.
fn all_eq<'a>(kind: &K, pairs: impl Iterator<Item = (&'a Handle, &'a Handle)>) -> Option<Compared> {
    let mut all = Compared::cell(true, true);
    for (a, b) in pairs {
        let pair = node_eq(kind, a, b)?;
        all.equal &= pair.equal;
        all.assumed |= pair.assumed;
    }
    Some(all)
}

/// Two scalars, the stored one first, in the measured pairs only. A number ReadFrom reads is a BigInteger or a Decimal
/// (`parse.rs`), one `Add` or `SetValue` takes from an Integer stays an Integer. A pair no cell holds in a List of `kind` is
/// assumed.
fn scalar_eq(kind: &K, s: &Scalar, t: &Scalar) -> Option<Compared> {
    use Value::{BigInteger, Boolean, Decimal, Integer, Text};
    let mut pinned = true;
    let equal = match (s, t) {
        // :477 (1 against 2, read), :487 (nested, read), :489 (read 1 against an added 1), :147-:154, :567-:576 and :651 (added).
        (Scalar::Val(BigInteger(m)), Scalar::Val(BigInteger(n))) => m == n,
        (Scalar::Val(BigInteger(m)), Scalar::Val(Integer(n))) => *m == i64::from(*n),
        (Scalar::Val(Integer(m)), Scalar::Val(Integer(n))) => m == n,
        // Case and a trailing blank count (:481, :491); the reported loop (:123-:156).
        // A text that holds the call stack marker stands for characters not known: refused, as `ops::compare` does.
        // No List of JsonArray holds a text pair, and a List of JsonValue only equal ones (:1011, :1012).
        (Scalar::Val(m @ Text(_)), Scalar::Val(n @ Text(_))) => {
            let equal = crate::native::text_of(m)? == crate::native::text_of(n)?;
            pinned = match kind {
                K::JsonArray => false,
                K::JsonValue => equal,
                _ => true,
            };
            equal
        }
        // A number never equals a text or a number with a fraction (:478, :479, :490, :650-:651).
        (Scalar::Val(BigInteger(_) | Integer(_)), Scalar::Val(Text(_) | Decimal(_)) | Scalar::Double(_)) => false,
        // The cells: true against the text "true", in a List of JsonObject (:480) and of JsonToken (:776).
        (Scalar::Val(Boolean(b)), Scalar::Val(Text(t))) => {
            pinned = *b && &**t == "true" && matches!(kind, K::JsonObject | K::JsonToken);
            false
        }
        // null equals null (:485); a number is not null (:653, a List of JsonValue).
        (Scalar::Null, Scalar::Null) => true,
        (Scalar::Val(Integer(_)), Scalar::Null) => {
            pinned = *kind == K::JsonValue;
            false
        }
        _ => return None,
    };
    Some(Compared::cell(equal, pinned))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The answer without its flag.
    fn list_search_equal(stored: &Value, needle: &Value) -> Result<Option<bool>, Signal> {
        Ok(super::list_search_equal(stored, needle)?.map(|c| c.equal))
    }

    fn obj(text: &str) -> Value {
        super::super::object_from_text(text).unwrap().unwrap()
    }

    fn eq(a: &str, b: &str) -> Option<bool> {
        list_search_equal(&obj(a), &obj(b)).unwrap()
    }

    /// The measured objects (corpus:"List Json Search"/JsonObject_ContentDiffers_IndexOf) by content, and pairs no cell measures as `None`.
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

    /// The array child `n` of `{"n": text}` as a JsonArray or a JsonToken value.
    fn child(text: &str, kind: K) -> Value {
        let o = obj(&format!(r#"{{"n":{text}}}"#));
        let h = handle_of(&o).unwrap();
        let LibraryValue::Json(c) = &*h.borrow() else {
            panic!("not json")
        };
        let JsonNode::Object(fields) = &c.node else {
            panic!("not an object")
        };
        super::super::object_on(kind, fields[0].1.clone())
    }

    /// An array shorter than the one searched is not equal to it only in the elements of the cells ([1] against [1,1],
    /// [] against [null]); a shorter array holding anything else, or a longer one holding anything else, has no answer.
    #[test]
    fn shorter_array_is_not_equal_in_the_measured_elements_only() {
        for kind in [K::JsonArray, K::JsonToken] {
            let eq = |a: &str, b: &str| list_search_equal(&child(a, kind.clone()), &child(b, kind.clone())).unwrap();
            assert_eq!(eq("[1]", "[1,1]"), Some(false));
            assert_eq!(eq("[]", "[null]"), Some(false));
            for (a, b) in [
                (r#"[{"a":1}]"#, r#"[{"a":1},{"a":1}]"#),
                ("[1.5]", "[1.5,1.5]"),
                ("[[1]]", "[[1],[1]]"),
                ("[true]", "[true,true]"),
                (r#"["x"]"#, r#"["x","x"]"#),
                ("[1]", r#"[1,{"a":1}]"#),
                ("[]", "[1.5]"),
            ] {
                assert_eq!(eq(a, b), None, "{a} {b}");
            }
        }
    }

    /// A never-assigned JsonToken that a method touched holds a null the touch wrote: no cell measures it, so it refuses
    /// before and after the touch, against itself and against a stored null token.
    #[test]
    fn a_touched_never_assigned_token_is_refused() {
        let token = || Value::Library(K::JsonToken, Rc::new(std::cell::RefCell::new(LibraryValue::Empty)));
        let null_token = child("null", K::JsonToken);
        let t = token();
        assert_eq!(list_search_equal(&t, &t.clone()).unwrap(), None);
        handle_of(&t).unwrap();
        assert_eq!(list_search_equal(&t, &t.clone()).unwrap(), None);
        assert_eq!(list_search_equal(&null_token, &t).unwrap(), None);
        assert_eq!(list_search_equal(&t, &null_token).unwrap(), None);
        // The JsonValue `AsValue` hands out shares the token's handle and its mark.
        let Value::Library(_, h) = &t else { unreachable!() };
        let h = &super::super::node_handle(h);
        let as_value = as_kind(&t, K::JsonValue);
        assert_eq!(list_search_equal(&as_value, &as_value.clone()).unwrap(), None);
        assert_eq!(
            list_search_equal(&child("null", K::JsonValue), &as_value).unwrap(),
            None
        );
        // A copy keeps the mark: a clone (`Clone`, and the copy `Add` makes of a value) against a read null, and an object
        // or array that holds the copy against one read with a null in its place.
        let cloned = super::super::object_on(K::JsonToken, super::super::deep_clone(h));
        assert_eq!(list_search_equal(&null_token, &cloned).unwrap(), None);
        assert_eq!(list_search_equal(&cloned, &cloned.clone()).unwrap(), None);
        let held_by_object = holding(obj("{}"), h);
        assert_eq!(list_search_equal(&obj(r#"{"k":null}"#), &held_by_object).unwrap(), None);
        let held_by_array = holding(child("[]", K::JsonArray), h);
        assert_eq!(
            list_search_equal(&child("[null]", K::JsonArray), &held_by_array).unwrap(),
            None
        );
        // The shorter-array cell ([] against [null]) is not served either when the null is the copy.
        assert_eq!(
            list_search_equal(&child("[]", K::JsonArray), &held_by_array).unwrap(),
            None
        );
        // Two read null tokens stay served (the cell is an assignment, not a touch).
        assert_eq!(
            list_search_equal(&null_token, &child("null", K::JsonToken)).unwrap(),
            Some(true)
        );
    }

    /// `container` with `kid` attached (as `Add` does it) under the key `k`, or as its last element.
    fn holding(container: Value, kid: &Handle) -> Value {
        let Value::Library(_, ch) = &container else {
            unreachable!()
        };
        let ch = &super::super::node_handle(ch);
        let kid = super::super::attach(ch, kid.clone());
        super::super::with_node(ch, |n| match n {
            JsonNode::Object(fields) => fields.push(("k".into(), kid)),
            JsonNode::Array(items) => items.push(kid),
            JsonNode::Scalar(_) => unreachable!(),
        });
        container
    }

    /// The handle of a never-assigned JsonToken after a method touched it: the null `handle_of` wrote, with its mark.
    fn touched_token() -> Handle {
        let t = Value::Library(K::JsonToken, Rc::new(std::cell::RefCell::new(LibraryValue::Empty)));
        handle_of(&t).unwrap()
    }

    fn as_kind(v: &Value, kind: K) -> Value {
        let Value::Library(_, h) = v else { unreachable!() };
        super::super::object_on(kind, super::super::node_handle(h))
    }

    /// A search records what each node it reads rests on, also a part of the stored or of the searched value.
    #[test]
    fn a_search_records_the_mark_of_every_node_it_reads() {
        let id = crate::assumptions::Assumption::ReportDocumentReadyEvent;
        let marked = obj(r#"{"a":[1]}"#);
        super::super::with_node(&handle_of(&marked).unwrap(), |n| {
            let JsonNode::Object(fields) = n else { unreachable!() };
            let LibraryValue::Json(c) = &mut *fields[0].1.borrow_mut() else {
                unreachable!()
            };
            c.assumed = Some(id);
        });
        let other = obj(r#"{"a":[1]}"#);
        for (stored, searched) in [(&marked, &other), (&other, &marked), (&marked, &marked)] {
            crate::assumptions::clear_hits();
            assert_eq!(list_search_equal(stored, searched).unwrap(), Some(true));
            assert!(crate::assumptions::take_hits().contains(&id));
        }
    }

    /// A child in no cell (the copy of a touched never-assigned token, a raw number) makes the whole tree unmeasured: the
    /// same container, another key set, a token of another kind and an array of another length refuse, though none of
    /// them would look at the child.
    #[test]
    fn a_child_in_no_cell_refuses_before_every_shortcut() {
        let mut got = Vec::new();
        let marked = touched_token();
        let o = holding(obj("{}"), &marked);
        // The same container searched by its own handle (`O.Add('k', T); L.Add(O); L.Contains(O)`).
        got.push((line!(), list_search_equal(&o, &o.clone()).unwrap()));
        let nested = holding(obj("{}"), &handle_of(&o).unwrap());
        got.push((line!(), list_search_equal(&nested, &nested.clone()).unwrap()));
        // Other key sets: more keys, another key, no key, either side.
        for other in [r#"{"a":1,"b":2}"#, r#"{"a":1}"#, "{}"] {
            got.push((line!(), list_search_equal(&o, &obj(other)).unwrap()));
            got.push((line!(), list_search_equal(&obj(other), &o).unwrap()));
        }
        // Tokens of another kind: an object against an array or null, an array against null or a number, a number
        // against an array.
        let arr = holding(child("[]", K::JsonArray), &marked);
        let (o_tok, arr_tok) = (as_kind(&o, K::JsonToken), as_kind(&arr, K::JsonToken));
        for (a, b) in [
            (&o_tok, child("[1]", K::JsonToken)),
            (&o_tok, child("null", K::JsonToken)),
            (&arr_tok, child("null", K::JsonToken)),
            (&arr_tok, child("1", K::JsonToken)),
        ] {
            got.push((line!(), list_search_equal(a, &b).unwrap()));
        }
        got.push((line!(), list_search_equal(&child("1", K::JsonToken), &arr_tok).unwrap()));
        // Arrays: the same handle, and another length.
        got.push((line!(), list_search_equal(&arr, &arr.clone()).unwrap()));
        got.push((line!(), list_search_equal(&arr, &child("[1,2]", K::JsonArray)).unwrap()));
        // A raw number (an exponent form) as the child: the same container and another key set.
        let raw = obj(r#"{"a":-0.0}"#);
        got.push((line!(), list_search_equal(&raw, &raw.clone()).unwrap()));
        got.push((line!(), list_search_equal(&raw, &obj(r#"{"b":1}"#)).unwrap()));
        let answered: Vec<_> = got.into_iter().filter(|(_, r)| r.is_some()).collect();
        assert!(answered.is_empty(), "answered without the child: {answered:?}");
    }

    /// The same handle is equal without a comparison of its values (a Decimal pair has no cell), once its tree is measured.
    #[test]
    fn the_same_handle_is_equal() {
        let o = obj(r#"{"a":1.5}"#);
        assert_eq!(list_search_equal(&o, &o.clone()).unwrap(), Some(true));
    }

    /// An answer that looked past a value of a kind no cell searches is assumed: the same handle, another key set at any depth,
    /// tokens of different kinds. The same answers beside integer numbers, texts and null are the cells'.
    #[test]
    fn an_answer_past_an_unsearched_kind_is_marked() {
        let ask = |a: &Value, b: &Value| super::list_search_equal(a, b).unwrap().map(|c| (c.equal, c.assumed));
        for (kid, assumed) in [
            ("1", false),
            ("\"x\"", false),
            ("null", false),
            ("[1]", false),
            ("1.5", true),
            ("true", true),
        ] {
            let o = obj(&format!(r#"{{"a":{kid}}}"#));
            assert_eq!(ask(&o, &o.clone()), Some((true, assumed)), "same handle {kid}");
            assert_eq!(ask(&o, &obj(r#"{"b":1}"#)), Some((false, assumed)), "other key {kid}");
            assert_eq!(ask(&obj("{}"), &o), Some((false, assumed)), "no key {kid}");
            let nested = obj(&format!(r#"{{"n":{{"a":{kid}}}}}"#));
            assert_eq!(
                ask(&nested, &obj(r#"{"n":{}}"#)),
                Some((false, assumed)),
                "nested {kid}"
            );
            assert_eq!(
                ask(&as_kind(&o, K::JsonToken), &child("[]", K::JsonToken)),
                Some((false, assumed)),
                "kinds {kid}"
            );
        }
        let yes = child("true", K::JsonToken);
        assert_eq!(ask(&yes, &yes.clone()), Some((true, false)));
        // Every pair compared: a Boolean against a text is a cell.
        assert_eq!(
            ask(&obj(r#"{"a":true}"#), &obj(r#"{"a":"true"}"#)),
            Some((false, false))
        );
    }

    /// Whether an answer is a cell or assumed depends on the type of the list and, for an array shorter than the one
    /// searched and for a Boolean against a text, on the content: only the pairs the pinned tests hold are cells.
    #[test]
    fn an_answer_no_cell_of_the_list_type_holds_is_assumed() {
        let (t, v, a, o) = (K::JsonToken, K::JsonValue, K::JsonArray, K::JsonObject);
        for (kind, stored, searched, equal, assumed) in [
            (&t, "[1]", "[1,1]", false, false),
            (&a, "[1]", "[1,1]", false, true),
            (&a, "[]", "[null]", false, false),
            (&t, "[]", "[null]", false, true),
            (&t, "[1]", "[1,2]", false, true),
            (&t, "[1]", "[1,null]", false, true),
            (&t, "[]", "[1]", false, true),
            (&a, "[]", "[1,1]", false, true),
            (&t, "[1,2]", "[1,2,3]", false, true),
            (&a, "[1,2]", "[1,2,3,4,5,6,7,8,9,10]", false, true),
            (&t, "true", "\"true\"", false, false),
            (&t, "false", "\"false\"", false, true),
            (&t, "true", "\"x\"", false, true),
            (&v, "true", "\"true\"", false, true),
            (&a, "[true]", "[\"true\"]", false, true),
            (&o, r#"{"a":true}"#, r#"{"a":"true"}"#, false, false),
            (&o, r#"{"a":false}"#, r#"{"a":"false"}"#, false, true),
            (&o, r#"{"a":1}"#, r#"{"b":1}"#, false, false),
            (&t, r#"{"a":1}"#, r#"{"b":1}"#, false, true),
            (&v, "\"x\"", "\"x\"", true, false),
            (&v, "\"x\"", "\"X\"", false, true),
            (&t, "\"x\"", "\"X\"", false, false),
            (&a, "[\"x\"]", "[\"x\"]", true, true),
        ] {
            let got = super::list_search_equal(&child(stored, kind.clone()), &child(searched, kind.clone())).unwrap();
            assert_eq!(got, Some(Compared { equal, assumed }), "{kind:?} {stored} {searched}");
        }
        // A number that AL set against null: a cell in a List of JsonValue only.
        let (set, null) = (Scalar::Val(Value::Integer(1)), Scalar::Null);
        assert_eq!(scalar_eq(&v, &set, &null), Some(Compared::cell(false, true)));
        assert_eq!(scalar_eq(&t, &set, &null), Some(Compared::cell(false, false)));
    }

    /// A token whose first use is a `ReadFrom` holds what was read; one a method touched before keeps the mark.
    #[test]
    fn a_first_read_assigns_the_token_and_a_read_after_a_touch_does_not() {
        use super::super::{Reader, read_text_into};
        for (touch, want) in [(false, Some(true)), (true, None)] {
            let mut t = Value::Library(K::JsonToken, Rc::new(std::cell::RefCell::new(LibraryValue::Empty)));
            if touch {
                handle_of(&t).unwrap();
            }
            read_text_into(true, Some(&mut t), "1", None, Reader::ReadFromText, 2).unwrap();
            assert_eq!(
                list_search_equal(&child("1", K::JsonToken), &t).unwrap(),
                want,
                "{touch}"
            );
        }
    }

    /// A text that holds the call stack marker stands for unknown characters: no answer, also against itself.
    #[test]
    fn marked_texts_are_refused() {
        let marked = |t: &str| Scalar::Val(Value::Text(format!("{t}{}", crate::native::CALL_STACK_MARK).into()));
        assert_eq!(scalar_eq(&K::JsonToken, &marked("a"), &marked("a")), None);
        assert_eq!(scalar_eq(&K::JsonToken, &marked("a"), &marked("b")), None);
        let plain = Scalar::Val(Value::Text("a".into()));
        assert_eq!(
            scalar_eq(&K::JsonToken, &plain, &plain),
            Some(Compared::cell(true, true))
        );
    }

    /// The search answer of `v` against itself: whether its cell is in a measured state.
    fn self_eq(v: &Value) -> Option<bool> {
        list_search_equal(v, &v.clone()).unwrap()
    }

    /// A failed `ReadFrom` into a variable whose cell sits in a container moves the variable to a null of its own; that null
    /// is not an assignment either, so the mark of a never-assigned copy stays (`O.Add('k', T); O.Get('k', U);
    /// if U.ReadFrom('not json') then;`), in the used and the statement form, for a text that is no JSON and one of
    /// another kind.
    #[test]
    fn a_failed_read_keeps_the_mark_of_a_moved_variable() {
        use super::super::{Reader, read_text_into};
        for (used, text, want) in [
            (true, "not json", None),
            (false, "not json", None),
            (true, "[1]", Some("value")),
            (false, "[1]", Some("value")),
        ] {
            let o = holding(obj("{}"), &touched_token());
            let Value::Library(_, oh) = &o else { unreachable!() };
            let oh = &super::super::node_handle(oh);
            let kid = super::super::with_node(oh, |n| match n {
                JsonNode::Object(fields) => fields[0].1.clone(),
                _ => unreachable!(),
            });
            let mut u = super::super::object_on(K::JsonToken, kid);
            let read = read_text_into(used, Some(&mut u), text, want, Reader::ReadFromText, 2);
            assert!(matches!(read, Ok(Value::Boolean(false)) | Err(_)), "{used} {text}");
            assert_eq!(self_eq(&u), None, "{used} {text}");
            assert_eq!(self_eq(&as_kind(&u, K::JsonValue)), None, "{used} {text}");
        }
    }

    /// A write that changes the cell in place (`SetValue`, `SetValueToNull`, `SetValueToUndefined`, a `ReadFrom` that
    /// reads) keeps the mark: no cell measures whether a variable that shares the cell (`V := T.AsValue()`, `T2 := T`)
    /// sees it in BC, so neither the writer nor the sharer is served, against itself or against a read element.
    #[test]
    fn an_in_place_write_keeps_the_mark() {
        use super::super::{Reader, read_text_into, set_own_scalar};
        let one = || Scalar::Val(Value::BigInteger(1));
        for (s, read) in [(one(), "1"), (Scalar::Null, "null"), (Scalar::Undefined, "null")] {
            let t = super::super::object_on(K::JsonToken, touched_token());
            let mut v = as_kind(&t, K::JsonValue);
            set_own_scalar(Some(&mut v), s.clone(), 2).unwrap();
            assert_eq!(self_eq(&v), None, "{s:?}");
            assert_eq!(self_eq(&t), None, "{s:?}");
            assert_eq!(
                list_search_equal(&child(read, K::JsonToken), &t).unwrap(),
                None,
                "{s:?}"
            );
        }
        // `V := T.AsValue(); V.ReadFrom('1')`, then a search of `T`.
        let t = super::super::object_on(K::JsonToken, touched_token());
        let mut v = as_kind(&t, K::JsonValue);
        read_text_into(true, Some(&mut v), "1", Some("value"), Reader::ReadFromText, 2).unwrap();
        assert_eq!(list_search_equal(&child("1", K::JsonToken), &t).unwrap(), None);
        // `T2 := T; T.ReadFrom('1')`, then a search of `T2` and of `T`.
        let mut t = super::super::object_on(K::JsonToken, touched_token());
        let t2 = t.clone();
        read_text_into(true, Some(&mut t), "1", None, Reader::ReadFromText, 2).unwrap();
        assert_eq!(list_search_equal(&child("1", K::JsonToken), &t2).unwrap(), None);
        assert_eq!(self_eq(&t2), None);
        assert_eq!(self_eq(&t), None);
    }

    /// `V.SetValue(T.AsValue())` copies the null of a never-assigned token: `V` takes its mark, as every other copy does,
    /// also when `V` held an assigned value before or sits in a container.
    #[test]
    fn set_value_from_a_marked_value_copies_the_mark() {
        use super::super::{set_own_scalar, set_value_from};
        let t = super::super::object_on(K::JsonToken, touched_token());
        let mut v = Value::Library(K::JsonValue, Rc::new(std::cell::RefCell::new(LibraryValue::Empty)));
        set_own_scalar(Some(&mut v), Scalar::Val(Value::BigInteger(5)), 2).unwrap();
        assert_eq!(self_eq(&v), Some(true));
        set_value_from(Some(&mut v), &as_kind(&t, K::JsonValue), 2).unwrap();
        assert_eq!(self_eq(&v), None);
        assert_eq!(list_search_equal(&child("null", K::JsonValue), &v).unwrap(), None);
        let mut attached = child("1", K::JsonValue);
        set_value_from(Some(&mut attached), &as_kind(&t, K::JsonValue), 2).unwrap();
        assert_eq!(self_eq(&attached), None);
        // An unmarked source leaves an unmarked receiver served.
        let mut w = Value::Library(K::JsonValue, Rc::new(std::cell::RefCell::new(LibraryValue::Empty)));
        set_value_from(Some(&mut w), &child("2", K::JsonValue), 2).unwrap();
        assert_eq!(self_eq(&w), Some(true));
    }
}
