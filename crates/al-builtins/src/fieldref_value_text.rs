//! A `FieldRef.Value()` converted into a Text or Code variable or by-value parameter (al-vm `Op::ConvertFieldValue`), and
//! a parenthesized `exit((FR.Value()))` into a Text, Code or Integer return.

use crate::native::Signal;
use crate::value::{RtType, Value};

/// A number is its Format text and an Enum its caption ([`crate::ops::number_into_text_field`]); an Option is its caption too,
/// upper-cased into a Code (corpus:"LT Y49 FieldRef Text"/FrEnum_RoundTripEvaluate, corpus:"LT Y49 FieldRef Text"/TryValidateText, corpus:"LT Y49 FieldRef Text"/FrNumberAndOption_IntoTextParam `opt text250` `[Green Cap]`, `opt code20`
/// `[GREEN CAP]`; into an unbounded Text no conversion runs, corpus:"LT CX Scalars"/FieldRefValue_ToTextVariable). `None`: convert as an
/// assignment does.
pub fn fieldref_value_into_text(
    v: &Value,
    t: &RtType,
    ctx: &dyn crate::format::FormatCtx,
) -> Option<Result<Value, Signal>> {
    if let (Value::Option(o, names), RtType::Text(_) | RtType::Code(_)) = (v, t) {
        // The Option a FieldRef hands out carries its captions; an ordinal past them is not pinned.
        let Some(caption) = usize::try_from(*o).ok().and_then(|i| names.get(i)) else {
            return Some(Err(Signal::unsupported(format!(
                "FieldRef.Value of Option ordinal {o} without a caption into a {}",
                crate::describe::Describe::describe(t)
            ))));
        };
        return Some(crate::ops::convert(Value::Text(caption.as_str().into()), t));
    }
    crate::ops::number_into_text_field(v, t, ctx)
}

/// `exit(FR.Value())` from a procedure that returns a Text or Code (al-vm `Op::ConvertFieldValue` at an exit): an
/// Integer, BigInteger (the timestamp too), Decimal, Enum, Option, Boolean, Date or Duration is the value's Format
/// text, as FieldRef.Validate converts it ([`variant_into_text_field`]): upper-cased into a Code, an Option's
/// OptionCaption, an Enum member's Caption or else its name, a Decimal with its thousands separator, and
/// StringLengthExceeded past the length of a Code or a bounded Text (issues 9285 and 9305). Pinned by
/// recordref-fieldref/fieldref-value-convert/FvcTimestampField.al:443 ExitValue_NumberFields, :466 ExitValue_EnumOptionFields,
/// :485 ExitValue_OtherFields, :214 Field0_InsertedRow, and FvcExitValueMore.al:142-282 ExitValue_* (Decimals of 1000 or
/// more, an OptionCaption, an Enum member without a Caption, Text[3] and Text[30]). `unmeasured`: the fact of the session no cell covers (another language, a major the
/// corpus does not cover); there a number or an Enum refuses, since BC gives a text where the Variant conversion
/// raises. `None`: another value or target, which converts as every exit value does.
///
/// `paren`: a parenthesized `exit((FR.Value()))` (issue 9305), see [`paren_at_exit`].
pub fn fieldref_value_at_exit(
    v: &Value,
    t: &RtType,
    ctx: &dyn crate::format::FormatCtx,
    unmeasured: Option<&str>,
    paren: bool,
) -> Option<Result<Value, Signal>> {
    if !matches!(t, RtType::Text(_) | RtType::Code(_)) {
        return None;
    }
    if paren {
        return Some(paren_at_exit(v, t, ctx, unmeasured));
    }
    if let Some(fact) = unmeasured {
        let number = matches!(
            v,
            Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) | Value::Enum(..)
        );
        return number.then(|| {
            Err(Signal::unsupported(format!(
                "exit(FieldRef.Value()) of {} into a {} {fact} (not measured, issue 9285)",
                crate::describe::Describe::describe(v),
                crate::describe::Describe::describe(t)
            )))
        });
    }
    if !measured_at_exit(v) {
        return None;
    }
    variant_into_text_field(v, t, ctx)
}

/// The kinds of value the exit cells measured (FvcTimestampField.al:443, :466, :485, :214).
fn measured_at_exit(v: &Value) -> bool {
    matches!(
        v,
        Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Enum(..)
            | Value::Option(..)
            | Value::Boolean(_)
            | Value::Date(..)
            | Value::Duration(_)
    )
}

/// `exit((FR.Value()))` into a Text or Code (see [`fieldref_value_at_exit`]), under the assumption fieldref-value-exit-paren
/// (corpus PR 1727, FvcExitParen.al:221-541): a measured kind as the plain exit gives it; a Code or Text field its text,
/// upper-cased into a Code (Paren_Code20 :455, Paren_Code10 :473, Paren_TextLetters :491, Paren_TextDigits :509); a Guid its
/// 38-character text in braces (Paren_Guid :527); StringLengthExceeded past a Code or bounded Text. Every other kind, an
/// empty Code or Text and a null Guid (no cell has one), and every kind where `unmeasured` (the cells ran in an en-US
/// session), refuse.
#[cold]
fn paren_at_exit(
    v: &Value,
    t: &RtType,
    ctx: &dyn crate::format::FormatCtx,
    unmeasured: Option<&str>,
) -> Result<Value, Signal> {
    let served = match v {
        _ if unmeasured.is_some() => None,
        _ if measured_at_exit(v) => variant_into_text_field(v, t, ctx),
        Value::Code(s) | Value::Text(s) if !s.as_str().is_empty() => Some(crate::ops::convert(v.clone(), t)),
        Value::Guid(g) if g.iter().any(|b| *b != 0) => Some(crate::ops::convert(v.clone(), t)),
        _ => None,
    };
    if let Some(r) = served {
        crate::assumptions::assume(crate::assumptions::Assumption::FieldRefValueExitParen);
        return r;
    }
    Err(Signal::unsupported(format!(
        "exit((FieldRef.Value())) of {} into a {}{} (not measured, issue 9305)",
        crate::describe::Describe::describe(v),
        crate::describe::Describe::describe(t),
        unmeasured.map(|f| format!(" {f}")).unwrap_or_default()
    )))
}

/// `exit((FR.Value()))` from a procedure that returns an Integer, under the assumption fieldref-value-exit-paren (corpus
/// PR 1727, FvcExitParen.al): a Boolean true is 1 (Paren_BooleanTrue :413); a Code, a Text that is not empty and a Guid
/// that is not null raise `Unable to convert from Microsoft.Dynamics.Nav.Runtime.Nav<Type> to System.Int32.` (Conversion;
/// Paren_Code20 :467, Paren_Code10 :485, Paren_TextLetters :503, Paren_TextDigits :521, Paren_Guid :539). A Boolean false,
/// an empty Text, a Code of digits only (Paren_TextDigits measures a Text) and a null Guid refuse, and so do all of them
/// where `unmeasured`. `None`: another kind, which converts as `I := FR.Value()` does (main's path; the probe's other Integer
/// cells, :233-:449 and :558, give what that path gives).
pub fn paren_exit_into_integer(v: &Value, unmeasured: Option<&str>) -> Option<Result<Value, Signal>> {
    let measured = match v {
        Value::Boolean(b) => *b,
        Value::Code(s) => !s.as_str().is_empty() && !s.as_str().bytes().all(|b| b.is_ascii_digit()),
        Value::Text(s) => !s.as_str().is_empty(),
        Value::Guid(g) => g.iter().any(|b| *b != 0),
        _ => return None,
    } && unmeasured.is_none();
    if !measured {
        return Some(Err(Signal::unsupported(format!(
            "exit((FieldRef.Value())) of {} into an Integer{} (not measured, issue 9305)",
            crate::describe::Describe::describe(v),
            unmeasured.map(|f| format!(" {f}")).unwrap_or_default()
        ))));
    }
    crate::assumptions::assume(crate::assumptions::Assumption::FieldRefValueExitParen);
    let nav = match v {
        Value::Code(_) => "NavCode",
        Value::Text(_) => "NavText",
        Value::Guid(_) => "NavGuid",
        _ => return Some(Ok(Value::Integer(1))),
    };
    Some(crate::native::raise(
        format!(
            "Unable to convert from {}{nav} to System.Int32.",
            crate::fieldref_variant_cells::NS
        ),
        "Conversion",
    ))
}

/// A Variant given to `FieldRef.Validate` or `FieldRef.Value :=` of a Text or Code field: a number, an Enum, an Option, a Date
/// or a Boolean goes in as its Format text (`42`, `12.5`, `1,234.5`, `3000000000`, `01/15/24`, `Yes`, `B`, `Second`), upper-cased
/// into a Code (`YES`), and a text longer than the field raises StringLengthExceeded (recordref-fieldref/recordref/
/// Y47ValidateFieldRef.al:415-570, Y57_*). `None`: convert as an assignment does.
pub fn variant_into_text_field(
    v: &Value,
    t: &RtType,
    ctx: &dyn crate::format::FormatCtx,
) -> Option<Result<Value, Signal>> {
    if !matches!(t, RtType::Text(_) | RtType::Code(_)) {
        return None;
    }
    match v {
        Value::Option(..) => fieldref_value_into_text(v, t, ctx),
        // A Duration too: `1 second 500 milliseconds`, which a Code[20] field cannot hold (recordref-fieldref/fieldref/
        // corpus:"LT Y67 FV Tests"/Validate_Into_Txt_B, corpus:"LT Y67 FV Tests"/Validate_Into_Cod_A Validate_Into_Txt_B, _Cod_B `duration 1500`).
        Value::Date(..) | Value::Boolean(_) | Value::Duration(_) => {
            let text = match crate::format::try_format(v, 0, 0, ctx) {
                Ok(text) => text,
                Err(e) => return Some(Err(Signal::unsupported(e))),
            };
            Some(crate::ops::convert(Value::Text(text.into()), t))
        }
        _ => crate::ops::number_into_text_field(v, t, ctx),
    }
}

/// A `FieldRef.Value()` of a field that is no Blob, assigned to a Blob: from BC 28 `The value "<Format>" can't be evaluated into
/// type BLOB.` (Evaluate:Argument), in BC 27 `Invalid Conversion. Source: Nav<Type>, Destination: NavBLOB.` (Argument), for an
/// Integer, Text, Date and Guid field; the Blob keeps no value (corpus:"LT Y71 Value Conversions"/TryBlob, corpus:"LT Y71 Value Conversions"/BlobForm, corpus:"LT Y71 Value Conversions"/Blob_FromFieldRefValueOfOtherTypes).
/// Other types are refused. `None` when the target is no Blob or the value is one.
pub fn fieldref_value_into_blob(
    v: &Value,
    t: &RtType,
    ctx: &dyn crate::format::FormatCtx,
    evaluate_error: bool,
) -> Option<Result<Value, Signal>> {
    if !matches!(t, RtType::Library(n) if n.eq_ignore_ascii_case("Blob")) || matches!(v, Value::Blob(_)) {
        return None;
    }
    let nav = match v {
        Value::Integer(_) => "NavInteger",
        Value::Text(_) => "NavText",
        Value::Date(..) => "NavDate",
        Value::Guid(_) => "NavGuid",
        other => {
            return Some(Err(Signal::unsupported(format!(
                "FieldRef.Value of {} into a Blob (not pinned)",
                crate::describe::Describe::describe(other)
            ))));
        }
    };
    // `evaluate_error`: the gate FieldRefTextNumberEvaluateErrorFrom28.
    if !evaluate_error {
        return Some(crate::native::raise(
            format!("Invalid Conversion. Source: {nav}, Destination: NavBLOB."),
            "Argument",
        ));
    }
    Some(match crate::format::try_format(v, 0, 0, ctx) {
        Ok(text) => crate::native::raise(
            format!("The value \"{text}\" can't be evaluated into type BLOB."),
            "Evaluate:Argument",
        ),
        Err(e) => Err(Signal::unsupported(e)),
    })
}
