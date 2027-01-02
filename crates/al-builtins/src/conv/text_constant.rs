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
//! - A `TextConstFrom::WasText` value reads like a Label; `kind_tested` and a changed language mark the test.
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

use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::native::{Ctx, Signal, unsupported};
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

/// `Variant.FromTextConstant#1`: the TextConstant a Variant holds. `args` are the text, whether the declaration is a
/// TextConst, whether the runner gave a Text here before (`TextConstFrom::WasText`), and then, for a TextConst with more
/// than one language, its language codes and texts.
pub(crate) fn held(args: &[Value]) -> Result<Value, Signal> {
    let pairs: Vec<_> = args
        .get(3..)
        .unwrap_or_default()
        .chunks(2)
        .filter_map(|pair| match pair {
            [Value::Text(code), Value::Text(text)] => Some((code.to_string(), text.clone())),
            _ => None,
        })
        .collect();
    let textconst = matches!(args.get(1), Some(Value::Boolean(true)));
    let texts = (textconst && !pairs.is_empty()).then(|| std::sync::Arc::new(pairs));
    let from = match (matches!(args.get(2), Some(Value::Boolean(true))), texts) {
        (true, texts) => TextConstFrom::WasText(texts),
        (false, Some(texts)) => TextConstFrom::Languages(texts),
        (false, None) if textconst => TextConstFrom::TextConst,
        (false, None) => TextConstFrom::Label,
    };
    match args.first() {
        Some(Value::Text(t) | Value::Code(t) | Value::TextConst(t, _)) => Ok(Value::TextConst(t.clone(), from)),
        _ => unsupported("a TextConstant from a value that is no text"),
    }
}

/// `v` for a reader that looks at the kind of the value without [`read`]: a `TextConstFrom::WasText` value is the Text
/// it was, any other value is itself. Callers: `Variant.Into#1`, [`operands_as_before`], and in al-vm a .NET argument, an append
/// (`append_finish`), a report column and the write of a subscriber that raised.
pub fn as_before(v: Value) -> Value {
    match v {
        Value::TextConst(text, TextConstFrom::WasText(_)) => Value::Text(text),
        v => v,
    }
}

/// [`as_before`] on each value in place.
pub fn all_as_before(values: &mut [Value]) {
    for v in values {
        *v = as_before(std::mem::replace(v, Value::Null));
    }
}

/// The operands of a comparison that is no operator (`in`, `case`, `ops::compare` and `ops::range_end`), each
/// [`as_before`]; `None` when neither changes.
pub(crate) fn operands_as_before(l: &Value, r: &Value) -> Option<(Value, Value)> {
    let was_text = |v: &Value| matches!(v, Value::TextConst(_, TextConstFrom::WasText(_)));
    (was_text(l) || was_text(r)).then(|| (as_before(l.clone()), as_before(r.clone())))
}

/// `v` as `reader` gets it: the value itself unless it is a TextConstant (see the module).
pub fn read(v: Value, reader: Reader<'_>) -> Result<Value, Signal> {
    // Into another Variant it stays a TextConstant: the copy keeps the kind (`AllFlags(V)`, corpus:"LT VaM Is Matrix"/Simple_Kinds).
    if matches!(reader, Reader::Slot(RtType::Variant)) {
        return Ok(v);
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
        (TextConstFrom::Label | TextConstFrom::WasText(_), _) | (_, true) => Ok(Value::Text(text)),
        (_, false) => {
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

/// `Variant.IsText` and `Variant.IsTextConstant` of `v`: they are what a `TextConstFrom::WasText` value answers
/// differently from the Text it was (corpus-pr3238:"Label In Variant Paren Tests").
pub(crate) fn kind_tested(v: &Value, kind: &str) {
    if matches!(v, Value::TextConst(_, TextConstFrom::WasText(_))) && matches!(kind, "Text" | "TextConstant") {
        assume(Assumption::TextConstantIntoVariant);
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
pub fn read_arguments(
    ctx: &dyn Ctx,
    name: &str,
    args: &mut [Value],
    by_ref: impl Fn(usize) -> bool,
) -> Result<(), Signal> {
    let text_constant_read_itself = reads_itself(name, args.len());
    let reads_text = super::option_field_variant::reads_text(name);
    for (i, a) in args.iter_mut().enumerate() {
        // A TextConst with more than one language reads in the language in force at this read
        // (corpus-pr3238:"TextConst Variant Lang Tests"). `Clear(V)` reads no text. An operator does not come here: on a
        // name in parentheses it reads the text taken at the assignment, on a bare name [`read`] refuses it.
        match a {
            _ if name == "System.Clear#1" => {}
            Value::TextConst(text, TextConstFrom::Languages(texts)) => {
                *text = crate::native::textconst_in(ctx.language(), texts)?;
            }
            // The text taken at the assignment stays where this language has no pinned text.
            // With one text in every language nothing changes, so the read asks for none and flags nothing.
            Value::TextConst(text, TextConstFrom::WasText(Some(texts))) => {
                if texts.iter().any(|(_, t)| t != text)
                    && let Ok(now) = crate::native::textconst_in(ctx.language(), texts)
                    && now != *text
                {
                    assume(Assumption::TextConstantIntoVariant);
                    *text = now;
                }
            }
            _ => {}
        }
        let read_itself = match a {
            Value::TextConst(..) => text_constant_read_itself,
            Value::CaptionedOption(_) => super::option_field_variant::reads_itself(name, i),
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
        let mut v = std::mem::replace(a, Value::Null);
        if reads_text {
            v = super::option_field_variant::read_text(ctx, v);
        }
        *a = read(v, reader)?;
    }
    Ok(())
}
