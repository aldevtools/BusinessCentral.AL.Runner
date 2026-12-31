//! An Option field with an OptionCaption that a Variant holds (`Value::CaptionedOption`, made by
//! `Variant.FromOptionField#1` where the lowering says: al-sema `lower/option_field_variant.rs`, and by `FieldRef.Value` of
//! an Option field without OptionCaptionML: al-vm `refs.rs`): what a reader of the Variant gets. The one owner of that
//! rule (corpus:"LT OT Format Tests"/VariantOfOptionField_Closed, corpus:"LT OT Format Tests"/VariantOfOptionField_BlankFirstMember,
//! corpus:"LT OT Format Tests"/Number_OptionField, corpus:"LT DK Tests"/OptionFieldFormats; assumption
//! `variant-of-option-field-caption` for the cells [`field_pinned`] leaves out; assumption
//! `translated-option-fieldref-value-text`, corpus PR 2594, localization/app-xliff/TranslatedOptionValueReadersDa.al).
//!
//! - The captions are those in force when the Variant is read, not when it was filled (`Ctx::option_captions_in_force`);
//!   the text of a list entry that is missing or empty is the member name ([`member_texts`]).
//! - `StrSubstNo`, `Error` and `Message`, and `SetRange`, `SetFilter`, `Validate` and `FieldRef.Value :=` of a Text or Code
//!   field read the caption: [`read_text`]. So does a Text or Code target given `FieldRef.Value` itself; a Variant
//!   variable into a Text or Code raises TypeConversion ([`conversion_error`]).
//! - `Format` of the Variant (`System.Format#1`, `System.Format#2`, `System.FormatVariant#1`) reads the captions in the
//!   forms the probe measured, under the language it measured: [`format`]. Where that gives another result than the member
//!   names give, the run marks the assumption. Every other form and language gives the result of
//!   those names.
//! - A builtin that has the Variant as its receiver (the `Variant.Is*` methods) reads the Option with the member names:
//!   [`call_on_receiver`]. So does .NET marshalling (al-vm `dotnet::value_to_wire`, through [`read`]).
//! - Into another Variant it stays as it is.
//! - Every other reader gets the Option with the member names: [`read`].
//!
//! Entry points: `from_builtin`, `read`, `call_on_receiver`, `format`, `member_texts`.

use crate::assumptions::{Assumption, assume};
use crate::native::{AlError, Ctx, NativeFn, Signal, unsupported};
use crate::value::{CaptionedOption, OptionSource, RtType, Value};

/// How a field named in the code came into the Variant (al-sema `lower/option_field_variant.rs` says it by [`Self::number`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FieldInto {
    /// `V := Row.Opt`.
    Assigned,
    /// Handed to a by-value Variant parameter of another codeunit.
    CodeunitParameter,
    /// Handed to a by-value Variant parameter of a local procedure of the same object.
    LocalParameter,
}

impl FieldInto {
    const ALL: [Self; 3] = [Self::Assigned, Self::CodeunitParameter, Self::LocalParameter];

    /// The argument of `Variant.FromOptionField#1` that names it.
    pub fn number(self) -> i32 {
        self as i32
    }

    pub fn from_number(n: i32) -> Option<Self> {
        Self::ALL.into_iter().find(|p| p.number() == n)
    }
}

/// `Variant.FromOptionField#1`: the field's value with the member names, the numbers of the field's table and of the field,
/// and how it came into the Variant (`FieldInto::number`).
pub fn from_builtin(a: &[Value]) -> Result<Value, Signal> {
    match a {
        [
            Value::Option(ordinal, members),
            Value::Integer(table),
            Value::Integer(field),
            Value::Integer(place),
        ] if let Some(place) = FieldInto::from_number(*place) => {
            Ok(Value::CaptionedOption(Box::new(CaptionedOption {
                ordinal: *ordinal,
                members: members.clone(),
                table: *table,
                field: *field,
                source: OptionSource::Field(place),
            })))
        }
        _ => {
            unsupported("Variant.FromOptionField without the field's Option value, its table, its field and its place")
        }
    }
}

/// The captions of an Option field as a reader sees them (`Ctx::option_captions_in_force`).
pub struct CaptionsInForce {
    pub texts: std::sync::Arc<[String]>,
    /// A corpus case pins them; a reader that shows another text from them marks its assumption.
    pub pinned: bool,
}

/// The text of each member of an Option field with the OptionCaption list `list`: its entry, or the member name where the
/// list has no entry or an empty one; entries past the members are cut (assumption
/// `translated-option-fieldref-value-text`).
pub fn member_texts(names: &[String], list: &str) -> Vec<String> {
    let mut entries = list.split(',');
    names
        .iter()
        .map(|name| entries.next().filter(|e| !e.is_empty()).unwrap_or(name).to_string())
        .collect()
}

/// `Ctx::option_captions_in_force` for a reader whose text main gives without a translation: a lookup the owner refuses
/// keeps that text, marked.
pub fn captions_or_main(ctx: &dyn Ctx, table: i32, field: i32) -> Option<CaptionsInForce> {
    ctx.option_captions_in_force(table, field)
        .inspect_err(|_| assume(Assumption::TranslatedOptionFieldrefValueText))
        .ok()
        .flatten()
}

/// `c` as the Option with the captions in the language in force, and whether they are pinned; `None` where they are not
/// known (`Ctx::option_captions_in_force`) or give the same text as the names `c` was read with.
fn in_force(ctx: &dyn Ctx, c: &CaptionedOption) -> Option<(Value, bool)> {
    let captions = captions_or_main(ctx, c.table, c.field)?;
    let i = usize::try_from(c.ordinal).ok()?;
    (captions.texts.get(i)? != c.members.get(i)?)
        .then(|| (Value::Option(c.ordinal, captions.texts.clone()), captions.pinned))
}

/// `v` as a reader measured to show the caption of a held field gets it (localization/app-xliff/
/// TranslatedOptionValueReadersDa.al `ReadersDanish`, `MessageAndError`, `StoredRowAndWrites`; assumption
/// `translated-option-fieldref-value-text`): the Option with the captions in force.
pub fn read_text(ctx: &dyn Ctx, v: Value) -> Value {
    if let Value::CaptionedOption(c) = &v
        && let Some((captioned, _)) = in_force(ctx, c)
    {
        assume(Assumption::TranslatedOptionFieldrefValueText);
        return captioned;
    }
    read(v, false)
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
/// Option with the member names; the receiver itself keeps what it holds.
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
/// into a typed slot (`variant_into`, which calls [`read`]). `FieldRef.Value :=` and the `SetRange`, `SetFilter` and
/// `Validate` of a Record or FieldRef read their values by the field's type (al-vm `refs.rs`, `refs/fieldref_arg.rs`).
pub(super) fn reads_itself(name: &str, i: usize) -> bool {
    matches!(
        (name, i),
        (
            "System.Format#1" | "System.Format#2" | "System.FormatVariant#1" | "System.Clear#1",
            0
        ) | (
            "Variant.Into#1" | "FieldRef.Value#1" | "FieldRef.ValueVariant#1" | "FieldRef.ValueFieldRefValue#1",
            _
        )
    ) || ["SetRange", "SetFilter", "Validate"].iter().any(|m| {
        ["FieldRef.", "Record."]
            .iter()
            .any(|t| name.strip_prefix(t).is_some_and(|n| n.starts_with(m)))
    })
}

/// `v`, the value of a `SetRange`, `SetFilter` or `Validate` of a field of type `ty`: a held field goes into a Text or
/// Code field as the text of its caption in force and stays that text (corpus PR 2594,
/// localization/app-xliff/TranslatedOptionFiltersDa.al, TranslatedOptionConversionsDa.al). Every other value and field,
/// and a caption that is the member name: [`read`], with nothing marked.
pub fn into_field(ctx: &dyn Ctx, ty: &RtType, v: Value) -> Value {
    if let Value::CaptionedOption(c) = &v
        && matches!(ty, RtType::Text(_) | RtType::Code(_))
        && let Some((Value::Option(o, texts), _)) = in_force(ctx, c)
        && let Some(caption) = usize::try_from(o).ok().and_then(|i| texts.get(i))
    {
        assume(Assumption::TranslatedOptionFieldrefValueText);
        return Value::Text(caption.as_str().into());
    }
    read(v, false)
}

/// [`into_field`] for the values of a measured `Record.SetRange` or `Record.SetFilter`, which also go into a Text or Code
/// field as text where the caption is the member name (corpus PR 3166, `LT EFV Tests` `VariantOption_IntoText`), and as
/// the number where the ordinal has no member, also where OptionCaption has an entry at that place (corpus PR 3184,
/// `LT EFV Form Tests` `Ordinal_VariantEnum_IsTheNumber`, `OptionCaptionLongerThanMembers_Variant`). Assumption
/// `held-value-record-filter-text`.
pub fn into_record_filter(ctx: &dyn Ctx, ty: &RtType, v: Value) -> Value {
    if let Value::CaptionedOption(c) = &v
        && matches!(ty, RtType::Text(_) | RtType::Code(_))
        && usize::try_from(c.ordinal).is_ok_and(|i| i >= c.members.len())
    {
        assume(Assumption::HeldValueRecordFilterText);
        return Value::Text(c.ordinal.to_string().into());
    }
    if let Value::CaptionedOption(c) = &v
        && matches!(ty, RtType::Text(_) | RtType::Code(_))
        && let Some(captions) = captions_or_main(ctx, c.table, c.field)
        && let Ok(i) = usize::try_from(c.ordinal)
        && let Some(caption) = captions.texts.get(i)
        && c.members.get(i) == Some(caption)
    {
        assume(Assumption::HeldValueRecordFilterText);
        return Value::Text(caption.as_str().into());
    }
    into_field(ctx, ty, v)
}

/// `result`, the conversion of a Variant into a typed slot; `held`: the Variant held a captioned Option field,
/// `text_target`: the slot is a Text (`Some(false)`) or a Code (`Some(true)`).
pub(super) fn conversion_error(
    language: i32,
    held: bool,
    text_target: Option<bool>,
    result: Result<Value, Signal>,
) -> Result<Value, Signal> {
    match result {
        Err(Signal::Error(e)) if held && language != 1033 && e.code == "TypeConversion" => {
            Err(translated_conversion_error(language, text_target))
        }
        other => other,
    }
}

/// The TypeConversion of a held Option field in a language other than the source's, at a place `variant_raises` does not
/// serve. BC translates the text: Danish and, into a Text, German are assumption `translated-option-fieldref-value-text`
/// (corpus PR 2594, localization/app-xliff/TranslatedOptionSwitchDa.al); in another language only a read of the text refuses.
fn translated_conversion_error(language: i32, text_target: Option<bool>) -> Signal {
    let text = text_target
        .filter(|&code| matches!((language, code), (1030, _) | (1031, false)))
        .map(|code| super::variant_raises::text_conversion_text(language, code));
    if text.is_some() {
        assume(Assumption::TranslatedOptionFieldrefValueText);
    }
    type_conversion(text)
}

pub(super) fn type_conversion(text: Option<String>) -> Signal {
    Signal::Error(Box::new(match text {
        Some(message) => AlError {
            message,
            code: "TypeConversion".into(),
            ..Default::default()
        },
        None => crate::native::unpinned_text_error(
            "TypeConversion",
            "the text of a Variant's TypeConversion in this language and place",
        ),
    }))
}

/// Whether builtin `name` reads its arguments as [`read_text`] gives them: `StrSubstNo`, `Error` and `Message`, which put
/// them into a text.
pub(super) fn reads_text(name: &str) -> bool {
    matches!(
        name,
        "Text.StrSubstNo#1"
            | "Dialog.Message#1"
            | "Dialog.Error#2"
            | "Dialog.ErrorConstant#1"
            | "Dialog.ErrorNotLiteral#1"
            | "Dialog.ErrorComputed#1"
            | "Dialog.ErrorGlobalText#1"
            | "Dialog.ErrorGlobalTextPinned#1"
    )
}

/// The `Format` arguments after the value (`args[1..]`) in the forms the probe measured on the Variant
/// (corpus:"LT OT Format Tests"/VariantOfOptionField_Closed, corpus:"LT OT Format Tests"/Number_OptionField): no length or length 0 with no format, format number 0, 1, 2 or 9,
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

/// How far the captions of a language other than the source's are measured for `Format` with `args[1..]` (`string`: a
/// format string).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Translated {
    /// No length, with no format or format number 0, 2 or 9, of a `FieldRef.Value` or an assigned field (corpus:"LT DK Tests"/OptionFieldFormats
    /// `variant_of_fieldref`, `variant_of_field`), and format number 1 of a `FieldRef.Value` (`fieldref_f1`).
    Pinned,
    /// A length (negative: only cut) with no format, `<Text>`, `<Number>` or `<Standard Format,0>` of a `FieldRef.Value`
    /// (localization/app-xliff/TranslatedOptionValueReadersDa.al:88-91).
    Assumed,
}

impl Translated {
    /// `None`: no cell; the result with the names the value was read with stays.
    fn of(args: &[Value], string: bool, fieldref: bool) -> Option<Self> {
        let int = |i: usize| match args.get(i) {
            None => Some(0),
            Some(Value::Integer(n)) => Some(*n),
            _ => None,
        };
        let length = int(1)?;
        if string {
            let Some(Value::Text(s)) = args.get(2) else {
                return None;
            };
            let measured = ["<Text>", "<Number>", "<Standard Format,0>"].iter().any(|m| s == m);
            return (fieldref && length == 0 && measured).then_some(Self::Assumed);
        }
        match (length, int(2)?) {
            (0, 0 | 2 | 9) => Some(Self::Pinned),
            (0, 1) if fieldref => Some(Self::Pinned),
            (_, 0) if fieldref => Some(Self::Assumed),
            _ => None,
        }
    }
}

/// Whether the corpus pins `Format` with `args[1..]` (`string`: a format string) of a field named in the code that came into
/// the Variant at `place`, in a form [`formatted`] measured. English: every [`measured_form`] of an assigned Variant, and no
/// length with format number 0, 1, 2, 9 or none of a parameter of another codeunit
/// (corpus:"LT OT Format Tests"/VariantOfOptionField_Closed `param_f0`). Another language: the [`Translated::Pinned`] forms of an
/// assigned Variant (corpus:"LT DK Tests"/OptionFieldFormats).
fn field_pinned(place: FieldInto, english: bool, args: &[Value], string: bool) -> bool {
    match place {
        FieldInto::Assigned => english || Translated::of(args, string, false) == Some(Translated::Pinned),
        FieldInto::CodeunitParameter => english && !string && matches!(args.get(1), None | Some(Value::Integer(0))),
        FieldInto::LocalParameter => false,
    }
}

/// What `Format` of a held field shows instead of the names it was read with.
struct Formatted {
    value: Value,
    /// The assumption that covers the `Format` form (`None`: pinned).
    form: Option<Assumption>,
    /// The captions themselves are pinned.
    pinned_captions: bool,
}

fn formatted(ctx: &dyn Ctx, c: &CaptionedOption, args: &[Value], string: bool) -> Option<Formatted> {
    let fieldref = matches!(c.source, OptionSource::FieldRef { .. });
    let form = match &c.source {
        OptionSource::Field(place) => {
            let english = ctx.language() == 1033;
            if english {
                measured_form(args, string).then_some(())?;
            } else {
                Translated::of(args, string, fieldref)?;
            }
            (!field_pinned(*place, english, args, string)).then_some(Assumption::VariantOfOptionFieldCaption)
        }
        // The pinned case reads and formats in one language; a language set between the two is measured by the probe only
        // (TranslatedOptionValueReadersDa.al `LanguageSwitchAfterRead`).
        OptionSource::FieldRef { language } => {
            let pinned = Translated::of(args, string, fieldref)? == Translated::Pinned && *language == ctx.language();
            (!pinned).then_some(Assumption::TranslatedOptionFieldrefValueText)
        }
    };
    let (value, pinned_captions) = in_force(ctx, c)?;
    Some(Formatted {
        value,
        form,
        pinned_captions,
    })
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
/// is formatted as [`formatted`] says; where the names it was read with give the same result, nothing is marked. Every other
/// form, language and value gives the result of those names.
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
    let Some(shown) = formatted(ctx, &c, args, string) else {
        args[0] = Value::CaptionedOption(c);
        return main;
    };
    args[0] = shown.value;
    let head = inner(ctx, r, args);
    args[0] = Value::CaptionedOption(c);
    if same(&main, &head) {
        return main;
    }
    if let Some(a) = shown.form {
        assume(a);
    }
    if !shown.pinned_captions {
        assume(Assumption::TranslatedOptionFieldrefValueText);
    }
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
            table: 50100,
            field: 3,
            source: OptionSource::Field(FieldInto::Assigned),
        }))
    }

    fn text(s: &str) -> Value {
        Value::Text(s.into())
    }

    #[test]
    fn only_a_held_field_loses_the_text_outside_the_language_of_the_source() {
        let text = |s: Signal| match s {
            Signal::Error(e) => (e.code.clone(), crate::native::text_unpinned(&e), e.message.clone()),
            other => panic!("not an error: {other:?}"),
        };
        let raised = || crate::native::raise::<Value>("x", "TypeConversion");
        for (language, held, target) in [
            (1033, true, Some(false)),
            (1033, false, Some(false)),
            (1030, false, None),
        ] {
            let Err(s) = conversion_error(language, held, target, raised()) else {
                panic!("no error");
            };
            assert_eq!(text(s).2, "x");
        }
        let Err(s) = conversion_error(1030, true, None, raised()) else {
            panic!("no error");
        };
        assert!(text(s).1);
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
    fn a_held_field_is_pinned_where_a_test_measured_its_place() {
        let (v, i) = (held(), Value::Integer);
        let number = [v.clone(), i(0), text("<Number>")];
        let length = [v.clone(), i(5)];
        for (place, english, args, string, pinned) in [
            (FieldInto::Assigned, true, &number[..], true, true),
            (FieldInto::Assigned, true, &length[..], false, true),
            (FieldInto::Assigned, false, &[v.clone()][..], false, true),
            (
                FieldInto::CodeunitParameter,
                true,
                &[v.clone(), i(0), i(9)][..],
                false,
                true,
            ),
            (FieldInto::CodeunitParameter, true, &number[..], true, false),
            (FieldInto::CodeunitParameter, true, &length[..], false, false),
            (FieldInto::CodeunitParameter, false, &[v.clone()][..], false, false),
            (FieldInto::LocalParameter, true, &[v.clone()][..], false, false),
        ] {
            assert_eq!(
                field_pinned(place, english, args, string),
                pinned,
                "{place:?} {english} {args:?}"
            );
        }
        for place in FieldInto::ALL {
            assert_eq!(FieldInto::from_number(place.number()), Some(place));
        }
        assert_eq!(FieldInto::from_number(3), None);
    }

    #[test]
    fn a_translated_caption_is_read_in_the_measured_forms_only() {
        let (v, i) = (held(), Value::Integer);
        let of = |args: &[Value], string, fieldref| Translated::of(args, string, fieldref);
        for n in [0, 2, 9] {
            assert!(of(&[v.clone(), i(0), i(n)], false, false) == Some(Translated::Pinned));
        }
        assert!(of(&[v.clone(), i(0), i(1)], false, true) == Some(Translated::Pinned));
        assert!(of(&[v.clone(), i(0), i(1)], false, false).is_none());
        assert!(of(&[v.clone(), i(10)], false, true) == Some(Translated::Assumed));
        assert!(of(&[v.clone(), i(10)], false, false).is_none());
        assert!(of(&[v.clone(), i(-20)], false, true) == Some(Translated::Assumed));
        assert!(of(&[v.clone(), i(0), text("<Text>")], true, true) == Some(Translated::Assumed));
        assert!(of(&[v.clone(), i(0), text("<Text>")], true, false).is_none());
        assert!(of(&[v, i(0), text("<Text,3>")], true, true).is_none());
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
