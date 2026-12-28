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
        Reading::Refused | Reading::DateError => Parsed::Rejected,
    };
    assume(Assumption::EvaluateTimeSeparatedForms);
    Some(parsed)
}

/// The clock part after a date in a DateTime text, read as a Time is. Some PM texts with an hour above 12 raise the date error
/// where every other refusal raises the type error (FMEvalTimeForms.al, corpus PR 2990).
pub(super) fn clock_after_date(clock: &str, number: i64) -> Result<Parsed, Signal> {
    let parsed = super::time_reading(clock, 0, number == 0)?;
    if number != 0 || !matches!(parsed, Parsed::Rejected) {
        return Ok(parsed);
    }
    let text = clock.trim_matches(' ');
    Ok(match read(text) {
        Some(Reading::DateError) => {
            assume(Assumption::EvaluateTimeSeparatedForms);
            Parsed::RejectedWith("The date is not valid.", "DateInvalid")
        }
        // A text the other readers reject by themselves (`:12:00. PM`, `-12:00. PM`) keeps their error.
        Some(_)
            if statement_error_unmeasured(text)
                && !matches!(super::time_reading(clock, 0, false), Ok(Parsed::Rejected)) =>
        {
            Parsed::RejectedStatementRefused(format!(
                "the error of the statement Evaluate of `{text}` after a date into a DateTime (not measured)"
            ))
        }
        _ => parsed,
    })
}

/// A separator before a spelled `PM` has the type error after a date in these forms only: one field (`13. PM`), `13:00:` and
/// `13.05.` with an hour above 12 (FMEvalTimeForms.al, corpus PR 2990). `12:00. PM` has the date error there, so every other
/// form refuses the statement; the form with a used result returns false.
fn statement_error_unmeasured(text: &str) -> bool {
    let (body, suffix) = suffix(text);
    if !suffix.is_some_and(|x| x.spelled_pm) || !body.ends_with(SEPARATORS) {
        return false;
    }
    let rest = body.trim_start_matches(SEPARATORS);
    let Some(last) = rest.chars().last() else {
        return false;
    };
    let before = &rest[..rest.len() - 1];
    let digits = |s: &str| s.len() <= 2 && s.bytes().all(|b| b.is_ascii_digit());
    let two_fields = |at: char| {
        before
            .split_once(at)
            .filter(|(h, m)| h.len() == 2 && m.len() == 2 && digits(h) && digits(m))
    };
    let measured = match last {
        '.' | ',' | ':' if digits(before) => true,
        ':' => two_fields(':').is_some(),
        '.' => two_fields('.').is_some_and(|(h, _)| h >= "13"),
        _ => false,
    };
    !measured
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
    /// Refused, and after a date the error is `The date is not valid.`.
    DateError,
}

const SEPARATORS: [char; 6] = ['.', '-', ',', ';', ':', ' '];

/// The AM or PM at the end of a text in any casing.
#[derive(Clone, Copy)]
struct Suffix {
    pm: bool,
    /// Written `PM`, not `P`: only that spelling raises the date error.
    spelled_pm: bool,
}

/// The suffix of `t`, and the text before it without its blanks.
fn suffix(t: &str) -> (&str, Option<Suffix>) {
    for (spelling, pm) in [("AM", false), ("PM", true), ("A", false), ("P", true)] {
        let n = t.len().checked_sub(spelling.len());
        if let Some(n) = n.filter(|n| t.as_bytes()[*n..].eq_ignore_ascii_case(spelling.as_bytes())) {
            let spelled_pm = pm && spelling.len() == 2;
            return (t[..n].trim_end_matches(' '), Some(Suffix { pm, spelled_pm }));
        }
    }
    (t, None)
}

/// Up to two digits from the start of `s`, and the rest.
fn field(s: &str) -> Option<(i64, &str)> {
    let n = s.bytes().take(2).take_while(u8::is_ascii_digit).count();
    Some((s[..n].parse().ok()?, &s[n..]))
}

/// The separators at the start of `s`: none, one, or one of the measured doubles `..`, two blanks and `. `, and the rest.
fn separators(s: &str) -> (&str, &str) {
    if ["..", "  ", ". "].iter().any(|double| s.starts_with(double)) {
        return s.split_at(2);
    }
    s.split_at(usize::from(s.starts_with(SEPARATORS)))
}

/// The fields of a clock text without its AM or PM.
struct Clock {
    hms: [i64; 3],
    milliseconds: i64,
    /// The boundaries are of a form whose PM with an hour above 12 raises the date error after a date: `:` at each, or each
    /// one of `.`, `,`, a blank or a measured double; a fraction only as `.ddd` behind colons.
    dated: bool,
}

/// `Err` for a text the reader rejects, `None` for one it does not measure.
fn fields(body: &str) -> Option<Result<Clock, ()>> {
    let (h, mut rest) = field(body)?;
    let mut hms = [h, 0, 0];
    let (mut count, mut colons, mut plain) = (1, true, true);
    let mut milliseconds = 0;
    while count < 3 && !rest.is_empty() {
        // `12.` and `12.34.`: separators after the time.
        if rest.trim_start_matches(SEPARATORS).is_empty() {
            return Some(Err(()));
        }
        let (boundary, after) = separators(rest);
        colons &= boundary == ":";
        plain &= [".", ",", " ", "..", "  ", ". "].contains(&boundary);
        (hms[count], rest) = field(after)?;
        count += 1;
    }
    let mut dated = colons || plain;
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
        dated = colons && n == 3 && rest.starts_with('.');
    }
    if !in_range(hms[0], hms[1], hms[2]) {
        return Some(Err(()));
    }
    Some(Ok(Clock {
        hms,
        milliseconds,
        dated,
    }))
}

fn read(t: &str) -> Option<Reading> {
    let (body, suffix) = suffix(t);
    let digits = |s: &str| s.bytes().all(|b| b.is_ascii_digit());
    // `PM 9.05` and `PM 13`: the designator before the time.
    if let Some(after) = t.get(..3).filter(|p| p.eq_ignore_ascii_case("PM ")).map(|_| &t[3..]) {
        let measured = read(after).is_some() || (after.len() <= 2 && digits(after));
        return measured.then_some(Reading::Refused);
    }
    let bare = !body.contains(SEPARATORS);
    // Bare digits without AM or PM are `time`'s own.
    if bare && suffix.is_none() {
        return None;
    }
    // Separators before the time: `.34`, `.13 PM`.
    let rest = body.trim_start_matches(SEPARATORS);
    let leading = &body[..body.len() - rest.len()];
    if !leading.is_empty() && suffix.is_none() && rest.len() > 2 && digits(rest) {
        return None;
    }
    let Ok(clock) = fields(rest)? else {
        return Some(Reading::Refused);
    };
    let [h, m, s] = clock.hms;
    let date_error = |from: i64| suffix.is_some_and(|x| x.spelled_pm) && h >= from && clock.dated;
    if !leading.is_empty() {
        let dated = leading.starts_with(['.', ',']) && leading.chars().all(|c| ['.', ',', ' '].contains(&c));
        return Some(if dated && date_error(12) {
            Reading::DateError
        } else {
            Reading::Refused
        });
    }
    let Some(Suffix { pm, .. }) = suffix else {
        return Some(Reading::Time(h, m, s, clock.milliseconds));
    };
    if h > 12 {
        return Some(if date_error(13) {
            Reading::DateError
        } else {
            Reading::Refused
        });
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
    use super::{Parsed, clock_after_date};

    fn plain_type_error(clock: &str) -> bool {
        matches!(clock_after_date(clock, 0), Ok(Parsed::Rejected))
    }

    /// The reader of the other forms rejects these itself, so they keep its error.
    #[test]
    fn a_text_the_other_readers_reject_keeps_the_type_error() {
        for clock in [":12:00. PM", "-12:00. PM", "-13:00: PM"] {
            assert!(plain_type_error(clock), "{clock}");
        }
    }

    #[test]
    fn a_point_after_the_minutes_has_the_type_error_only_where_measured() {
        for clock in [
            "13. PM",
            "12, PM",
            "12: PM",
            ".13. PM",
            "13:00: PM",
            "13.05. PM",
            "14:60 PM",
        ] {
            assert!(plain_type_error(clock), "{clock}");
        }
        for clock in ["12:00. PM", "13:00. PM", "12.00. PM"] {
            assert!(!plain_type_error(clock), "{clock}");
        }
    }
}
