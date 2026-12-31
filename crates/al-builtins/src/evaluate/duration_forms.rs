//! The Duration texts of numbers alone and of `value unit` pairs, as `Evaluate` reads them in an en-US session
//! (assumption `evaluate-format-one-two`, corpus PR 3064). Entry points: `numbers` (format numbers 0 and 1) and
//! `number_two` (format number 2). For 0 and 1 a text outside these forms is left to `duration`; `number_two` says
//! whether it is a text of numbers at all.

use super::Parsed;
use crate::value::Value;
use rust_decimal::Decimal;

/// Milliseconds of a day, hour, minute, second and millisecond: the units in the order of their codes.
const MILLISECONDS: [i64; 5] = [86_400_000, 3_600_000, 60_000, 1000, 1];
const DAY: usize = 0;
const HOUR: usize = 1;

pub(super) fn digits(t: &str) -> bool {
    !t.is_empty() && t.bytes().all(|b| b.is_ascii_digit())
}

/// Digits, a comma and digits: `1,5`.
pub(super) fn comma_number(t: &str) -> bool {
    t.split_once(',').is_some_and(|(w, f)| digits(w) && digits(f))
}

/// The milliseconds of a whole number of them that fits a Duration.
pub(super) fn whole_milliseconds(ms: Decimal) -> Option<i64> {
    if !ms.fract().is_zero() {
        return None;
    }
    i64::try_from(ms.mantissa() / 10i128.pow(ms.scale())).ok()
}

/// `7` and `1.5`.
fn unsigned(t: &str) -> bool {
    digits(t) || t.split_once('.').is_some_and(|(w, f)| digits(w) && digits(f))
}

/// A text of numbers: blanks around it, one leading `-` with or without a blank after it, numbers separated by blanks.
struct Numbers<'a> {
    negative: bool,
    blank_after_minus: bool,
    values: Vec<&'a str>,
    /// A `-` before a number that is not the first.
    second_sign: bool,
}

fn split(text: &str) -> Option<Numbers<'_>> {
    let body = text.trim_matches(' ');
    let signed = body.strip_prefix('-');
    let negative = signed.is_some();
    let body = signed.unwrap_or(body);
    let after = negative.then(|| body.strip_prefix(' ')).flatten();
    let values: Vec<&str> = after.unwrap_or(body).split(' ').filter(|w| !w.is_empty()).collect();
    let mut second_sign = false;
    for (i, word) in values.iter().enumerate() {
        let number = match word.strip_prefix('-') {
            Some(number) if i > 0 => {
                second_sign = true;
                number
            }
            _ => word,
        };
        if !unsigned(number) {
            return None;
        }
    }
    (!values.is_empty()).then_some(Numbers {
        negative,
        blank_after_minus: after.is_some(),
        values,
        second_sign,
    })
}

fn milliseconds(value: &str, rank: usize) -> Option<i64> {
    let ms = value
        .parse::<Decimal>()
        .ok()?
        .checked_mul(Decimal::from(MILLISECONDS[rank]))?;
    whole_milliseconds(ms)
}

fn duration_of(negative: bool, ms: i64) -> Parsed {
    Parsed::Value(Value::Duration(if negative { -ms } else { ms }))
}

/// Format numbers 0 and 1, for the texts the term reader does not answer: one signed number counts hours (`-1.5`,
/// `- 3`), two numbers count days and hours (`1 4`, `1.5 3`, `-1 4`), three and more are rejected, and so is a second
/// sign or a comma after the sign (`1 -1`, `-1,5`). `None`: not one of these.
pub(super) fn numbers(text: &str) -> Option<Parsed> {
    if text.trim_matches(' ').strip_prefix('-').is_some_and(comma_number) {
        return Some(Parsed::Rejected);
    }
    let n = split(text)?;
    match n.values.as_slice() {
        [hours] if n.negative && (n.blank_after_minus || !digits(hours)) => {
            Some(duration_of(true, milliseconds(hours, HOUR)?))
        }
        [_] => None,
        _ if n.second_sign => Some(Parsed::Rejected),
        // Hours of a day and more, and a fraction of them, were not measured.
        [days, hours] if digits(hours) && hours.parse::<u32>().is_ok_and(|h| h < 24) => {
            let total = milliseconds(days, DAY)?.checked_add(milliseconds(hours, HOUR)?)?;
            Some(duration_of(n.negative, total))
        }
        [_, _] => None,
        _ => Some(Parsed::Rejected),
    }
}

/// What format number 2 makes of a text.
pub(super) enum NumberTwo {
    Read(Parsed),
    /// A text of numbers in a form that was not measured: no other reader may answer it.
    Unmeasured,
    NotNumbers,
}

/// Format number 2, for a text of numbers: one number counts hours, also with blanks around it or after the `-`. Else
/// the text is pairs of a value and a unit code (the text `Format(Duration, 0, 2)` gives, and more): codes 0 and 1 day,
/// 2 and 3 hour, 4 and 5 minute, 6 and 7 second, 8 and 9 millisecond, whatever the value. The pairs come in any order.
/// A unit given twice, a second sign and a blank around the text are rejected, measured on an even count of numbers.
pub(super) fn number_two(text: &str) -> NumberTwo {
    if text.trim_matches(' ').is_empty() {
        return NumberTwo::Read(Parsed::Value(Value::Duration(0)));
    }
    let Some(n) = split(text) else {
        return NumberTwo::NotNumbers;
    };
    if let [hours] = n.values.as_slice() {
        return milliseconds(hours, HOUR)
            .map_or(NumberTwo::Unmeasured, |ms| NumberTwo::Read(duration_of(n.negative, ms)));
    }
    let Some((total, twice)) = pairs(&n.values) else {
        return NumberTwo::Unmeasured;
    };
    if !(twice || n.second_sign || text != text.trim_matches(' ')) {
        NumberTwo::Read(duration_of(n.negative, total))
    } else if n.values.len() % 2 == 0 {
        NumberTwo::Read(Parsed::Rejected)
    } else {
        NumberTwo::Unmeasured
    }
}

/// The milliseconds of pairs of a value and a unit code, and whether a unit comes twice; `None` for a form that was not
/// measured. A sign on a later number is not looked at.
fn pairs(values: &[&str]) -> Option<(i64, bool)> {
    let values: Vec<&str> = values.iter().map(|v| v.trim_start_matches('-')).collect();
    let mut seen = [false; 5];
    let mut twice = false;
    let mut total = 0i64;
    for pair in values.chunks(2) {
        let (value, rank) = match *pair {
            [value, code] => {
                let rank = match code.parse::<usize>() {
                    // 7 and 8 are measured only with the value `Format` writes them with.
                    Ok(7) if value == "1" => return None,
                    Ok(8) if value != "1" => return None,
                    Ok(code) if code < 10 && digits(pair[1]) && pair[1].len() == 1 => code / 2,
                    _ => return None,
                };
                (value, rank)
            }
            // A last value without a code after one pair of days counts hours (`1 0 2`).
            [value] if values.len() == 3 && seen[DAY] && digits(value) => (value, HOUR),
            _ => return None,
        };
        twice |= seen[rank];
        seen[rank] = true;
        // Only an hour value with a fraction was measured, and no value that reaches the next larger unit.
        if (value.len() > 1 && value.starts_with('0') && !value.starts_with("0.")) || (rank != HOUR && !digits(value)) {
            return None;
        }
        let ms = milliseconds(value, rank)?;
        if rank > DAY && ms >= MILLISECONDS[rank - 1] {
            return None;
        }
        total = total.checked_add(ms)?;
    }
    Some((total, twice))
}
