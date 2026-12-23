//! The mark `JsonCell::unassigned_null`: a null this runtime wrote into a variable, which no AL assignment put there and
//! no search cell measures. Its whole lifecycle is here; `search_eq` is its only reader and refuses a marked cell at any
//! depth (corpus PR 1742 has no cell with one; the unassigned token itself is pinned only for IsNull, AsValue and the
//! conversions, corpus:"Probe JsonToken Unassigned"/UnassignedJsonToken_ActsAsANull).
//!
//! - **Set**: `handle_of` on the first use of a never-assigned JsonToken (`on_first_use`).
//! - **Kept**: a variable on the same node (`T2 := T`, `AsValue`, `Get`, a scalar an `Add` puts in a container) shows it; a
//!   copy (`deep_clone`: `Clone`, or an `Add` of a node that already has a container) copies it (`copied`).
//! - **Kept by a write outside a container**: `SetValue`, `SetValueToNull`, `SetValueToUndefined` and a `ReadFrom` give the
//!   object a new node (`var::repoint`), and that node takes the mark of the old one, also when a `ReadFrom` is the first
//!   use (`first_use_read`). So a search on it stays refused, as before the object and the node were told apart: no cell
//!   searches such a value.
//! - **Copied by `SetValue(JsonValue)`**: the receiver takes the source's mark (`assigned_from`).
//! - **Cleared**: a write into an object on a member of a container: its new node has no mark
//!   (corpus:"LT P101 Array Add"/P101_Add_JsonToken, corpus:"LT JsT WriteTo Streams"/ModifyNestedThroughToken).
//!
//! Entry: `on_first_use`.

use super::Handle;
use crate::value::LibraryValue;

/// The mark of the null `handle_of` writes into the never-used variable of type `type_name`: a JsonToken only. A
/// JsonObject, JsonArray or JsonValue never filled is in the cells (`search_eq::assigned`).
pub(super) fn on_first_use(kind: &crate::library_kind::LibraryKind) -> bool {
    matches!(kind, crate::library_kind::LibraryKind::JsonToken)
}

/// `read`, the node a `ReadFrom` gives the never-used variable `var` as its first content, takes the mark of a first use.
pub(super) fn first_use_read(var: &crate::value::Value, read: &Handle) {
    if let crate::value::Value::Library(kind, _) = var {
        set_mark(read, on_first_use(kind));
    }
}

fn mark(h: &Handle) -> bool {
    matches!(&*h.borrow(), LibraryValue::Json(c) if c.unassigned_null)
}

fn set_mark(h: &Handle, on: bool) {
    if let LibraryValue::Json(c) = &mut *h.borrow_mut() {
        c.unassigned_null = on;
    }
}

/// `to`, a copy of `from` or the node a write gives an object in its place, takes its mark.
pub(super) fn copied(from: &Handle, to: &Handle) {
    set_mark(to, mark(from));
}

/// `dst`, which a `SetValue` filled with the scalar of `src`, takes the mark of `src`; it keeps its own otherwise (an
/// in-place write keeps the mark).
pub(super) fn assigned_from(src: &Handle, dst: &Handle) {
    if mark(src) {
        set_mark(dst, true);
    }
}
