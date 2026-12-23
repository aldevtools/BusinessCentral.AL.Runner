//! The mark `JsonCell::unassigned_null`: a null this runtime wrote into a variable, which no AL assignment put there and
//! no search cell measures. Its whole lifecycle is here; `search_eq` is its only reader and refuses a marked cell at any
//! depth (corpus PR 1742 has no cell with one; the unassigned token itself is pinned only for IsNull, AsValue and the
//! conversions, corpus:"Probe JsonToken Unassigned"/UnassignedJsonToken_ActsAsANull).
//!
//! - **Set**: `handle_of` on the first use of a never-assigned JsonToken (`on_first_use`).
//! - **Kept**: a shared handle (`T2 := T`, `AsValue`, `Get`) shares the cell and so the mark; a copy (`deep_clone`:
//!   `Clone`, `Add`, `Insert`, `Set`, `Replace`) copies it (`copied`); so does the null a `ReadFrom` that fails leaves in
//!   a variable it moved off its container before the read (`read_text_into`); a read does not change it.
//! - **Kept by an in-place write**: `SetValue`, `SetValueToNull`, `SetValueToUndefined` and a `ReadFrom` that reads
//!   (also into a JsonToken whose first use is that read), on a cell outside a container, change the cell in place. A
//!   variable that shares it (`T2 := T`, `V := T.AsValue()`) sees the write in this runtime; no cell measures whether it
//!   does in BC (the pinned container cases give the writer a node of its own:
//!   corpus:"LT JsT WriteTo Streams"/ModifyNestedThroughToken).
//!   So the mark stays and a search on the cell stays refused, as on main.
//! - **Copied by `SetValue(JsonValue)`**: the receiver takes the source's mark (`assigned_from`).
//! - **Cleared**: only where the writer gets a cell of its own that no other variable holds: a `ReadFrom` that reads into
//!   a variable it moved off a container (`read_into_own_cell`; corpus:"LT P101 Array Add"/P101_Add_JsonToken), and
//!   `SetValue` into a value inside a container, which builds a new cell without a mark.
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

/// `to`, a copy of `from`, takes its mark; so does the null a `ReadFrom` gives a variable it moves off `from`'s container
/// before the read, until the read succeeds (a failed read leaves that null, which is no assignment).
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
