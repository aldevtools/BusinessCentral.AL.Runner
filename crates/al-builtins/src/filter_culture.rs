//! The de-DE filter cells (ADR-012 amendment 2026-12-08; measured 2026-12-09, assumptions
//! `session-culture-de-filter-texts` and `session-culture-de-datetime-filters`): whether the session is de-DE, whether a
//! filter text is a view text, and the de-DE DateTime filter forms.
//!
//! Entry points: `de_culture`, `view_text`, `de_date_day`, `de_datetime_filter_text`.

use crate::filter::DATE_CONTEXT;
use crate::value::Value;

/// Whether the filter context is a de-DE session.
pub(crate) fn de_culture() -> bool {
    DATE_CONTEXT
        .with(std::cell::Cell::get)
        .is_some_and(|c| c.culture == Some("de-DE"))
}

/// Whether the text a filter reads is a view text (`SetView`), whose Decimal values are the invariant point text.
pub(crate) fn view_text() -> bool {
    DATE_CONTEXT.with(std::cell::Cell::get).is_some_and(|c| c.view_text)
}

/// The digits-only number a filter part names. `None` for an empty part, a sign or any other character.
fn digits(s: &str) -> Option<i64> {
    (!s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()))
        .then(|| s.parse().ok())
        .flatten()
}

/// A two-digit clock part: the measured clock cells carry `HH:MM` and `HH:MM:SS` with two digits each.
fn two_digits(s: &str) -> Option<i64> {
    (s.len() == 2 && s.bytes().all(|b| b.is_ascii_digit()))
        .then(|| s.parse().ok())
        .flatten()
}

/// Whether `c` is a clock of the measured shape (`HH:MM` or `HH:MM:SS`, two digits each), ignoring the component
/// ranges: an invalid date followed by this shape keeps the measured date error, followed by any other text is a
/// grammar error.
pub(crate) fn clock_shape(c: &str) -> bool {
    match c.split(':').collect::<Vec<&str>>().as_slice() {
        [h, m] => two_digits(h).is_some() && two_digits(m).is_some(),
        [h, m, s] => two_digits(h).is_some() && two_digits(m).is_some() && two_digits(s).is_some(),
        _ => false,
    }
}

/// Whether a de-DE dotted `DD.MM.YYYY` text has a month 1 to 12, a year 1000 to 9999 and a day 1 to 31 that the month
/// lacks (31 February, 29 February in a common year, 31 April): the measured invalid-date error shape. A text outside
/// the calendar ranges (month 00 or 13, day 00 or 32, a year below 1000) is not this shape.
pub(crate) fn de_date_invalid_calendar(t: &str) -> bool {
    let p: Vec<&str> = t.split('.').collect();
    let Ok([d, m, y]) = <[&str; 3]>::try_from(p) else {
        return false;
    };
    if d.len() != 2 || m.len() != 2 || y.len() != 4 {
        return false;
    }
    let (Some(d), Some(m), Some(y)) = (digits(d), digits(m), digits(y)) else {
        return false;
    };
    if !(1..=12).contains(&m) || !(1000..=9999).contains(&y) || !(1..=31).contains(&d) {
        return false;
    }
    d > i64::from(crate::datefns::days_in_month(y as i32, m as u32))
}

/// The day a de-DE DateTime filter text names: `DD.MM.YYYY` (measured 2026-12-09). `None` for any other text, and for
/// a day the month does not have (31 February, 29 February in a common year).
pub(crate) fn de_date_day(t: &str) -> Option<i32> {
    let p: Vec<&str> = t.split('.').collect();
    let [d, m, y]: [&str; 3] = p.try_into().ok()?;
    if d.len() != 2 || m.len() != 2 || y.len() != 4 {
        return None;
    }
    let (d, m, y) = (digits(d)?, digits(m)?, digits(y)?);
    if !(1..=12).contains(&m) || !(1000..=9999).contains(&y) {
        return None;
    }
    let (d, m, y) = (u32::try_from(d).ok()?, m as u32, y as i32);
    if d < 1 || d > crate::datefns::days_in_month(y, m) {
        return None;
    }
    Some(crate::format::day_from_civil(y, m, d))
}

/// A de-DE DateTime filter text with a clock: `DD.MM.YYYY HH:MM` or `DD.MM.YYYY HH:MM:SS` (measured 2026-12-09). Every
/// clock part is two digits (the measured widths); a sign, a one-digit part or any other shape is no such text.
pub(crate) fn de_datetime_filter_text(t: &str) -> Option<Value> {
    let (date, clock) = t.split_once(' ')?;
    let day = de_date_day(date)?;
    let (h, m, s) = match clock.split(':').collect::<Vec<&str>>().as_slice() {
        [h, m] => (two_digits(h)?, two_digits(m)?, 0),
        [h, m, s] => (two_digits(h)?, two_digits(m)?, two_digits(s)?),
        _ => return None,
    };
    if h >= 24 || m >= 60 || s >= 60 {
        return None;
    }
    Some(Value::DateTime(
        (i64::from(day) - 1) * 86_400_000 + (h * 3600 + m * 60 + s) * 1000 + 1,
    ))
}

#[cfg(test)]
mod tests {
    use super::{de_date_invalid_calendar, de_datetime_filter_text};
    use crate::filter::{DATE_CONTEXT, DateFilterContext, datetime_filter_day};

    /// The de-DE DateTime filter forms of 2026-12-09: a date alone, a date with a clock and a date range; every other
    /// text form is no de-DE DateTime text.
    #[test]
    fn de_de_datetime_filter_forms() {
        let ctx = DateFilterContext {
            language: 1031,
            culture: Some("de-DE"),
            ..Default::default()
        };
        let old = DATE_CONTEXT.with(|c| c.replace(Some(ctx)));
        assert!(datetime_filter_day("01.04.2026").is_some());
        assert!(de_datetime_filter_text("01.04.2026 12:00").is_some());
        assert!(de_datetime_filter_text("01.04.2026 12:00:00").is_some());
        assert!(de_datetime_filter_text("01.04.2026 24:00").is_none());
        assert!(datetime_filter_day("01.04.26").is_none());
        assert!(de_datetime_filter_text("04/01/2026 12:00").is_none());
        assert!(de_datetime_filter_text("01.04.2026").is_none());
        // A day the month does not have is no day; a leap day in a leap year is.
        assert!(de_date_invalid_calendar("31.02.2026"));
        assert!(de_date_invalid_calendar("31.04.2026"));
        assert!(de_date_invalid_calendar("29.02.2025"));
        assert!(!de_date_invalid_calendar("29.02.2024"));
        for text in [
            "32.01.2026",
            "00.01.2026",
            "01.13.2026",
            "01.00.2026",
            "01.01.0999",
            "aa.bb.cc",
        ] {
            assert!(!de_date_invalid_calendar(text), "{text}");
        }
        assert!(datetime_filter_day("31.02.2026").is_none());
        assert!(de_datetime_filter_text("31.02.2026 12:00").is_none());
        assert!(datetime_filter_day("29.02.2026").is_none());
        assert!(de_datetime_filter_text("29.02.2026 12:00").is_none());
        assert!(datetime_filter_day("29.02.2024").is_some());
        assert!(de_datetime_filter_text("29.02.2024 12:00").is_some());
        assert!(datetime_filter_day("28.02.2026").is_some());
        // A clock part is digits only, two digits wide (the measured widths); a sign, a one-digit part or extra text
        // is no clock.
        assert!(de_datetime_filter_text("01.04.2026 -1:00").is_none());
        assert!(de_datetime_filter_text("01.04.2026 +5:00").is_none());
        assert!(de_datetime_filter_text("01.04.2026 12:+5").is_none());
        assert!(de_datetime_filter_text("01.04.2026 1:2:3").is_none());
        assert!(de_datetime_filter_text("01.04.2026 12:0").is_none());
        DATE_CONTEXT.with(|c| c.set(old));
    }

    /// A de-DE Date filter reads a dotted date day first (measured 2026-12-09: `SetFilter('01.04.2026')` is 1 April;
    /// `04.04.2024` hides the order). A two-digit year and a closing date in dotted form are not measured and refuse.
    #[test]
    fn a_de_de_dotted_date_filter_reads_day_first() {
        use crate::value::{RtType, Value};
        let ctx = DateFilterContext {
            language: 1031,
            culture: Some("de-DE"),
            ..Default::default()
        };
        let old = DATE_CONTEXT.with(|c| c.replace(Some(ctx)));
        let april = Value::Date(crate::format::day_from_civil(2024, 4, 1), false);
        let january = Value::Date(crate::format::day_from_civil(2024, 1, 4), false);
        let f = crate::filter::parse_filter("01.04.2024", &[], &RtType::Date).expect("a de-DE dotted date");
        assert!(f.matches_checked(&april) && !f.matches_checked(&january));
        crate::filter::parse_filter("01.04.2024..02.04.2024", &[], &RtType::Date).expect("a de-DE dotted range");
        assert!(crate::filter::parse_filter("01.04.24", &[], &RtType::Date).is_err());
        assert!(crate::filter::parse_filter("C01.04.2024", &[], &RtType::Date).is_err());
        DATE_CONTEXT.with(|c| c.set(old));
    }

    /// The measured malformed-Decimal error is served only for `1,5.5`; another digit-run width refuses with
    /// the ordinary filter parse error.
    #[test]
    fn a_de_de_decimal_filter_reads_the_malformed_text_only_for_one_cell() {
        use crate::filter::{NOT_EVALUATED, parse_filter};
        use crate::value::RtType;
        let ctx = DateFilterContext {
            language: 1031,
            culture: Some("de-DE"),
            ..Default::default()
        };
        let old = DATE_CONTEXT.with(|c| c.replace(Some(ctx)));
        let e = parse_filter("1,5.5", &[], &RtType::Decimal).expect_err("1,5.5 is the measured error");
        assert!(e.starts_with(NOT_EVALUATED), "{e}");
        for text in ["1,55.5", "1,55555.5", "12,5.5", "12345,5.5", "1,5.55", "1,5.55555"] {
            let e = parse_filter(text, &[], &RtType::Decimal).expect_err(text);
            assert!(!e.starts_with(NOT_EVALUATED), "{text}: {e}");
        }
        DATE_CONTEXT.with(|c| c.set(old));
    }
}
