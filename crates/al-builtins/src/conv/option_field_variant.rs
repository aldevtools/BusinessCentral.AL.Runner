//! An Option field with an OptionCaption that a Variant holds (`Value::CaptionedOption`, made by
//! `Variant.FromOptionField#1` where the lowering says: al-sema `lower/option_field_variant.rs`): what a reader of the
//! Variant gets. The one owner of that rule (assumption `variant-of-option-field-caption`, corpus PR 1861,
//! format-evaluate/OptionEnumTextConversion.al:147-205).
//!
//! - `Format` of the Variant (`System.Format#1`, `System.Format#2`, `System.FormatVariant#1`) reads the captions: [`format`].
//!   Where that gives another result than the member names give, the run marks the assumption.
//! - The kind tests read the value as the Option it holds (`Value::is`).
//! - Into another Variant it stays as it is.
//! - Every other reader gets the Option with the member names: the value main put into the Variant ([`read`]).
//!
//! Entry points: `from_builtin`, `read`, `format`.

use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, Signal, unsupported};
use crate::value::{CaptionedOption, Value};

/// `Variant.FromOptionField#1`: the Option with the captions (the field's value converted by the lowering) and the
/// field's value as main put it into the Variant (the Option with the member names).
pub fn from_builtin(a: &[Value]) -> Result<Value, Signal> {
    match a {
        [Value::Option(ordinal, captions), Value::Option(o, members)] if o == ordinal => {
            Ok(Value::CaptionedOption(Box::new(CaptionedOption {
                ordinal: *ordinal,
                members: members.clone(),
                captions: captions.clone(),
            })))
        }
        _ => unsupported("Variant.FromOptionField without the field's Option value with captions and with members"),
    }
}

/// `v` as a reader that is no `Format` and no kind test gets it: the Option with the member names, unless the reader is a
/// Variant (`into_variant`).
pub fn read(v: Value, into_variant: bool) -> Value {
    match v {
        Value::CaptionedOption(c) if !into_variant => c.members_value(),
        v => v,
    }
}

/// Whether builtin `name` reads argument `i` itself when it is a `CaptionedOption`: the three `Format` builtins read their
/// first argument (`format`), `Clear(V)` empties the Variant whatever it holds, and `Variant.Into#1` is the lowering's read
/// into a typed slot (`variant_into`, which calls [`read`]).
pub(super) fn reads_itself(name: &str, i: usize) -> bool {
    matches!(
        (name, i),
        (
            "System.Format#1" | "System.Format#2" | "System.FormatVariant#1" | "System.Clear#1",
            0
        ) | ("Variant.Into#1", _)
    )
}

/// `Format` builtin `inner` on `args`. A `CaptionedOption` first argument is formatted with its captions; where the member
/// names give the same result, the result is main's and nothing is marked. Every other value is `inner`'s result.
pub fn format(
    ctx: &mut dyn Ctx,
    mut r: Option<&mut Value>,
    args: &mut [Value],
    inner: fn(&mut dyn Ctx, Option<&mut Value>, &mut [Value]) -> Result<Value, Signal>,
) -> Result<Value, Signal> {
    let Some(Value::CaptionedOption(c)) = args.first() else {
        return inner(ctx, r, args);
    };
    let c = c.clone();
    args[0] = c.members_value();
    let main = inner(ctx, r.as_deref_mut(), args);
    args[0] = Value::Option(c.ordinal, c.captions.clone());
    let head = inner(ctx, r, args);
    args[0] = Value::CaptionedOption(c);
    match (main, head) {
        (Ok(Value::Text(m)), Ok(Value::Text(h))) if m == h => Ok(Value::Text(m)),
        (_, head) => {
            assume(Assumption::VariantOfOptionFieldCaption);
            head
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::Arc;

    fn held() -> Value {
        Value::CaptionedOption(Box::new(CaptionedOption {
            ordinal: 2,
            members: Arc::from(vec![" ".to_string(), "Open".into(), "Closed".into()]),
            captions: Arc::from(vec![" ".to_string(), "Open Cap".into(), "Closed Cap".into()]),
        }))
    }

    #[test]
    fn a_reader_other_than_a_variant_gets_the_member_names() {
        assert!(matches!(read(held(), false), Value::Option(2, m) if m[2] == "Closed"));
        assert!(matches!(read(held(), true), Value::CaptionedOption(_)));
    }

    #[test]
    fn only_format_and_clear_read_the_first_argument_themselves() {
        assert!(reads_itself("System.Format#1", 0));
        assert!(reads_itself("System.FormatVariant#1", 0));
        assert!(!reads_itself("System.Format#1", 1));
        assert!(!reads_itself("Dialog.StrSubstNo#1", 1));
    }
}
