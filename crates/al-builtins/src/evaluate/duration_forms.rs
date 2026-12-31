//! The Duration texts of numbers alone and of `value unit` pairs, as `Evaluate` reads them in an en-US session
//! (assumption `evaluate-format-one-two`, corpus PR 3064). Entry points: `numbers` (format numbers 0 and 1) and
//! `number_two` (format number 2). What a text outside the measured forms reads is left to `duration`.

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
    if !ms.fract().is_zero() {
        return None;
    }
    i64::try_from(ms.mantissa() / 10i128.pow(ms.scale())).ok()
}

fn duration_of(negative: bool, ms: i64) -> Parsed {
    Parsed::Value(Value::Duration(if negative { -ms } else { ms }))
}

/// Format numbers 0 and 1, for the texts the term reader does not answer: one signed number counts hours (`-1.5`,
/// `- 3`), two numbers count days and hours (`1 4`, `1.5 3`, `-1 4`), three and more are rejected, and so is a second
/// sign or a comma after the sign (`1 -1`, `-1,5`). `None`: not one of these.
pub(super) fn numbers(text: &str) -> Option<Parsed> {
    let comma = text.trim_matches(' ').strip_prefix('-').and_then(|t| t.split_once(','));
    if comma.is_some_and(|(w, f)| digits(w) && digits(f)) {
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

/// Format number 2, for a text of numbers: one number counts hours, also with blanks around it or after the `-`. Else
/// the text is pairs of a value and a unit code (the text `Format(Duration, 0, 2)` gives, and more): codes 0 and 1 day,
/// 2 and 3 hour, 4 and 5 minute, 6 and 7 second, 8 and 9 millisecond, whatever the value. The pairs come in any order,
/// a unit given twice is rejected, and a blank around the text is rejected. `None`: not a text of numbers, or a form
/// that was not measured.
pub(super) fn number_two(text: &str) -> Option<Parsed> {
    if text.trim_matches(' ').is_empty() {
        return Some(Parsed::Value(Value::Duration(0)));
    }
    let n = split(text)?;
    if let [hours] = n.values.as_slice() {
        return Some(duration_of(n.negative, milliseconds(hours, HOUR)?));
    }
    if text != text.trim_matches(' ') || n.second_sign {
        return Some(Parsed::Rejected);
    }
    let mut seen = [false; 5];
    let mut total = 0i64;
    for pair in n.values.chunks(2) {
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
            [value] if n.values.len() == 3 && seen[DAY] && digits(value) => (value, HOUR),
            _ => return None,
        };
        if seen[rank] {
            return Some(Parsed::Rejected);
        }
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
    Some(duration_of(n.negative, total))
}
