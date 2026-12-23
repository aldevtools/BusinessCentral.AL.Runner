//! Arrays of a Json type (`array[n] of JsonObject`, JsonArray, JsonValue or JsonToken), where the element copy and
//! `Clear` differ from other arrays (al-builtins `json/var.rs`; assumption `json-variable-object-and-node`).
//! An array of Variant that holds Json values is not one: its elements keep their object.
//!
//! Entry: `is_json_array`.

use al_builtins::library_kind::LibraryKind;
use al_builtins::value::RtType;

/// Whether `ty` is a one-dimensional array declared with one of the four Json types.
pub(crate) fn is_json_array(ty: &RtType) -> bool {
    matches!(ty, RtType::Array(dims, el) if dims.len() == 1 && matches!(
        &**el,
        RtType::Library(LibraryKind::JsonObject | LibraryKind::JsonArray | LibraryKind::JsonValue | LibraryKind::JsonToken)
    ))
}
