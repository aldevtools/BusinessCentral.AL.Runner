//! What TestField `AsInteger()`, `AsDecimal()`, `AsBoolean()`, `AsDate()`, `AsTime()` and `AsDateTime()` answer or raise for
//! the value a control holds. It depends on the value alone: not on what the control is bound to, its page or
//! how the page was opened (corpus-pr2502:"LT ASC Var Tests", corpus-pr2502:"LT ASC Field Tests", corpus-pr2502:"LT ASC Shape Tests",
//! corpus-pr2624:"LT ASC More Tests", corpus-pr2860:"LT ADS Series Tests", corpus-pr2860:"LT ADS Time Tests").

use super::error_code;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use rust_decimal::Decimal;
use rust_decimal::prelude::ToPrimitive;
use std::str::FromStr;

/// The kind of value the client holds for the control, with its name in BC's "Invalid Conversion" text.
enum Held<'a> {
    Text(&'a str),
    Whole(&'static str, i64),
    Decimal(Decimal),
    Boolean(bool),
    Temporal(&'a Value),
    Duration,
    Guid,
}

fn held(v: &Value) -> Option<Held<'_>> {
    Some(match v {
        // Rendered content and call stack markers, and closing dates, are not measured.
        Value::Text(s) | Value::Code(s) if s.has_marker() => return None,
        Value::Date(_, true) => return None,
        Value::Text(s) | Value::Code(s) => Held::Text(s.as_str()),
        // The client's text of a formula is without the angle brackets (FormulaSet).
        Value::DateFormula(s) => Held::Text(s.trim_start_matches('<').trim_end_matches('>')),
        Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => Held::Whole("Int32", i64::from(*n)),
        Value::BigInteger(n) => Held::Whole("Int64", *n),
        Value::Decimal(d) => Held::Decimal(*d),
        Value::Boolean(b) => Held::Boolean(*b),
        Value::Date(..) | Value::Time(_) | Value::DateTime(_) => Held::Temporal(v),
        Value::Duration(_) => Held::Duration,
        Value::Guid(_) => Held::Guid,
        _ => return None,
    })
}

/// The run went through an answer no pinned corpus case shows.
fn measured() {
    assume(Assumption::TestPageFieldAsConversions);
}

fn invalid(source: &str, to: &RtType) -> Signal {
    measured();
    let destination = match to {
        RtType::Integer => "NavInteger",
        RtType::Decimal => "NavDecimal",
        RtType::Boolean => "NavBoolean",
        RtType::Date => "NavDate",
        _ => "NavTime",
    };
    error_code(
        format!("Invalid Conversion. Source: {source}, Destination: {destination}."),
        "Argument",
    )
}

/// AL:Format of a text. `AsDecimal` of a text with no digit is pinned (corpus:"LT CA TestPage Tests"/Ca01_AsDecimal_BlankZeroControlAndEmptyText,
/// corpus:"LT CA TestPage Tests"/Ca01_AsDecimal_TextControlWithNumberAndNonNumber); every other use is measured only.
fn bad_format(text: &str) -> Signal {
    error_code(
        format!("The input string '{text}' was not in a correct format."),
        "AL:Format",
    )
}

/// An exception of BC's that no AL code catches, so no test can go on past it.
pub(super) fn uncatchable(method: &str) -> Signal {
    Signal::unsupported(format!(
        "{method} on a TestPage control of this type (BC raises an exception no AL code catches)"
    ))
}

/// .NET's number whitespace.
fn number_trim(s: &str) -> &str {
    s.trim_matches(|c| matches!(c, ' ' | '\t'..='\r'))
}

fn int32_overflow() -> Signal {
    error_code("Value was either too large or too small for an Int32.", "AL:Overflow")
}

/// A whole number as AsTime reads it: 0 is `0T`, and `n` is the time `n - 1` milliseconds after midnight.
fn time_of(n: i64) -> Result<Value, Signal> {
    const MILLISECONDS_PER_DAY: i64 = 86_400_000;
    measured();
    if i32::try_from(n).is_err() {
        return Err(int32_overflow());
    }
    match n {
        0..=MILLISECONDS_PER_DAY => Ok(Value::Time(n)),
        _ => Err(error_code("The time is not valid.", "InvalidTime")),
    }
}

/// A whole number as AsDate reads it (corpus-pr2860:"LT ADS Series Tests"): 0 is `0D`, 1 and 2 are 0001-01-02, and
/// 737..7304850 are 0001-01-01 plus (number / 2 rounded up) - 367 days, an even number as that day's closing date.
fn date_of(n: i64) -> Result<Value, Signal> {
    // The number that is 9999-12-31 as a closing date.
    const LAST: i32 = 7_304_850;
    measured();
    assume(Assumption::TestPageFieldAsDateOfWholeNumber);
    let n = i32::try_from(n).map_err(|_| int32_overflow())?;
    match n {
        0 => Ok(Value::Date(0, false)),
        1 | 2 => Ok(Value::Date(2, false)),
        // `Value::Date` counts 0001-01-01 as day 1.
        737..=LAST => Ok(Value::Date((n + 1) / 2 - 366, n % 2 == 0)),
        _ => Err(error_code("The date is not valid.", "DateInvalid")),
    }
}

/// AsDateTime of a Time: blank stays blank, any other is that time on 0001-01-02 in the session's time zone, which is
/// always UTC here (corpus-pr2860:"LT ADS Time Tests", corpus-pr2502:"LT ASC Var Tests"). 000000T is refused: BC's
/// DateTime for it formats as year 0 (same probe), which the runner's DateTime does not.
fn date_time_of(t: i64) -> Result<Value, Signal> {
    const MILLISECONDS_PER_DAY: i64 = 86_400_000;
    measured();
    assume(Assumption::TestPageFieldAsDateTimeOfTime);
    // `Value::Time` and `Value::DateTime` both count from 1, and 0 is blank.
    match t {
        0 => Ok(Value::DateTime(0)),
        1 => unsupported("AsDateTime of the Time 000000T (BC formats that DateTime as year 0, not implemented)"),
        _ => Ok(Value::DateTime(MILLISECONDS_PER_DAY + t)),
    }
}

/// AsTime of a date or a date time: blank stays blank, any other raises.
fn no_time(t: i64, to: &RtType) -> Result<Value, Signal> {
    measured();
    if t == 0 {
        return Ok(Value::default_for(to));
    }
    Err(error_code("The time is not valid.", "InvalidTime"))
}

/// Digits, an `e`, digits.
fn exponent(s: &str) -> bool {
    let number = |p: &str| !p.is_empty() && p.bytes().all(|b| b.is_ascii_digit());
    s.split_once(['e', 'E']).is_some_and(|(m, e)| number(m) && number(e))
}

/// A hyphen with a digit on both sides, as a date text has.
fn inner_hyphen(s: &str) -> bool {
    s.as_bytes()
        .windows(3)
        .any(|w| w[0].is_ascii_digit() && w[1] == b'-' && w[2].is_ascii_digit())
}

fn text_as(text: &str, to: &RtType, original: Value) -> Result<Value, Signal> {
    let trimmed = number_trim(text);
    let digits = trimmed.strip_prefix(['+', '-']).unwrap_or(trimmed);
    let whole = !digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit());
    match to {
        RtType::Integer => match trimmed.parse::<i32>() {
            Ok(n) => {
                measured();
                Ok(Value::Integer(n))
            }
            Err(_) => Err(invalid("String", to)),
        },
        RtType::Boolean if trimmed.eq_ignore_ascii_case("true") || trimmed.eq_ignore_ascii_case("false") => {
            measured();
            Ok(Value::Boolean(trimmed.eq_ignore_ascii_case("true")))
        }
        RtType::Boolean | RtType::Date => Err(invalid("String", to)),
        RtType::Time => match trimmed.parse::<i32>() {
            Ok(n) => time_of(i64::from(n)),
            Err(_) => {
                measured();
                Err(if whole { int32_overflow() } else { bad_format(text) })
            }
        },
        RtType::Decimal => {
            // The rejected texts with a digit that are measured are an exponent, a time's colon, a date's slashes or inner
            // hyphens, and a date formula. Any other is left unanswered. A blank or a word of a Text control is the pinned shape; of a Code or a DateFormula it is measured only.
            let pinned = matches!(original, Value::Text(_)) && !text.bytes().any(|b| b.is_ascii_digit());
            let formula = matches!(original, Value::DateFormula(_));
            match ops::convert(original, to) {
                Ok(d) => Ok(d),
                // A plus sign before a whole number is measured; no more digits than a Decimal of the runner holds.
                Err(_) if whole && trimmed == text && trimmed.starts_with('+') && digits.len() <= 17 => {
                    measured();
                    Decimal::from_str(digits)
                        .map(Value::Decimal)
                        .map_err(|e| Signal::unsupported(e.to_string()))
                }
                Err(_)
                    if !text.bytes().any(|b| b.is_ascii_digit())
                        || formula
                        || text.contains([':', '/'])
                        || inner_hyphen(digits)
                        || exponent(digits) =>
                {
                    if !pinned {
                        measured();
                    }
                    Err(bad_format(text))
                }
                Err(_) => {
                    unsupported("AsDecimal of a Text control whose text has digits but is no number (not pinned)")
                }
            }
        }
        _ => Err(uncatchable("AsDateTime")),
    }
}

/// The conversion of a value the probe does not measure (a label's caption, a marker text, a closing date): the plain one,
/// but `AsDecimal` of a Text with no digit raises AL:Format (corpus:"LT CA TestPage Tests"/Ca01_AsDecimal_BlankZeroControlAndEmptyText,
/// corpus:"LT CA TestPage Tests"/Ca01_AsDecimal_TextControlWithNumberAndNonNumber) and one with digits that does not convert is refused.
pub(super) fn unmeasured_as(v: Value, to: &RtType) -> Result<Value, Signal> {
    if let (RtType::Decimal, Value::Text(t)) = (to, &v) {
        let t = t.to_string();
        return match ops::convert(v, to) {
            Ok(d) => Ok(d),
            Err(_) if !t.bytes().any(|b| b.is_ascii_digit()) => Err(bad_format(&t)),
            Err(_) => unsupported("AsDecimal of a Text control whose text has digits but is no number (not pinned)"),
        };
    }
    ops::convert(v, to)
}

/// `v`, the value of a control, as the type `to` its As* method returns.
pub(super) fn control_value_as(v: Value, to: &RtType) -> Result<Value, Signal> {
    let Some(kind) = held(&v) else {
        return unmeasured_as(v, to);
    };
    match (kind, to) {
        (Held::Temporal(_), RtType::Integer) => Err(uncatchable("AsInteger")),
        (Held::Temporal(_), RtType::Decimal) => Err(uncatchable("AsDecimal")),
        (Held::Temporal(_), RtType::Boolean) => Err(invalid("DateTime", to)),
        // A time has no date and a date or a date time no time, blank aside.
        (Held::Temporal(Value::Time(t)), RtType::Date) | (Held::Temporal(Value::DateTime(t)), RtType::Date) => {
            measured();
            match t {
                0 => Ok(Value::default_for(to)),
                _ => Err(error_code("The date is not valid.", "DateInvalid")),
            }
        }
        (Held::Temporal(&Value::Date(t, _)), RtType::Time) => no_time(i64::from(t), to),
        (Held::Temporal(&Value::DateTime(t)), RtType::Time) => no_time(t, to),
        (Held::Temporal(&Value::Time(t)), RtType::DateTime) => date_time_of(t),
        (Held::Temporal(_), _) => ops::convert(v, to),
        (_, RtType::DateTime) => Err(uncatchable("AsDateTime")),
        (Held::Text(text), _) => {
            let text = text.to_string();
            text_as(&text, to, v)
        }
        (Held::Duration, _) => Err(invalid("TimeSpan", to)),
        (Held::Guid, _) => Err(invalid("Guid", to)),
        (Held::Boolean(b), RtType::Integer) => {
            measured();
            Ok(Value::Integer(i32::from(b)))
        }
        (Held::Boolean(b), RtType::Decimal) => {
            // main answered true only.
            if !b {
                measured();
            }
            Ok(Value::Decimal(Decimal::from(u8::from(b))))
        }
        (Held::Boolean(b), RtType::Time) => time_of(i64::from(b)),
        (Held::Boolean(_), RtType::Date) => Err(invalid("Boolean", to)),
        (Held::Whole(source, _), RtType::Boolean) => Err(invalid(source, to)),
        (Held::Whole(_, n), RtType::Time) => time_of(n),
        // An option is measured at the ordinals 0 and 1, an enum at 0 and 5 (corpus-pr2502:"LT ASC Field Tests").
        (Held::Whole(_, n), RtType::Date)
            if matches!(v, Value::Option(..)) && !matches!(n, 0 | 1)
                || matches!(v, Value::Enum(..)) && !matches!(n, 0 | 5) =>
        {
            ops::convert(v, to)
        }
        (Held::Whole(_, n), RtType::Date) => date_of(n),
        // A decimal is rounded to a whole number first, a half to the even neighbor (Dec25, Dec27, Dec35, DecNegative,
        // DecThousand).
        (Held::Decimal(d), RtType::Integer | RtType::Time) => {
            // A negative number that rounds to 0 is not measured.
            let rounded = d.round();
            match rounded.to_i32() {
                Some(n) if n == 0 && d.is_sign_negative() && !d.is_zero() => ops::convert(v, to),
                Some(n) if *to == RtType::Integer => {
                    if !d.is_integer() {
                        measured();
                    }
                    Ok(Value::Integer(n))
                }
                Some(n) => time_of(i64::from(n)),
                None => ops::convert(v, to),
            }
        }
        (Held::Decimal(_), RtType::Boolean | RtType::Date) => Err(invalid("Decimal", to)),
        _ => ops::convert(v, to),
    }
}
