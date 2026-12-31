//! The clock texts that `time` does not read itself, in a Time and in the clock part after a date of a DateTime text, format
//! number 0: fields of up to two digits, a field ending after its second digit or at one of `. - , ; :` or a blank, then a
//! fraction of up to three digits, then an optional AM, PM, A or P. All of it runs through the assumption
//! `evaluate-time-separated-forms` (datatypes/system/evaluate/FMEvalTimeForms.al, corpus PR 2990; FMEvalTimeDotted.al,
//! corpus PR 2963). Which error the statement form raises for a rejected text after a date is `after_date`'s list.

mod after_date;

use super::Parsed;
use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::value::Value;
use after_date::StatementError;

/// The reading of `t` (outer blanks dropped), or `None` for a text the cells do not measure.
pub(super) fn separated_time(t: &str) -> Option<Parsed> {
    let parsed = match read(t)? {
        Reading::Time(h, m, s, f) => time_of_day(h, m, s, f),
        Reading::Refused => Parsed::Rejected,
    };
    assume(Assumption::EvaluateTimeSeparatedForms);
    Some(parsed)
}

/// The clock part after a date in a DateTime text, read as a Time is. A rejected text of this reader has the date error or
/// the type error in the statement form as measured, and refuses that form otherwise; with a used result it returns false.
pub(super) fn clock_after_date(clock: &str, number: i64) -> Result<Parsed, Signal> {
    let parsed = super::time_reading(clock, 0, number == 0)?;
    let text = clock.trim_matches(' ');
    if number != 0 || !matches!(parsed, Parsed::Rejected) || !matches!(read(text), Some(Reading::Refused)) {
        return Ok(parsed);
    }
    Ok(match after_date::statement_error(text) {
        Some(StatementError::DateInvalid) => {
            assume(Assumption::EvaluateTimeSeparatedForms);
            Parsed::RejectedWith("The date is not valid.", "DateInvalid")
        }
        Some(StatementError::Type) => parsed,
        // A text the other readers reject by themselves (`:12:00. PM`, `-12:00. PM`) keeps their error.
        None if matches!(super::time_reading(clock, 0, false), Ok(Parsed::Rejected)) => parsed,
        None => Parsed::RejectedStatementRefused(format!(
            "the error of the statement Evaluate of `{text}` after a date into a DateTime (not measured)"
        )),
    })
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
}

const SEPARATORS: [char; 6] = ['.', '-', ',', ';', ':', ' '];

/// The measured spellings of AM and PM: FMEvalTimeForms.al (corpus PR 2990), and lower case `a` and `p` in
/// EvaluateMixedTime.al of the corpus. `Am`, `aM` and `pM` have no cell.
const MEASURED_SPELLINGS: [&str; 9] = ["AM", "am", "PM", "pm", "Pm", "A", "a", "P", "p"];

/// Whether the AM or PM at the end of a text, in any casing, is a PM one, and the text before it without its blanks.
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

/// `s` without the separator at its start: none, one, or one of the measured doubles `..`, two blanks and `. `.
fn after_separator(s: &str) -> &str {
    if ["..", "  ", ". "].iter().any(|double| s.starts_with(double)) {
        return &s[2..];
    }
    &s[usize::from(s.starts_with(SEPARATORS))..]
}

/// The fields of a clock text without its AM or PM.
struct Clock {
    hms: [i64; 3],
    milliseconds: i64,
}

/// `Err` for a text the reader rejects, `None` for one it does not measure.
fn fields(body: &str) -> Option<Result<Clock, ()>> {
    let (h, mut rest) = field(body)?;
    let mut hms = [h, 0, 0];
    let mut count = 1;
    let mut milliseconds = 0;
    while count < 3 && !rest.is_empty() {
        // `12.` and `12.34.`: separators after the time.
        if rest.trim_start_matches(SEPARATORS).is_empty() {
            return Some(Err(()));
        }
        (hms[count], rest) = field(after_separator(rest))?;
        count += 1;
    }
    if !rest.is_empty() {
        if rest.trim_start_matches(SEPARATORS).is_empty() {
            return Some(Err(()));
        }
        let digits = rest.strip_prefix(SEPARATORS).unwrap_or(rest);
        let n = digits.bytes().take_while(u8::is_ascii_digit).count();
        let (fraction, left) = digits.split_at(n);
        // More than three digits of a fraction, or anything after it: `9.5.6.7890`, `1234567.8`.
        if n > 3 || (n > 0 && left.starts_with(SEPARATORS)) {
            return Some(Err(()));
        }
        if n == 0 || !left.is_empty() {
            return None;
        }
        milliseconds = fraction.parse::<i64>().ok()? * 10_i64.pow(3 - n as u32);
    }
    if !in_range(hms[0], hms[1], hms[2]) {
        return Some(Err(()));
    }
    Some(Ok(Clock { hms, milliseconds }))
}

fn read(t: &str) -> Option<Reading> {
    let (body, suffix) = suffix(t);
    let digits = |s: &str| s.bytes().all(|b| b.is_ascii_digit());
    // The date shape `2099-12-19` is `time`'s own: it reads it with values inside the clock and refuses the rest.
    if body.len() == 10 && body.as_bytes()[4] == b'-' && body.as_bytes()[7] == b'-' {
        return None;
    }
    if suffix.is_some() && !MEASURED_SPELLINGS.contains(&t[body.len()..].trim_start_matches(' ')) {
        return None;
    }
    // `PM 9.05` and `PM 13`: the designator before the time.
    if let Some(after) = t.strip_prefix("PM ") {
        let measured = read(after).is_some() || (after.len() <= 2 && digits(after));
        return measured.then_some(Reading::Refused);
    }
    let bare = !body.contains(SEPARATORS);
    // Bare digits without AM or PM are `time`'s own.
    if bare && suffix.is_none() {
        return None;
    }
    // Separators before the time: `.34`, `.13 PM`. With a `-` among them BC can read a value (`.-12 PM`): not this reader's.
    let rest = body.trim_start_matches(SEPARATORS);
    let leading = &body[..body.len() - rest.len()];
    if leading.contains('-') || (!leading.is_empty() && suffix.is_none() && rest.len() > 2 && digits(rest)) {
        return None;
    }
    let Ok(clock) = fields(rest)? else {
        return Some(Reading::Refused);
    };
    let [h, m, s] = clock.hms;
    if !leading.is_empty() {
        return Some(Reading::Refused);
    }
    let Some(pm) = suffix else {
        return Some(Reading::Time(h, m, s, clock.milliseconds));
    };
    if h > 12 {
        return Some(Reading::Refused);
    }
    // Bare digits with an hour up to 12: five and more than six are not measured.
    if bare && (body.len() == 5 || body.len() > 6) {
        return None;
    }
    Some(Reading::Time(
        h % 12 + if pm { 12 } else { 0 },
        m,
        s,
        clock.milliseconds,
    ))
}

#[cfg(test)]
mod tests {
    use super::after_date::{DATE_INVALID, TYPE_ERROR};
    use super::{Parsed, clock_after_date};

    fn answer(clock: &str) -> &'static str {
        match clock_after_date(clock, 0) {
            Ok(Parsed::Rejected) => "type",
            Ok(Parsed::RejectedWith(..)) => "date",
            Ok(Parsed::RejectedStatementRefused(_)) => "refused",
            _ => "other",
        }
    }

    #[test]
    fn every_listed_text_has_the_listed_error() {
        for (texts, listed) in [(DATE_INVALID, "date"), (TYPE_ERROR, "type")] {
            let wrong: Vec<&str> = texts.split('|').filter(|clock| answer(clock) != listed).collect();
            assert!(wrong.is_empty(), "{listed}: {wrong:?}");
        }
    }

    #[test]
    fn a_text_of_a_listed_shape_has_its_error_and_any_other_refuses_the_statement() {
        for (clock, error) in [
            ("14:30. PM", "date"),
            ("14:30: PM", "type"),
            // Another casing and another hour of the same range keep the shape's error.
            ("18:30. pM", "other"),
            ("18:30. Pm", "date"),
            ("00:30: pm", "type"),
            (".13:00:00: PM", "refused"),
            ("12:00?. PM", "other"),
            ("12.34.56.. PM", "refused"),
            // Spellings without a cell: not this reader's, so the other readers refuse them.
            ("13 pM", "other"),
            ("12:00. Am", "other"),
            ("pm 13:00", "other"),
        ] {
            assert_eq!(answer(clock), error, "{clock}");
        }
    }

    /// The reader of the other forms rejects these itself, so they keep its error.
    #[test]
    fn a_text_the_other_readers_reject_keeps_the_type_error() {
        for clock in [":12:00. PM", "-12:00. PM", "-13:00: PM"] {
            assert_eq!(answer(clock), "type", "{clock}");
        }
    }
}
