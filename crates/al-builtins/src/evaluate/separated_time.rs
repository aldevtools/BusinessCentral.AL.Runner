//! `Evaluate` into a Time with format number 0, the texts that `time` does not read itself: hours, minutes and seconds of up
//! to two digits each with `. - , ; :`, a blank or nothing between them (`12.34`, `012.34`, `12.345`), and the refusals
//! `12.`, `12.34.` and `.34`. All of it runs through the assumption `evaluate-time-separated-forms`
//! (datatypes/system/evaluate/FMEvalTimeDotted.al, corpus PR 2963).

use super::Parsed;
use crate::assumptions::{Assumption, assume};
use crate::value::Value;

/// The reading of `t` (outer blanks dropped), or `None` for a text the cells do not measure.
pub(super) fn separated_time(t: &str) -> Option<Parsed> {
    let parsed = refused_dot_form(t).or_else(|| read(t))?;
    assume(Assumption::EvaluateTimeSeparatedForms);
    Some(parsed)
}

/// Whether hours, minutes and seconds are a time of day.
pub(super) fn in_range(h: i64, m: i64, s: i64) -> bool {
    h < 24 && m < 60 && s < 60
}

/// The reading of a time of day, as `Value::Time` holds it (milliseconds since midnight, plus one).
pub(super) fn time_of_day(h: i64, m: i64, s: i64, milliseconds: i64) -> Parsed {
    Parsed::Value(Value::Time(((h * 60 + m) * 60 + s) * 1000 + milliseconds + 1))
}

/// One or two digits.
fn part(s: &str) -> bool {
    matches!(s.len(), 1 | 2) && s.bytes().all(|b| b.is_ascii_digit())
}

/// A point with nothing before it or after it: `.34`, `12.`, `12.34.`.
fn refused_dot_form(t: &str) -> Option<Parsed> {
    let leading = t.strip_prefix('.').is_some_and(part);
    let trailing = t
        .strip_suffix('.')
        .is_some_and(|b| part(b) || b.split_once('.').is_some_and(|(h, m)| part(h) && part(m)));
    (leading || trailing).then_some(Parsed::Rejected)
}

/// Up to two digits from the start of `s`, and the rest.
fn number(s: &str) -> Option<(i64, &str)> {
    let n = s.bytes().take(2).take_while(u8::is_ascii_digit).count();
    Some((s[..n].parse().ok()?, &s[n..]))
}

/// The separator at the start of `s`, if there is one, and the rest.
fn separator(s: &str) -> (Option<char>, &str) {
    match s.chars().next() {
        Some(c @ ('.' | '-' | ',' | ';' | ':' | ' ')) => (Some(c), &s[1..]),
        _ => (None, s),
    }
}

fn read(t: &str) -> Option<Parsed> {
    let (body, pm) = match t.strip_suffix(" PM") {
        Some(b) => (b, true),
        None => (t, false),
    };
    let (mut h, rest) = number(body)?;
    let (first, rest) = separator(rest);
    let (m, rest) = number(rest)?;
    let (mut s, mut milliseconds) = (0, 0);
    if rest.is_empty() {
        // Two parts need a separator: `1234` is `time`'s own, `123` is not measured.
        let separator = first?;
        if pm {
            // `12.34 PM`: AM or PM is measured after a point only.
            if separator != '.' || !(1..=12).contains(&h) || m >= 60 {
                return None;
            }
            h = h % 12 + 12;
        } else if !in_range(h, m, 0) {
            // `24.00` and `12.60` are refused; other separators are not measured out of range.
            return (separator == '.').then_some(Parsed::Rejected);
        }
    } else {
        let (second, rest) = separator(rest);
        let (seconds, rest) = number(rest)?;
        s = seconds;
        // The measured pairs: `12.34.56`, `12:34.56`, `012.34` and `12.345`.
        let pair = (first, second);
        if pm || !matches!(pair, (Some('.' | ':') | None, Some('.')) | (Some('.'), None)) {
            return None;
        }
        if !rest.is_empty() {
            // `12.34.56.789`: milliseconds, three digits after points.
            let digits = rest.strip_prefix('.').filter(|d| d.len() == 3)?;
            if pair != (Some('.'), Some('.')) || !digits.bytes().all(|b| b.is_ascii_digit()) {
                return None;
            }
            milliseconds = digits.parse().ok()?;
        }
        if !in_range(h, m, s) {
            return None;
        }
    }
    Some(time_of_day(h, m, s, milliseconds))
}
