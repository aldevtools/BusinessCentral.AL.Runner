//! An Option field with an OptionCaption that a Variant holds (`Value::CaptionedOption`, made by
//! `Variant.FromOptionField#1` where the lowering says: al-sema `lower/option_field_variant.rs`): what a reader of the
//! Variant gets. The one owner of that rule (assumption `variant-of-option-field-caption`, corpus PR 1861,
//! format-evaluate/OptionEnumTextConversion.al:55-75, :147-205, :330-370).
//!
//! - `Format` of the Variant (`System.Format#1`, `System.Format#2`, `System.FormatVariant#1`) reads the captions in the
//!   forms the probe measured, under the language it measured: [`format`]. Where that gives another result than the member
//!   names give, the run marks the assumption. Every other form and language gets main's result.
//! - A builtin that has the Variant as its receiver (the `Variant.Is*` methods) reads the Option with the member names:
//!   [`call_on_receiver`]. So does .NET marshalling (al-vm `dotnet::value_to_wire`, through [`read`]).
//! - Into another Variant it stays as it is.
//! - Every other reader gets the Option with the member names: the value main put into the Variant ([`read`]).
//!
//! Entry points: `from_builtin`, `read`, `call_on_receiver`, `format`.

use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, NativeFn, Signal, unsupported};
use crate::value::{CaptionedOption, Value};

/// `Variant.FromOptionField#1`: the Option with the source captions (the field's value converted by the lowering), the
/// field's value as main put it into the Variant (the Option with the member names) and the numbers of the table and field.
pub fn from_builtin(a: &[Value]) -> Result<Value, Signal> {
    match a {
        [
            Value::Option(ordinal, captions),
            Value::Option(o, members),
            Value::Integer(table),
            Value::Integer(field),
        ] if o == ordinal => Ok(Value::CaptionedOption(Box::new(CaptionedOption {
            ordinal: *ordinal,
            members: members.clone(),
            captions: captions.clone(),
            table: *table,
            field: *field,
        }))),
        _ => unsupported(
            "Variant.FromOptionField without the field's Option value with captions, with members, its table and its number",
        ),
    }
}

/// `v` as a reader that is no `Format` gets it: the Option with the member names, unless the reader is a Variant
/// (`into_variant`).
pub fn read(v: Value, into_variant: bool) -> Value {
    match v {
        Value::CaptionedOption(c) if !into_variant => c.members_value(),
        v => v,
    }
}

/// `native` on receiver `r` and `args`. A receiver that holds a `CaptionedOption` (a `Variant.Is*` method) is read as the
/// Option with the member names, main's value; the receiver itself keeps what it holds.
#[inline]
pub fn call_on_receiver(
    native: NativeFn,
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    match r {
        Some(Value::CaptionedOption(c)) => {
            let mut held = c.members_value();
            native(ctx, Some(&mut held), args)
        }
        r => native(ctx, r, args),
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

/// The `Format` arguments after the value (`args[1..]`) in the forms the probe measured on the Variant
/// (OptionEnumTextConversion.al:57-60, :68-75, :357-365): no length or length 0 with no format, format number 0, 1, 2 or 9,
/// or the format string `<Number>`, `<Number,5>`, `<Number,2>`, `<Text>` or `<Standard Format,2>`; length 5 or 1 with no
/// format, format number 0, or the format string `<Number>`. `string`: the call is `System.Format#2` (a format string).
fn measured_form(args: &[Value], string: bool) -> bool {
    let int = |i: usize| match args.get(i) {
        None => Some(0),
        Some(Value::Integer(n)) => Some(*n),
        _ => None,
    };
    let Some(length) = int(1) else {
        return false;
    };
    if string {
        let Some(Value::Text(s)) = args.get(2) else {
            return false;
        };
        return match length {
            0 => ["<Number>", "<Number,5>", "<Number,2>", "<Text>", "<Standard Format,2>"]
                .iter()
                .any(|m| s == m),
            1 | 5 => s == "<Number>",
            _ => false,
        };
    }
    match (length, int(2)) {
        (0, Some(number)) => matches!(number, 0 | 1 | 2 | 9),
        (1 | 5, Some(number)) => number == 0,
        _ => false,
    }
}

/// Whether two results of `Format` are the same: the same text, or an error with the same text and code.
fn same(main: &Result<Value, Signal>, head: &Result<Value, Signal>) -> bool {
    match (main, head) {
        (Ok(Value::Text(m)), Ok(Value::Text(h))) => m == h,
        (Err(Signal::Error(m)), Err(Signal::Error(h))) => m.message == h.message && m.code == h.code,
        _ => false,
    }
}

/// `Format` builtin `inner` on `args` (`string`: a format string, `System.Format#2`). A `CaptionedOption` first argument
/// is formatted with its captions in a [`measured_form`], when the source captions are in force
/// (`Ctx::source_option_caption_in_force`: language 1033, no unit for the field in a file of it); where the member names give the
/// same result, the result is main's and nothing is marked. Every other form, language and value is main's result.
pub fn format(
    ctx: &mut dyn Ctx,
    mut r: Option<&mut Value>,
    args: &mut [Value],
    inner: NativeFn,
    string: bool,
) -> Result<Value, Signal> {
    let Some(Value::CaptionedOption(c)) = args.first() else {
        return inner(ctx, r, args);
    };
    let c = c.clone();
    args[0] = c.members_value();
    let main = inner(ctx, r.as_deref_mut(), args);
    if !(measured_form(args, string) && ctx.source_option_caption_in_force(c.table, c.field)) {
        args[0] = Value::CaptionedOption(c);
        return main;
    }
    args[0] = Value::Option(c.ordinal, c.captions.clone());
    let head = inner(ctx, r, args);
    args[0] = Value::CaptionedOption(c);
    if same(&main, &head) {
        return main;
    }
    assume(Assumption::VariantOfOptionFieldCaption);
    head
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::native::AlError;
    use std::sync::Arc;

    fn held() -> Value {
        Value::CaptionedOption(Box::new(CaptionedOption {
            ordinal: 2,
            members: Arc::from(vec![" ".to_string(), "Open".into(), "Closed".into()]),
            captions: Arc::from(vec![" ".to_string(), "Open Cap".into(), "Closed Cap".into()]),
            table: 50100,
            field: 2,
        }))
    }

    fn text(s: &str) -> Value {
        Value::Text(s.into())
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

    #[test]
    fn a_receiver_is_read_as_the_member_names_and_keeps_what_it_holds() {
        let native: NativeFn = |_, r, _| Ok(Value::Boolean(matches!(r, Some(Value::Option(2, _)))));
        let mut ctx = crate::native::tests::TestCtx::default();
        let mut v = held();
        let got = call_on_receiver(native, &mut ctx, Some(&mut v), &mut []);
        assert!(matches!(got, Ok(Value::Boolean(true))));
        assert!(matches!(v, Value::CaptionedOption(_)));
    }

    #[test]
    fn only_the_measured_forms_read_the_captions() {
        let v = held();
        let i = Value::Integer;
        assert!(measured_form(std::slice::from_ref(&v), false));
        for n in [0, 1, 2, 9] {
            assert!(measured_form(&[v.clone(), i(0), i(n)], false));
        }
        assert!(measured_form(&[v.clone(), i(5)], false));
        assert!(measured_form(&[v.clone(), i(1), i(0)], false));
        for s in ["<Number>", "<Number,5>", "<Number,2>", "<Text>", "<Standard Format,2>"] {
            assert!(measured_form(&[v.clone(), i(0), text(s)], true));
        }
        assert!(measured_form(&[v.clone(), i(5), text("<Number>")], true));
        // Not measured: a negative or other length, another format number, literal text, a width on <Text>.
        assert!(!measured_form(&[v.clone(), i(-12)], false));
        assert!(!measured_form(&[v.clone(), i(3)], false));
        assert!(!measured_form(&[v.clone(), i(12)], false));
        assert!(!measured_form(&[v.clone(), i(0), i(4)], false));
        assert!(!measured_form(&[v.clone(), i(5), i(2)], false));
        assert!(!measured_form(&[v.clone(), i(0), text("x<Text>y")], true));
        assert!(!measured_form(&[v.clone(), i(0), text("<Text,3>")], true));
        assert!(!measured_form(&[v.clone(), i(5), text("<Text>")], true));
        assert!(!measured_form(&[v, i(0), text("<Standard Format,0>")], true));
    }

    #[test]
    fn equal_errors_are_the_same_result() {
        let err = |m: &str| -> Result<Value, Signal> {
            Err(Signal::Error(Box::new(AlError {
                message: m.into(),
                code: "InvalidStandardFormat".into(),
                ..Default::default()
            })))
        };
        assert!(same(&err("a"), &err("a")));
        assert!(!same(&err("a"), &err("b")));
        assert!(same(&Ok(text("x")), &Ok(text("x"))));
        assert!(!same(&Ok(text("x")), &err("x")));
    }
}
