//! A value given to a field of another type through a FieldRef: one table of the value's type and the field's type, the same for
//! `FieldRef.SetRange`, `FieldRef.SetFilter`, `FieldRef.Value` and `FieldRef.Validate` and for the Record calls that take a
//! Variant. Entry: [`into_field`]; al-vm `fieldref_value_into` says for which calls it answers.
//!
//! The rows and their pins (each test of corpus:"LT FRC Number Tests" and corpus:"LT FRC Text Tests" runs all four calls):
//! - A number, a Boolean (0 or 1), an Option or Enum (its ordinal), a Date or a Time (`conv::variant_scalars::temporal_number`)
//!   into a number, Option, Enum or Duration field is that number: corpus:"LT FRC More Tests"/Dec2_Int,
//!   corpus:"LT FRC Bool Date Tests"/Date_Big. A Boolean field takes any number but 0 as true: corpus:"LT FRC Number Tests"/Int5_Bool.
//! - A Decimal that does not fit raises the conversion's overflow (corpus:"LT FRC Number Tests"/Dec15_Int), another number the
//!   arithmetic overflow (corpus:"LT Y67 FV Tests").
//! - A Text or Code is read as a number, never as a member name (corpus:"LT FRC Text Tests"/Code123_Opt,
//!   corpus:"LT FRC Text Tests"/CodeABC_Opt), and never as a date (corpus:"LT FRC Text Tests"/Code123_D).
//! - What has no number there, and every value but another date or time into a Date, Time or DateTime field, raises the Evaluate
//!   error of its Format text: corpus:"LT FRC Number Tests"/Int5_D. A Guid field raises for every value but a Guid
//!   (corpus:"LT FRC Number Tests"/Int5_G) or, written as a Text, the text of one.
//! - A Text or Code field takes the Format text (`fieldref_value_text::variant_into_text_field`).

use crate::conv::variant_scalars::temporal_number;
use crate::fieldref_variant_cells::{guid_value_error, nav_of, temporal_value_error, text_evaluate_error};
use crate::format::FormatCtx;
use crate::library_kind::LibraryKind;
use crate::native::{AlError, Signal};
use crate::value::{RtType, Value};
use rust_decimal::Decimal;
use rust_decimal::prelude::ToPrimitive;

const NS: &str = "Microsoft.Dynamics.Nav.Runtime.";
const MS_PER_DAY: i64 = 86_400_000;

type Converted = Result<Value, Signal>;

fn error(message: String, code: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        ..Default::default()
    }))
}

/// What `v` gives in a field of type `t`, `None` for a cell nobody measured. `variant`: the value is written as a Variant, which
/// only a text into a Guid field and, before BC 28 (`from28` false), the error of a Guid field tell apart.
pub fn into_field(v: &Value, t: &RtType, variant: bool, from28: bool, ctx: &dyn FormatCtx) -> Option<Converted> {
    match t {
        RtType::Integer
        | RtType::BigInteger
        | RtType::Decimal
        | RtType::Duration
        | RtType::Option(_)
        | RtType::Enum(_)
        | RtType::Boolean => into_number(v, t, from28, ctx),
        RtType::Date | RtType::Time | RtType::DateTime => into_temporal(v, t, from28, ctx),
        RtType::Guid => into_guid(v, variant, from28, ctx),
        RtType::Text(_) | RtType::Code(_) if !matches!(v, Value::Text(_) | Value::Code(_)) => {
            crate::fieldref_value_text::variant_into_text_field(v, t, ctx)
        }
        _ => None,
    }
}

/// Whether `v` is a value of the field type `t` itself, a Text and a Code alike.
pub fn own_type(v: &Value, t: &RtType) -> bool {
    matches!(
        (v, t),
        (Value::Integer(_), RtType::Integer)
            | (Value::BigInteger(_), RtType::BigInteger)
            | (Value::Decimal(_), RtType::Decimal)
            | (Value::Duration(_), RtType::Duration)
            | (Value::Boolean(_), RtType::Boolean)
            | (Value::Option(..), RtType::Option(_))
            | (Value::Enum(..), RtType::Enum(_))
            | (Value::Date(..), RtType::Date)
            | (Value::Time(_), RtType::Time)
            | (Value::DateTime(_), RtType::DateTime)
            | (Value::Guid(_), RtType::Guid)
            | (Value::Text(_) | Value::Code(_), RtType::Text(_) | RtType::Code(_))
    )
}

/// Whether a pinned test measures the cell of `v` in a field of type `t` (corpus:"LT Y67 FV Tests",
/// corpus:"LT FRC Number Tests", corpus:"LT FRC Text Tests", corpus:"LT FRC More Tests", corpus:"LT FRC Bool Date Tests",
/// corpus:"LT FVR Date Tests", corpus:"LT FVR Value Tests"); any other cell of [`into_field`] runs through an assumption.
pub fn pinned(v: &Value, t: &RtType) -> bool {
    let temporal = matches!(t, RtType::Date | RtType::Time | RtType::DateTime);
    match (v, t) {
        _ if own_type(v, t) => true,
        (Value::Byte(_) | Value::Char(_), _) => false,
        _ if undefined(v) || matches!(v, Value::Date(_, true)) => false,
        (_, RtType::Text(_) | RtType::Code(_)) => true,
        // The text of a Guid in a Variant.
        (Value::Text(s) | Value::Code(s), RtType::Guid) => crate::ops::parse_guid(s.as_str()).is_none(),
        (_, RtType::Guid) => true,
        (Value::Text(s) | Value::Code(s), _) => {
            plain_text(s.as_str()) && !(temporal && s.as_str().parse::<i64>().is_ok_and(|n| n <= 31))
        }
        (Value::Integer(n), RtType::Date) => !(0..=31).contains(n) || matches!(n, 0 | 1 | 5 | 31),
        (Value::Integer(n), RtType::Time | RtType::DateTime) => !(0..=31).contains(n),
        (Value::BigInteger(n), RtType::Date) => !(0..=31).contains(n) || *n == 5,
        (Value::BigInteger(n), RtType::Time | RtType::DateTime) => !(0..=31).contains(n),
        (Value::Decimal(d), _) if temporal => !d.fract().is_zero() || !(Decimal::ZERO..=Decimal::from(31)).contains(d),
        // False is pinned in the fields corpus:"LT FRC Bool Date Tests" has.
        (Value::Boolean(false), RtType::Time | RtType::DateTime | RtType::Duration | RtType::Enum(_)) => false,
        (Value::Decimal(d), _) => !d.fract().is_zero() || d.to_i32().is_some(),
        _ => true,
    }
}

/// Whether a write (`FieldRef.Value`, `FieldRef.Validate`, `Record.Validate` of a Variant) of `v` into a field of type `t` counts as
/// pinned in every state of the record and under every language. The pins (corpus:"LT Y67 FV Tests", corpus:"REC Validate Variant Tests")
/// measure these kinds on a blank record; they ran unmarked in every state before the table did, and a mark on them now would
/// only take the clean pass from tests whose answer did not change. No new cell comes here: it is [`pinned`] or assumed.
pub fn pinned_in_every_state(v: &Value, t: &RtType, variant: bool, validate: bool) -> bool {
    let small = |n: i64| (0..=31).contains(&n);
    let digits = |s: &str| {
        s.bytes()
            .all(|b| b.is_ascii_digit())
            .then(|| s.parse::<i64>().ok())
            .flatten()
    };
    let letters = |s: &str| {
        s.is_empty() || s.bytes().all(|b| b.is_ascii_alphanumeric()) && s.bytes().any(|b| b.is_ascii_alphabetic())
    };
    match (v, t) {
        (_, RtType::Text(_) | RtType::Code(_)) => true,
        (Value::Text(s) | Value::Code(s), RtType::Guid) => {
            !variant && (!validate || crate::ops::parse_guid(s.as_str()).is_some())
        }
        (Value::Text(s) | Value::Code(s), RtType::Option(_)) if !validate && !has_digit(s.as_str()) => true,
        (Value::Text(s) | Value::Code(s), _) => {
            letters(s.as_str())
                || digits(s.as_str()).is_some_and(|n| match t {
                    RtType::Date | RtType::Time | RtType::DateTime => !small(n),
                    RtType::Boolean => n != 0 && whole_into(n, t).is_some(),
                    _ => whole_into(n, t).is_some(),
                })
        }
        (_, RtType::Guid) => true,
        (Value::Byte(_) | Value::Char(_), _) => {
            matches!(
                t,
                RtType::Integer | RtType::BigInteger | RtType::Decimal | RtType::Duration | RtType::Option(_)
            )
        }
        (Value::Date(_, true), _) => false,
        _ if undefined(v) => {
            matches!(
                t,
                RtType::Integer | RtType::BigInteger | RtType::Decimal | RtType::Duration
            )
        }
        (Value::Boolean(b), _) => *b || matches!(t, RtType::Date | RtType::Time | RtType::DateTime | RtType::Guid),
        (Value::Decimal(d), RtType::Date | RtType::Time | RtType::DateTime) => {
            !d.fract().is_zero() || !d.to_i64().is_some_and(small)
        }
        // A whole Decimal that does not fit raises another error than it did before the table.
        (Value::Decimal(d), _) if whole_field(t) && d.fract().is_zero() => {
            !(d.is_zero() && *t == RtType::Boolean) && d.to_i64().is_some_and(|n| whole_into(n, t).is_some())
        }
        (Value::Integer(n), RtType::Date | RtType::Time | RtType::DateTime) => !small(i64::from(*n)),
        (Value::BigInteger(n), RtType::Date | RtType::Time | RtType::DateTime) => !small(*n),
        (_, RtType::Boolean) => whole_of(v) != Some(0),
        _ => true,
    }
}

/// Whether the write of the typed value `v` into a Guid field is pinned before BC 28, where the error names the value's type
/// (corpus:"LT FRC Number Tests", corpus:"LT FRC Bool Date Tests").
pub fn typed_into_guid_pinned_before_28(v: &Value) -> bool {
    !matches!(
        v,
        Value::Duration(_) | Value::Option(..) | Value::Enum(..) | Value::Time(_) | Value::DateTime(_)
    )
}

/// An undefined Date, Time or DateTime.
fn undefined(v: &Value) -> bool {
    matches!(v, Value::Date(0, _) | Value::Time(0) | Value::DateTime(0))
}

/// A text of digits, of letters and digits, or an empty one, as the pinned cells have (`42`, `abc`, `C1`, ``).
fn plain_text(s: &str) -> bool {
    s.bytes().all(|b| b.is_ascii_alphanumeric()) && s.trim_start_matches('0').len() <= 9
}

fn has_digit(s: &str) -> bool {
    s.bytes().any(|b| b.is_ascii_digit())
}

fn format_text(v: &Value, ctx: &dyn FormatCtx) -> Option<String> {
    crate::format::try_format(v, 0, 0, ctx).ok()
}

/// Whether a field of type `t` reads a whole number ([`whole_into`]).
fn whole_field(t: &RtType) -> bool {
    whole_into(0, t).is_some() && *t != RtType::Decimal
}

/// The .NET type a number field reads its value as.
fn wide(t: &RtType) -> bool {
    matches!(t, RtType::BigInteger | RtType::Duration)
}

/// The whole number `n` in a number field; `None` when it does not fit the Integer an Integer, Option, Enum and Boolean field
/// read.
pub(crate) fn whole_into(n: i64, t: &RtType) -> Option<Value> {
    Some(match t {
        RtType::BigInteger => Value::BigInteger(n),
        RtType::Duration => Value::Duration(n),
        RtType::Decimal => Value::Decimal(Decimal::from(n)),
        RtType::Integer => Value::Integer(i32::try_from(n).ok()?),
        RtType::Option(m) => Value::Option(i32::try_from(n).ok()?, m.clone()),
        RtType::Enum(id) => Value::Enum(*id, i32::try_from(n).ok()?),
        RtType::Boolean => Value::Boolean(i32::try_from(n).ok()? != 0),
        _ => return None,
    })
}

/// The number a value stands for: a Decimal, a DateTime and a text have rules of their own (`into_number`).
fn whole_of(v: &Value) -> Option<i64> {
    Some(match v {
        Value::Boolean(b) => i64::from(*b),
        Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => i64::from(*n),
        Value::BigInteger(n) | Value::Duration(n) => *n,
        Value::Byte(n) => i64::from(*n),
        Value::Char(n) => i64::from(*n),
        Value::Date(..) | Value::Time(_) => temporal_number(v).unwrap_or(0),
        _ => return None,
    })
}

fn into_number(v: &Value, t: &RtType, from28: bool, ctx: &dyn FormatCtx) -> Option<Converted> {
    match (v, t) {
        (Value::Text(s) | Value::Code(s), _) => return text_into_number(s.as_str(), t, from28),
        (Value::Decimal(_), RtType::Decimal) => return None,
        (Value::Decimal(d), _) => {
            let whole = d.fract().is_zero().then(|| d.to_i64()).flatten();
            let to = if wide(t) { "System.Int64" } else { "System.Int32" };
            return Some(whole.and_then(|n| whole_into(n, t)).ok_or_else(|| {
                error(
                    format!("Overflow under conversion of {NS}Decimal18 value {d} to {to}."),
                    "ConversionCast",
                )
            }));
        }
        (Value::DateTime(x), RtType::BigInteger | RtType::Decimal | RtType::Duration) => {
            return whole_into(temporal_number(&Value::DateTime(*x)).unwrap_or(0), t).map(Ok);
        }
        // Into the fields that read an Integer a DateTime has no number, and a Guid has none in any field.
        (Value::DateTime(_) | Value::Guid(_), _) => return Some(Err(no_number_error(v, t, from28, ctx)?)),
        _ => {}
    }
    let n = whole_of(v)?;
    Some(whole_into(n, t).ok_or_else(|| error("Arithmetic operation resulted in an overflow.".into(), "AL:Overflow")))
}

/// The error of a DateTime or a Guid in a number field: from BC 28 the Evaluate error of its Format text, code
/// Evaluate:Conversion; before, the conversion error of its .NET type (corpus:"LT Y67 FV Tests").
fn no_number_error(v: &Value, t: &RtType, from28: bool, ctx: &dyn FormatCtx) -> Option<Signal> {
    if !from28 {
        let nav = if matches!(v, Value::Guid(_)) {
            "NavGuid"
        } else {
            "NavDateTime"
        };
        return Some(error(
            format!("Unable to convert from {NS}{nav} to System.Int32."),
            "Conversion",
        ));
    }
    let Signal::Error(mut e) = text_evaluate_error(&format_text(v, ctx)?, t, true)? else {
        return None;
    };
    e.code = "Evaluate:Conversion".into();
    Some(Signal::Error(e))
}

/// A Text or Code read as a number. An Integer, BigInteger, Option, Enum, Boolean and Duration field takes blanks around the
/// number, one leading sign and digits; a Decimal field also [`decimal_text`]. A number out of range raises the .NET overflow.
fn text_into_number(s: &str, t: &RtType, from28: bool) -> Option<Converted> {
    let evaluate = || text_evaluate_error(s, t, from28).map(Err);
    if !s.bytes().all(|b| matches!(b, b' '..=b'~')) {
        return None;
    }
    if matches!(t, RtType::Decimal) {
        return match decimal_text(s) {
            DecimalText::Number(d) => Some(Ok(Value::Decimal(d))),
            DecimalText::NoNumber => evaluate(),
            DecimalText::Unmeasured => None,
        };
    }
    let trimmed = s.trim_matches(' ');
    let digits = trimmed.strip_prefix(['+', '-']).unwrap_or(trimmed);
    if digits.is_empty() || !digits.bytes().all(|b| b.is_ascii_digit()) {
        return evaluate();
    }
    let fitting = trimmed.parse::<i64>().ok().and_then(|n| whole_into(n, t));
    Some(fitting.ok_or_else(|| {
        let bits = if wide(t) { 64 } else { 32 };
        error(
            format!("Value was either too large or too small for an Int{bits}."),
            "AL:Overflow",
        )
    }))
}

enum DecimalText {
    Number(Decimal),
    NoNumber,
    /// A text of digits, signs and separators in an order nobody measured, or of more than 15 digits.
    Unmeasured,
}

/// A text into a Decimal field, en-US: blanks around it, one sign before or after the number, digits with `,` between them (which
/// says nothing: `1,5` is 15) and one `.` before, after or between the digits.
fn decimal_text(s: &str) -> DecimalText {
    let s = s.trim_matches(' ');
    let (negative, body) = if let Some(rest) = s.strip_prefix(['+', '-']) {
        (s.starts_with('-'), rest)
    } else if let Some(rest) = s.strip_suffix('-') {
        (true, rest)
    } else {
        (false, s)
    };
    if !body.bytes().any(|b| b.is_ascii_digit()) || body.bytes().any(|b| !matches!(b, b'0'..=b'9' | b',' | b'.')) {
        return DecimalText::NoNumber;
    }
    let (whole, fraction) = body.split_once('.').unwrap_or((body, ""));
    if fraction.contains('.') {
        return DecimalText::NoNumber;
    }
    if whole.starts_with(',') || whole.ends_with(',') || whole.contains(",,") || fraction.contains(',') {
        return DecimalText::Unmeasured;
    }
    let digits: String = body.chars().filter(|c| *c != ',').collect();
    if digits.len() > 16 {
        return DecimalText::Unmeasured;
    }
    let digits = format!("0{}", digits.trim_end_matches('.'));
    match digits.parse::<Decimal>() {
        Ok(d) if negative => DecimalText::Number(-d),
        Ok(d) => DecimalText::Number(d),
        Err(_) => DecimalText::Unmeasured,
    }
}

/// Into a Date, Time or DateTime field: another date or time by the rule of its pair, every other value the error of its text.
fn into_temporal(v: &Value, t: &RtType, from28: bool, ctx: &dyn FormatCtx) -> Option<Converted> {
    let not_valid = |what: &str, code: &str| Some(Err(error(format!("The {what} is not valid."), code)));
    match (v, t) {
        (Value::Date(..), RtType::Date) | (Value::Time(_), RtType::Time) | (Value::DateTime(_), RtType::DateTime) => {
            None
        }
        // An undefined value is the undefined value of the field.
        (Value::Date(0, _) | Value::Time(0) | Value::DateTime(0), _) => Some(Ok(match t {
            RtType::Date => Value::Date(0, false),
            RtType::Time => Value::Time(0),
            _ => Value::DateTime(0),
        })),
        (Value::Date(n, false), RtType::DateTime) => Some(Ok(Value::DateTime((i64::from(*n) - 1) * MS_PER_DAY + 1))),
        // A Time is that time on 0001-01-02. Midnight (stored as 1) gives other days in BC, which no rule explains yet.
        (Value::Time(x), RtType::DateTime) if *x > 0 => Some(Ok(Value::DateTime(*x + MS_PER_DAY))),
        (Value::Time(x), RtType::Date) if *x > 0 => not_valid("date", "DateInvalid"),
        (Value::DateTime(_), RtType::Date) => not_valid("date", "DateInvalid"),
        (Value::Date(..) | Value::DateTime(_), RtType::Time) => not_valid("time", "InvalidTime"),
        (Value::Date(..) | Value::Time(_), _) => None,
        _ => Some(Err(temporal_value_error(nav_of(v)?, &format_text(v, ctx)?, t, from28))),
    }
}

/// Into a Guid field: a Text or Code written as such is read as a Guid; every other value raises the Evaluate error of its text.
fn into_guid(v: &Value, variant: bool, from28: bool, ctx: &dyn FormatCtx) -> Option<Converted> {
    match v {
        Value::Guid(_) => None,
        Value::Text(s) | Value::Code(s) if !variant => {
            let guid =
                crate::ops::parse_guid(s.as_str()).or_else(|| crate::ops::parse_guid_without_hyphens(s.as_str()));
            Some(guid.map_or_else(crate::native::invalid_guid_format, |g| Ok(Value::Guid(g))))
        }
        _ => {
            // Only the text before BC 28 names the type of the value; its name for a RecordId is not measured.
            let nav = match (variant, from28) {
                (true, _) => "NavVariant",
                (false, true) if matches!(v, Value::Library(LibraryKind::RecordId, _)) => "NavRecordId",
                // As before the table. BC raises the Guid format error; no corpus test has the cell yet.
                (false, _) if matches!(v, Value::DateFormula(_)) => "NavVariant",
                (false, _) => nav_of(v)?,
            };
            Some(Err(guid_value_error(nav, &format_text(v, ctx)?, from28)))
        }
    }
}
