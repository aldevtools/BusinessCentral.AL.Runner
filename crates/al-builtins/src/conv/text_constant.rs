//! A Label or TextConst that a Variant holds as a TextConstant (`Value::TextConst`, made by `Variant.FromTextConstant#1`):
//! what a reader of the Variant gets. The one owner of that rule; its callers are the four places a Variant's value is
//! read for something other than a Variant: `variant_into` (a typed variable, parameter or exit value), `ops::convert`
//! (any other typed slot, a field among them), the arguments of a builtin (al-vm `exec/run.rs`) and the operands of an
//! operator (al-vm `interp.rs` `binary_op`).
//!
//! - The kind tests read the receiver itself (`Value::is_kind`), and `Format(V)` reads the TextConstant
//!   (corpus:"LT VaT TextConst"/TextConst_In_Variant `format`; corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests): this module leaves those alone.
//! - Into a Text or Code variable or parameter the text is read, for both declarations (corpus:"LT VaT TextConst"/TextConst_In_Variant
//!   `to_text`, corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests `textParam`, `code`; corpus:"LT Y81 Label Variant 4", corpus:"LT Y81 Label Variant 5" and corpus:"LT Y81 Label Variant 6", for a Label). What the
//!   slot then does with the text (its length) is the rule for any text.
//! - Any other reader of a Label gets a Text: the value a Label in a Variant was before the TextConstant existed, kept.
//!   That includes a comparison or any other operator, and a builtin that takes the Variant by reference (`List.Get`,
//!   `Dictionary.Get`), which then writes the Variant back as before.
//! - Any other reader of a TextConst is refused: before the TextConstant existed a TextConst never went into a Variant,
//!   and no case pins these readers (docs/probes-needed.md "Variant").
//!
//! A Variant's `Value::CaptionedOption` takes the same four places to its own owner, `conv::option_field_variant`.
//!
//! What a reader gets from a Label or TextConst a Variant holds as a TextConstant (`Value::TextConst`
//! with `TextConstFrom`): the one rule, called by `variant_into`, `ops::convert` and al-vm
//! `exec/run.rs` (`text_constant_arguments`, the by-value arguments of every builtin). Entry points:
//! `read`, `read_arguments`.

use crate::describe::Describe;
use crate::native::{Signal, unsupported};
use crate::value::{RtType, TextConstFrom, Value};

/// Who reads the Variant's value.
pub enum Reader<'a> {
    /// A typed variable, parameter or exit value, by the kind of its type (`variant_into`).
    VariantInto(&'a RtType),
    /// Any other typed slot (`ops::convert`).
    Slot(&'a RtType),
    /// The builtin of this name, the value one of its by-value arguments.
    Builtin(&'a str),
    /// The builtin of this name, the value one of its `var` arguments: the builtin may write the argument back.
    BuiltinByRef(&'a str),
    /// An operand of an operator (`=`, `<>`, `<`, `+`, ...).
    Operator,
}

/// `v` as `reader` gets it: the value itself unless it is a TextConstant (see the module).
pub fn read(v: Value, reader: Reader<'_>) -> Result<Value, Signal> {
    // Into another Variant it stays a TextConstant: the copy keeps the kind (`AllFlags(V)`, corpus:"LT VaM Is Matrix"/Simple_Kinds).
    if matches!(reader, Reader::Slot(RtType::Variant)) {
        return Ok(v);
    }
    // A Media or MediaSet id read through a FieldRef (`media_read_back`): it stays what it is into a Variant and the readers that
    // read it themselves (`reads_itself`); a Variant gives it to a typed slot as `media_read_back::into_variant_target` says; any
    // other reader gets the Guid, as main gave it.
    if let Some(id) = crate::media_read_back::guid_of_read_back(&v) {
        if let Reader::VariantInto(t) = reader {
            if let Some(r) = crate::media_read_back::into_variant_target(&v, t) {
                return r;
            }
            return Ok(if matches!(t, RtType::Variant) {
                v
            } else {
                Value::Guid(id)
            });
        }
        return Ok(Value::Guid(id));
    }
    if let Value::CaptionedOption(_) = v {
        return Ok(super::option_field_variant::read(
            v,
            matches!(reader, Reader::VariantInto(RtType::Variant)),
        ));
    }
    let Value::TextConst(text, from) = v else {
        return Ok(v);
    };
    let pinned = matches!(reader, Reader::VariantInto(RtType::Text(_) | RtType::Code(_)));
    match (from, pinned) {
        (TextConstFrom::Label, _) | (TextConstFrom::TextConst, true) => Ok(Value::Text(text)),
        (TextConstFrom::TextConst, false) => {
            let by = match reader {
                Reader::VariantInto(t) | Reader::Slot(t) => format!("converted to {}", t.describe()),
                Reader::Builtin(name) => format!("handed to {name}"),
                Reader::BuiltinByRef(name) => format!("handed by reference to {name}"),
                Reader::Operator => "used as an operand of an operator".to_string(),
            };
            unsupported(format!(
                "a TextConst in a Variant {by} (not pinned: docs/probes-needed.md \"Variant\")"
            ))
        }
    }
}

/// Whether builtin `name` given `count` arguments reads a TextConstant argument itself: `Format(V)` with no length or
/// format (corpus:"LT VaT TextConst"/TextConst_In_Variant `format`), `Clear(V)`, which empties the Variant whatever it holds (al-vm
/// `exec/run.rs`, `SYSTEM_CLEAR_1`), and `Variant.Into#1`, the lowering's read into a typed slot (`variant_into`).
fn reads_itself(name: &str, count: usize) -> bool {
    matches!(
        (name, count),
        ("System.Format#1", 1) | ("System.Clear#1", 1) | ("Variant.Into#1", _)
    )
}

/// The arguments `args` of builtin `name` as it gets them (`read` for each one); `by_ref(i)` says whether argument `i` is
/// a `var` argument. A Label goes in as a Text either way; a TextConst by reference is refused like any other unpinned
/// reader of a TextConst (what the Variant holds after the builtin writes it back is not pinned).
/// Whether `v` is a value this module's readers read first: a TextConstant, a captioned Option field or a Media id read through
/// a FieldRef. The guard of the callers' fast paths (al-vm `interp.rs` `binary_op`, `exec/run.rs` `text_constant_arguments`).
#[inline]
pub fn is_held(v: &Value) -> bool {
    matches!(v, Value::TextConst(..) | Value::CaptionedOption(_))
        || crate::media_read_back::guid_of_read_back(v).is_some()
}

pub fn read_arguments(name: &str, args: &mut [Value], by_ref: impl Fn(usize) -> bool) -> Result<(), Signal> {
    if let Some(r) = crate::media_read_back::format_arguments(name, args) {
        return r;
    }
    let text_constant_read_itself = reads_itself(name, args.len());
    for (i, a) in args.iter_mut().enumerate() {
        let read_itself = match &*a {
            Value::TextConst(..) => text_constant_read_itself,
            Value::CaptionedOption(_) => super::option_field_variant::reads_itself(name, i),
            // `Clear(V)` empties the Variant whatever it holds, `Variant.Into#1` reads it (`variant_into`), `Format` reads it (`media_read_back::format_arguments`) and
            // `FieldRef.Value` and `Validate` copy it into a field (`media_read_back::read_into_field`); every other builtin reads
            // the Guid.
            v if crate::media_read_back::guid_of_read_back(v).is_some() => {
                matches!(
                    name,
                    "System.Clear#1" | "Variant.Into#1" | "FieldRef.Value#1" | "FieldRef.Validate#1"
                )
            }
            _ => true,
        };
        if read_itself {
            continue;
        }
        let reader = if by_ref(i) {
            Reader::BuiltinByRef(name)
        } else {
            Reader::Builtin(name)
        };
        let v = std::mem::replace(a, Value::Null);
        *a = read(v, reader)?;
    }
    Ok(())
}
