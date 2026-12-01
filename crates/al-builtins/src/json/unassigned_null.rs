//! The mark `JsonCell::unassigned_null`: a null this runtime wrote into a variable, which no AL assignment put there and
//! no search cell measures. Its whole lifecycle is here; `search_eq` is its only reader and refuses a marked cell at any
//! depth (corpus PR 1742 has no cell with one; the unassigned token itself is pinned only for IsNull, AsValue and the
//! conversions, corpus:"Probe JsonToken Unassigned"/UnassignedJsonToken_ActsAsANull).
//!
//! - **Set**: `handle_of` on the first use of a never-assigned JsonToken (`on_first_use`); and the null a `ReadFrom` that
//!   fails leaves in a variable it moved off its container (`moved_before_read`).
//! - **Kept**: a shared handle (`T2 := T`, `AsValue`, `Get`) shares the cell and so the mark; a copy (`deep_clone`: `Clone`,
//!   `Add`, `Insert`, `Set`, `Replace`) copies it (`copied`); a read does not change it. `WriteTo` writes `null`, and a
//!   read of that text is an assignment.
//! - **Cleared**: by every AL assignment to the cell: a `ReadFrom` that reads, `SetValue`, `SetValueToNull` and
//!   `SetValueToUndefined` on a value outside a container (`assigned_in_place`). A variable that shares the cell
//!   (`T2 := T`, `V := T.AsValue()`) then holds the assigned value, as it does for every other read of a shared handle
//!   (`T.WriteTo`, `T.AsValue().AsInteger()`). An assignment that builds a new cell for the receiver (a read or
//!   `SetValue` into a value inside a container) has no mark.
//!
//! Entry: `assigned_in_place`.

use super::Handle;
use crate::value::LibraryValue;

/// The mark of the null `handle_of` writes into the never-used variable of type `type_name`: a JsonToken only. A
/// JsonObject, JsonArray or JsonValue never filled is in the cells (`search_eq::assigned`).
pub(super) fn on_first_use(type_name: &str) -> bool {
    type_name.eq_ignore_ascii_case("jsontoken")
}

fn mark(h: &Handle) -> bool {
    matches!(&*h.borrow(), LibraryValue::Json(c) if c.unassigned_null)
}

fn set_mark(h: &Handle, on: bool) {
    if let LibraryValue::Json(c) = &mut *h.borrow_mut() {
        c.unassigned_null = on;
    }
}

/// `to`, a copy of `from`, takes its mark.
pub(super) fn copied(from: &Handle, to: &Handle) {
    set_mark(to, mark(from));
}

/// `fresh`, the null a `ReadFrom` gives a variable it moves off `old`'s container before the read, keeps `old`'s mark
/// until the read succeeds: a failed read leaves the null, which is no assignment.
pub(super) fn moved_before_read(old: &Handle, fresh: &Handle) {
    copied(old, fresh);
}

/// After an AL assignment wrote the cell of `h` in place: the cell now holds an assigned value.
pub(super) fn assigned_in_place(h: &Handle) {
    set_mark(h, false);
}
