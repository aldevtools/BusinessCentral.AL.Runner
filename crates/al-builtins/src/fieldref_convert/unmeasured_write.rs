//! What a write through a FieldRef (`FieldRef.Value`, `FieldRef.Validate`, `Record.Validate` of a Variant) gives where no test
//! measures the table of `fieldref_convert`: under another GlobalLanguage than 1033 and into a system field. It is the answer
//! these writes had before the table, from corpus:"LT Y67 FV Tests", in every state, language and BC version. A cell where the table
//! says the same is no new answer and carries no mark (al-vm `fieldref_value_into`). Entry: [`unmeasured_write`]. It goes when
//! the probe of the assumption `fieldref-other-type-value` has those languages and fields.

use super::{Converted, MS_PER_DAY, NS, error, error_text, whole_into};
use crate::fieldref_variant_cells::{guid_value_error, nav_of, temporal_value_error, text_evaluate_error};
use crate::format::FormatCtx;
use crate::native::Signal;
use crate::value::{RtType, Value};
use rust_decimal::Decimal;

/// How the write reads its value.
#[derive(Debug, Clone, Copy)]
pub struct Write {
    /// `Validate`, not `FieldRef.Value`.
    pub validate: bool,
    /// The value is a text that names a member of the Option or Enum field.
    pub names_member: bool,
    /// BC 28 or later.
    pub from28: bool,
}

/// The answer of the write `w` of `v` into a field of type `t`; `None`: it converts as an assignment does.
pub fn unmeasured_write(v: &Value, t: &RtType, w: Write, ctx: &dyn FormatCtx) -> Option<Converted> {
    if let (RtType::Guid, Value::Text(s) | Value::Code(s)) = (t, v) {
        // A Variant and a Text raise different errors here.
        return (w.validate && crate::ops::parse_guid(s.as_str()).is_none()).then(|| {
            Err(Signal::unsupported(
                "FieldRef.Validate of a text that is no GUID into a Guid field (not measured here)",
            ))
        });
    }
    let answer = if w.names_member {
        None
    } else {
        by_kind(v, t, w.from28, ctx)
    };
    answer.or_else(|| match (v, t) {
        // `FieldRef.Value :=` of any text that is not all digits raises, a member name too (corpus:"LT U Cds Option Tests"
        // `fieldref_set_alpha`, corpus:"LT OB Field").
        (Value::Text(s) | Value::Code(s), RtType::Option(_)) if !w.validate => Some(Err(if digits(s.as_str()) {
            Signal::unsupported(format!(
                "FieldRef.Value := '{}' on an Option field (not measured here)",
                s.as_str()
            ))
        } else {
            text_evaluate_error(s.as_str(), t, w.from28)?
        })),
        _ => crate::fieldref_value_text::variant_into_text_field(v, t, ctx),
    })
}

fn by_kind(v: &Value, t: &RtType, from28: bool, ctx: &dyn FormatCtx) -> Option<Converted> {
    match t {
        RtType::Guid if matches!(v, Value::Guid(_)) => None,
        RtType::Guid => Some(Err(guid_value_error(
            "NavVariant",
            &error_text(v, from28, ctx)?,
            from28,
        ))),
        RtType::Date | RtType::Time | RtType::DateTime => into_temporal(v, t, from28, ctx),
        _ => into_number(v, t, from28, ctx),
    }
}

fn into_number(v: &Value, t: &RtType, from28: bool, ctx: &dyn FormatCtx) -> Option<Converted> {
    whole_into(0, t)?;
    match v {
        Value::Decimal(d) if !d.fract().is_zero() => (*t != RtType::Decimal).then(|| {
            let bits = if super::wide(t) { 64 } else { 32 };
            Err(error(
                format!("Overflow under conversion of {NS}Decimal18 value {d} to System.Int{bits}."),
                "ConversionCast",
            ))
        }),
        // A DateTime is a number in a Decimal, BigInteger and Duration field only.
        Value::DateTime(x) if *x > 0 && (super::wide(t) || *t == RtType::Decimal) => {
            whole_into(*x + 366 * MS_PER_DAY, t).map(Ok)
        }
        Value::DateTime(x) if *x <= 0 => None,
        Value::DateTime(_) | Value::Guid(_) => Some(Err(super::no_number_error(v, t, from28, ctx)?)),
        Value::Text(s) | Value::Code(s) if no_number(s.as_str()) => {
            Some(Err(text_evaluate_error(s.as_str(), t, from28)?))
        }
        _ => {
            let n = number_of(v)?;
            // 0 into a Boolean field had no answer of its own.
            (n != 0 || *t != RtType::Boolean).then(|| {
                whole_into(n, t)
                    .ok_or_else(|| error("Arithmetic operation resulted in an overflow.".into(), "AL:Overflow"))
            })
        }
    }
}

/// The number a value stands for in a number field, `None` for a value that is no number there.
fn number_of(v: &Value) -> Option<i64> {
    Some(match v {
        Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => i64::from(*n),
        Value::BigInteger(n) | Value::Duration(n) => *n,
        Value::Boolean(true) => 1,
        Value::Decimal(d) => i64::try_from(*d).ok()?,
        Value::Date(n, false) if *n > 0 => 2 * i64::from(*n) + 731,
        Value::Time(x) if *x > 0 => *x,
        Value::Text(s) | Value::Code(s) if digits(s.as_str()) => s.parse().ok()?,
        _ => return None,
    })
}

fn into_temporal(v: &Value, t: &RtType, from28: bool, ctx: &dyn FormatCtx) -> Option<Converted> {
    match v {
        Value::Date(_, true) | Value::Date(..=0, _) | Value::Time(..=0) | Value::DateTime(..=0) => None,
        Value::Date(..) | Value::Time(_) | Value::DateTime(_) => super::into_temporal(v, t, from28, ctx),
        Value::Byte(_) | Value::Char(_) => None,
        _ if from28 && !never_temporal(v) => None,
        _ => Some(Err(temporal_value_error(
            nav_of(v)?,
            &error_text(v, from28, ctx)?,
            t,
            from28,
        ))),
    }
}

/// Whether the Format text of `v` cannot be a date, a time or a datetime: a text with a letter or empty, a Guid, a Boolean, a
/// Duration, a caption, a negative or fractional number or one above 31.
fn never_temporal(v: &Value) -> bool {
    let days = 0..=31;
    match v {
        Value::Text(s) | Value::Code(s) => {
            no_number(s.as_str()) || digits(s.as_str()) && s.parse::<i64>().is_ok_and(|n| n > 31)
        }
        Value::Integer(n) => !days.contains(&i64::from(*n)),
        Value::BigInteger(n) => !days.contains(n),
        Value::Decimal(d) => !d.fract().is_zero() || *d < Decimal::ZERO || *d > Decimal::from(31),
        Value::Boolean(_) | Value::Guid(_) | Value::Duration(_) | Value::Option(..) | Value::Enum(..) => true,
        _ => false,
    }
}

/// A text that is no number: empty, or letters and digits with a letter (`abc`, `C1`, ``).
fn no_number(s: &str) -> bool {
    s.is_empty() || s.bytes().all(|b| b.is_ascii_alphanumeric()) && s.bytes().any(|b| b.is_ascii_alphabetic())
}

fn digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}
