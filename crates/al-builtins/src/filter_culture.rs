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

/// The day a de-DE DateTime filter text names: `DD.MM.YYYY` (measured 2026-12-09). `None` for any other text.
pub(crate) fn de_date_day(t: &str) -> Option<i32> {
    let p: Vec<&str> = t.split('.').collect();
    let [d, m, y]: [&str; 3] = p.try_into().ok()?;
    let num = |s: &str| s.parse::<i32>().ok().filter(|_| s.bytes().all(|b| b.is_ascii_digit()));
    if d.len() != 2 || m.len() != 2 || y.len() != 4 {
        return None;
    }
    let (d, m, y) = (num(d)?, num(m)?, num(y)?);
    if !(1..=31).contains(&d) || !(1..=12).contains(&m) || !(1000..=9999).contains(&y) {
        return None;
    }
    Some(crate::format::day_from_civil(y, m as u32, d as u32))
}

/// A de-DE DateTime filter text with a clock: `DD.MM.YYYY HH:MM` or `DD.MM.YYYY HH:MM:SS` (measured 2026-12-09).
pub(crate) fn de_datetime_filter_text(t: &str) -> Option<Value> {
    let (date, clock) = t.split_once(' ')?;
    let day = de_date_day(date)?;
    let (h, m, s) = match clock.split(':').collect::<Vec<&str>>().as_slice() {
        [h, m] => (h.parse::<i64>().ok()?, m.parse::<i64>().ok()?, 0),
        [h, m, s] => (h.parse::<i64>().ok()?, m.parse::<i64>().ok()?, s.parse::<i64>().ok()?),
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
    use super::de_datetime_filter_text;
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
}
