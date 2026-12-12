//! What `FieldRef.Value` reads from a Media or MediaSet field, and the Text that goes into one. The one owner of both rules;
//! assumption `media-text-guid-and-tenant-media`, corpus PR 2085 (open) FieldRefValueMediaReadBack.al (the cells: its `Expect`
//! lines) and FieldRefValueMediaZeroGuid.al.
//!
//! The value read is a Media or MediaSet value ([`read_back`], `LibraryValue::MediaReadBack`) that holds the GUID of the field.
//! BC reads it like this (the same on 27, 28 and 29, but the two error texts marked below):
//! - A direct read into a Text, Code or Guid variable is the id (`rd text`, `rd code`, `rd guid`), `Format` of it the braced text
//!   (`rd format`), and `Format(x, 0, 4)` raises InvalidStandardFormat naming the type (`rd format 0,4`).
//! - Two such values compare by id (`cmp joker same field`, `cmp joker other field`); one against the value of a Text or Guid
//!   field raises InvalidComparison (`cmp joker text field`, `cmp joker guid field`).
//! - In a Variant it is neither a Guid nor a Text nor a Code (`var fr facts`) and assigned to a Guid raises TypeConversion
//!   (`var fr guid`, and for the Media a record field holds, `var rec guid`).
//! - Copied into a field: a Text or Code field gets the braced text, a Media or MediaSet field of the same kind the id, a Guid
//!   field or a field of the other kind raises (`fld text`, `fld guid`, `fld other kind`, `val ...`); BC 27 words that error
//!   `Invalid Conversion. Source: NavMedia, Destination: NavGuid.` (code Argument), BC 28 and later `The value "{id}" can't be
//!   evaluated into type GUID.` (code Evaluate:Argument).
//!
//! Every other reader (the builtins that take the Joker: `IsNullGuid`, `Get`, `SetRange`, `StrSubstNo`, ...) gets the Guid, as
//! main gave it before: those readers are not measured and keep main's result (`conv::text_constant`).
//!
//! A Text or Code assigned to such a field is read as `Evaluate` reads a Guid ([`guid_of_text`]).
//!
//! Entry points: `read_back`, `guid_of_read_back`, `is_kind_of_read_back`, `read_into_field`, `compare`, `format_arguments`,
//! `into_variant_target`, `guid_of_text`.

use crate::describe::Describe;
use crate::library_kind::LibraryKind;
use crate::media::Id;
use crate::native::{Signal, raise, unsupported};
use crate::value::{LibraryValue, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Out = Result<Value, Signal>;

fn assume() {
    crate::assumptions::assume(crate::assumptions::Assumption::MediaTextGuidAndTenantMedia);
}

/// The value `FieldRef.Value` reads from a Media or MediaSet field (`kind`) that holds GUID `id`.
pub fn read_back(kind: LibraryKind, id: Id) -> Value {
    Value::Library(kind, Rc::new(RefCell::new(LibraryValue::MediaReadBack(id))))
}

/// The kind and GUID of a [`read_back`] value; `None` for every other value.
fn parts(v: &Value) -> Option<(LibraryKind, Id)> {
    match v {
        Value::Library(kind @ (LibraryKind::Media | LibraryKind::MediaSet), cell) => match &*cell.borrow() {
            LibraryValue::MediaReadBack(id) => Some((kind.clone(), *id)),
            _ => None,
        },
        _ => None,
    }
}

/// The GUID of a [`read_back`] value; `None` for every other value.
pub fn guid_of_read_back(v: &Value) -> Option<Id> {
    parts(v).map(|(_, id)| id)
}

/// The `Nav<Type>` BC names a Media or MediaSet by in its errors.
fn nav(kind: &LibraryKind) -> &'static str {
    if *kind == LibraryKind::Media {
        "NavMedia"
    } else {
        "NavMediaSet"
    }
}

/// A `Variant.Is...` test of kind `kind` on a [`read_back`] value: IsGuid is No (FieldRefValueMediaReadBack.al `var fr facts`
/// `isguid=No istext=No iscode=No`; assumption `media-text-guid-and-tenant-media`). Every other test answers as for the Guid:
/// IsText and IsCode No are the same answers. `None` for every other receiver.
pub fn is_kind_of_read_back(v: &Value, kind: &str) -> Option<bool> {
    let id = guid_of_read_back(v)?;
    if kind.eq_ignore_ascii_case("Guid") {
        assume();
        return Some(false);
    }
    Some(Value::Guid(id).is(kind))
}

/// A Variant holding a Media or MediaSet value assigned to a typed slot of type `t` (`conv::variant_into`): a Guid raises
/// TypeConversion (`var fr guid` for a [`read_back`] value, `var rec guid` for the value of a record field); any other type keeps main's
/// answer (not measured). `None` for another value, for another type, or when `t` is a Variant.
pub fn into_variant_target(v: &Value, t: &RtType) -> Option<Out> {
    let (Value::Library(LibraryKind::Media | LibraryKind::MediaSet, _), false) = (v, matches!(t, RtType::Variant))
    else {
        return None;
    };
    if matches!(t, RtType::Guid) {
        assume();
        return Some(raise(
            "The expression Variant cannot be type-converted to a GUID value.",
            "TypeConversion",
        ));
    }
    // Any other target (Text, Code, ...): not measured by corpus PR 2085, so main's answer stays (no refusal main did not have).
    None
}

/// A [`read_back`] value copied into a field of type `t` (`FieldRef.Value :=`, `Validate`; `from28`: the BC 28 error text).
/// `None` for another value.
pub fn read_into_field(v: &Value, t: &RtType, from28: bool) -> Option<Out> {
    let (kind, id) = parts(v)?;
    let braced = crate::format::format_guid(&id);
    Some(match t {
        RtType::Text(_) | RtType::Code(_) => {
            assume();
            crate::ops::convert(Value::Text(braced.as_str().into()), t)
        }
        RtType::Library(k) if *k == kind => {
            assume();
            Ok(Value::Guid(id))
        }
        RtType::Guid | RtType::Library(LibraryKind::Media | LibraryKind::MediaSet) => {
            assume();
            let to = match t {
                RtType::Guid => ("GUID", "NavGuid"),
                RtType::Library(LibraryKind::Media) => ("Media", "NavMedia"),
                _ => ("MediaSet", "NavMediaSet"),
            };
            if from28 {
                raise(
                    format!("The value \"{braced}\" can't be evaluated into type {}.", to.0),
                    "Evaluate:Argument",
                )
            } else {
                raise(
                    format!("Invalid Conversion. Source: {}, Destination: {}.", nav(&kind), to.1),
                    "Argument",
                )
            }
        }
        _ => unsupported(format!(
            "FieldRef.Value of a {} field into a field of {} (not measured)",
            kind.name(),
            t.describe()
        )),
    })
}

/// `l = r` (`ne` false) or `l <> r` (`ne` true) where an operand is a [`read_back`] value: two of one kind compare by id; one
/// against a Text or a Guid raises InvalidComparison. Every other pairing and operator is not measured. `None` when neither
/// operand is a [`read_back`] value.
pub fn compare(l: &Value, r: &Value, ne: Option<bool>) -> Option<Out> {
    let (left, right) = (parts(l), parts(r));
    if left.is_none() && right.is_none() {
        return None;
    }
    Some(match (ne, left, right) {
        (Some(ne), Some((lk, a)), Some((rk, b))) if lk == rk => Ok(Value::Boolean((a == b) == !ne)),
        (Some(_), Some((kind, _)), None) if matches!(r, Value::Text(_) | Value::Guid(_)) => {
            assume();
            let other = if matches!(r, Value::Text(_)) {
                "NavText"
            } else {
                "NavGuid"
            };
            raise(
                format!("Unable to compare operands of type {} with {other}.", nav(&kind)),
                "InvalidComparison",
            )
        }
        _ => unsupported(format!(
            "a comparison of {} with {} (not measured)",
            l.describe(),
            r.describe()
        )),
    })
}

/// The arguments of `Format` (`name` `System.Format#1` or `#2`) when one is a [`read_back`] value, as `Format` gets them: alone it
/// is the braced Guid text, with length 0 and standard format 4 it raises InvalidStandardFormat naming the type; any other
/// form is not measured. `None` when no argument is one.
pub fn format_arguments(name: &str, args: &mut [Value]) -> Option<Result<(), Signal>> {
    let (kind, id) = args.first().and_then(parts)?;
    if !name.starts_with("System.Format#") {
        return None;
    }
    match args {
        [first] => {
            *first = Value::Guid(id);
            Some(Ok(()))
        }
        [_, Value::Integer(0), Value::Integer(4)] => {
            assume();
            Some(raise(
                format!(
                    "Standard format number 4 does not exist for the type '{}'.",
                    kind.name()
                ),
                "InvalidStandardFormat",
            ))
        }
        _ => Some(unsupported(
            "Format of a Media id read through a FieldRef with these arguments (not measured)",
        )),
    }
}

/// A Text or Code assigned to a Media or MediaSet field (`FieldRef.Value`, `Validate`): the GUID it spells as `Evaluate` reads a
/// Guid (FieldRefValueMediaReadBack.al `Forms`, every `Expect` line of `Media_Forms_*` and `MediaSet_Forms_*`: braced, plain, blanks
/// around, parentheses around the plain text, lower case and 32 digits are that GUID; blanks only, parentheses inside braces, one
/// brace and 32 digits in braces, besides the empty text and `not a guid` of FieldRefValueMediaZeroGuid.al, raise
/// InvalidGuidFormat).
pub fn guid_of_text(text: &str) -> Out {
    assume();
    match crate::evaluate::read_text(&RtType::Guid, text) {
        Some(g) => Ok(g),
        None => crate::native::invalid_guid_format(),
    }
}
