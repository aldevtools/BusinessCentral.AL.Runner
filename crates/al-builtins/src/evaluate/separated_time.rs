//! The clock texts that `time` does not read itself, in a Time and in the clock part after a date of a DateTime text, format
//! number 0: fields of up to two digits, a field ending after its second digit or at one of `. - , ; :` or a blank, then a
//! fraction of up to three digits, then an optional AM, PM, A or P. All of it runs through the assumption
//! `evaluate-time-separated-forms` (datatypes/system/evaluate/FMEvalTimeForms.al, corpus PR 2990; FMEvalTimeDotted.al,
//! corpus PR 2963).

use super::Parsed;
use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::value::Value;

/// The reading of `t` (outer blanks dropped), or `None` for a text the cells do not measure.
pub(super) fn separated_time(t: &str) -> Option<Parsed> {
    let parsed = match read(t)? {
        Reading::Time(h, m, s, f) => time_of_day(h, m, s, f),
        Reading::Refused | Reading::PmHourAbove12 => Parsed::Rejected,
    };
    assume(Assumption::EvaluateTimeSeparatedForms);
    Some(parsed)
}

/// The clock part after a date in a DateTime text, read as a Time is. PM with an hour from 13 raises the date error where every
/// other refusal raises the type error (FMEvalTimeForms.al, corpus PR 2990).
pub(super) fn clock_after_date(clock: &str, number: i64) -> Result<Parsed, Signal> {
    let parsed = super::time_reading(clock, 0, number == 0)?;
    if number == 0
        && matches!(parsed, Parsed::Rejected)
        && matches!(read(clock.trim_matches(' ')), Some(Reading::PmHourAbove12))
    {
        assume(Assumption::EvaluateTimeSeparatedForms);
        return Ok(Parsed::RejectedWith("The date is not valid.", "DateInvalid"));
    }
    Ok(parsed)
}

/// Whether `clock` is a time of day here, so that the colons of `12:34:56:789` do not reject it in a DateTime text.
pub(super) fn is_time(clock: &str) -> bool {
    matches!(read(clock.trim_matches(' ')), Some(Reading::Time(..)))
}

/// Whether hours, minutes and seconds are a time of day.
pub(super) fn in_range(h: i64, m: i64, s: i64) -> bool {
    h < 24 && m < 60 && s < 60
}

/// The reading of a time of day, as `Value::Time` holds it (milliseconds since midnight, plus one).
pub(super) fn time_of_day(h: i64, m: i64, s: i64, milliseconds: i64) -> Parsed {
    Parsed::Value(Value::Time(((h * 60 + m) * 60 + s) * 1000 + milliseconds + 1))
}

enum Reading {
    /// Hours (0 to 23), minutes, seconds and milliseconds.
    Time(i64, i64, i64, i64),
    Refused,
    /// Refused, and PM stands after an hour from 13 to 23.
    PmHourAbove12,
}

const SEPARATORS: [char; 6] = ['.', '-', ',', ';', ':', ' '];

/// The AM or PM at the end of `t` in any casing, as "is PM", and the text before it without its blanks.
fn suffix(t: &str) -> (&str, Option<bool>) {
    for (spelling, pm) in [("AM", false), ("PM", true), ("A", false), ("P", true)] {
        let n = t.len().checked_sub(spelling.len());
        if let Some(n) = n.filter(|n| t.as_bytes()[*n..].eq_ignore_ascii_case(spelling.as_bytes())) {
            return (t[..n].trim_end_matches(' '), Some(pm));
        }
    }
    (t, None)
}

/// Up to two digits from the start of `s`, and the rest.
fn field(s: &str) -> Option<(i64, &str)> {
    let n = s.bytes().take(2).take_while(u8::is_ascii_digit).count();
    Some((s[..n].parse().ok()?, &s[n..]))
}

/// The separators at the start of `s`: none, one, or one of the measured doubles `..`, two blanks and `. `.
fn separators(s: &str) -> (usize, &str) {
    if ["..", "  ", ". "].iter().any(|double| s.starts_with(double)) {
        return (2, &s[2..]);
    }
    match s.strip_prefix(SEPARATORS) {
        Some(rest) => (1, rest),
        None => (0, s),
    }
}

fn read(t: &str) -> Option<Reading> {
    let (body, pm) = suffix(t);
    // `PM 9.05`: the designator before the time.
    if let Some(after) = t.get(..3).filter(|p| p.eq_ignore_ascii_case("PM ")).map(|_| &t[3..]) {
        return read(after).map(|_| Reading::Refused);
    }
    // Bare digits are `time`'s own; with AM or PM after them, up to three are measured (`9 PM`, `905 PM`).
    if !body.contains(SEPARATORS) && (pm.is_none() || body.len() > 3) {
        return None;
    }
    // A separator before the time: `.34`.
    if let Some(rest) = body.strip_prefix(SEPARATORS) {
        return field(rest)
            .filter(|(_, left)| left.is_empty())
            .map(|_| Reading::Refused);
    }
    let (h, mut rest) = field(body)?;
    let mut parts = [h, 0, 0];
    let mut count = 1;
    while count < 3 && !rest.is_empty() {
        let (skipped, after) = separators(rest);
        if after.is_empty() {
            // `12.` and `12.34.`: a separator after the time.
            return (skipped == 1).then_some(Reading::Refused);
        }
        (parts[count], rest) = field(after)?;
        count += 1;
    }
    let mut milliseconds = 0;
    if !rest.is_empty() {
        let digits = rest.strip_prefix(SEPARATORS).unwrap_or(rest);
        let n = digits.bytes().take_while(u8::is_ascii_digit).count();
        let (fraction, left) = digits.split_at(n);
        // More than three digits of a fraction, or anything after it: `9.5.6.7890`, `1234567.8`.
        if n > 3 || (n > 0 && left.starts_with(SEPARATORS)) {
            return Some(Reading::Refused);
        }
        if n == 0 || !left.is_empty() {
            return None;
        }
        milliseconds = fraction.parse::<i64>().ok()? * 10_i64.pow(3 - n as u32);
    }
    let [mut h, m, s] = parts;
    if !in_range(h, m, s) {
        return Some(Reading::Refused);
    }
    if let Some(pm) = pm {
        if h > 12 {
            return Some(if pm && count > 1 {
                Reading::PmHourAbove12
            } else {
                Reading::Refused
            });
        }
        h = h % 12 + if pm { 12 } else { 0 };
    }
    Some(Reading::Time(h, m, s, milliseconds))
}
