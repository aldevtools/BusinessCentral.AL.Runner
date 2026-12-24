//! What a DateTime control reads from a typed text (`TestPage` `SetValue`), en-US: a date, alone or with a time after it.
//! Measured by corpus pull request 2681, codeunit "TP DateTime Text Tests" (assumption `testpage-typed-date-text`); the text the
//! control itself shows (`2/4/2027 5:06 PM`) is pinned (corpus:"TPF Tests"/SetValue_DateTime_LosesItsSeconds).
//! A text of no shape below keeps the plain refusal of `parse_control_text`.
//!
//! Entry points: `read`, `refusal`, `assumed`.

use super::ControlFormat;
use crate::assumptions::{Assumption, assume};
use crate::format::day_from_civil;

/// What a typed text is to a DateTime control.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Typed {
    /// The DateTime it reads as (`Value::DateTime`).
    Value(i64),
    /// `The value "..." can't be evaluated into type DateTime.`
    NotEvaluated,
    /// `The date is not valid.`
    NotValid,
    /// Three or more digits for a month, a day, an hour or a minute: BC groups the digits in another way
    /// (`02/004/27` is 27 February of the year 4), which is not modelled.
    Regrouped,
    /// No shape the probe measures.
    Other,
}

/// The reading of `t`, a text without blanks around it that is not empty.
pub(super) fn read(t: &str, f: &ControlFormat) -> Typed {
    let (typed, shown_form) = classify(t, f);
    if matches!(typed, Typed::Value(_)) && !shown_form {
        assume(Assumption::TestPageTypedDateText);
    }
    typed
}

/// What the error says after the entry it names, for a text the control refuses.
pub fn refusal(text: &str, f: &ControlFormat) -> String {
    let t = text.trim();
    if classify(t, f).0 == Typed::NotEvaluated {
        assume(Assumption::TestPageTypedDateText);
        return format!("The value \"{t}\" can't be evaluated into type DateTime.");
    }
    "The date is not valid.".into()
}

/// What only the assumption `testpage-typed-date-text` says about a text.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AssumedDateText {
    Read,
    Refused,
}

/// Whether the answer for `text` on a Date or DateTime control rests on the assumption. `None`: it does not.
pub fn assumed(text: &str, ty: &crate::value::RtType, f: &ControlFormat) -> Option<AssumedDateText> {
    use crate::value::RtType as T;
    let t = text.trim();
    match ty {
        T::Date => {
            let year = t.split('/').nth(2)?;
            let turned = digits(year, 1..=2) && year.parse().is_ok_and(century_is_assumed);
            turned.then_some(AssumedDateText::Read)
        }
        T::DateTime => match classify(t, f) {
            (Typed::Value(_), false) => Some(AssumedDateText::Read),
            (Typed::NotEvaluated | Typed::NotValid, _) => Some(AssumedDateText::Refused),
            _ => None,
        },
        _ => None,
    }
}

/// How the error names a refused entry of 20 to 24 characters: its first and last 8 (`02/04/12...05:06 PM`). `None` when the
/// length or the reason of the refusal is not measured.
pub(super) fn shortened(text: &str, f: &ControlFormat) -> Option<String> {
    let chars: Vec<char> = text.chars().collect();
    let measured = matches!(classify(text.trim(), f).0, Typed::NotEvaluated | Typed::NotValid);
    if !measured || !(20..=24).contains(&chars.len()) {
        return None;
    }
    assume(Assumption::TestPageTypedDateText);
    Some(super::first_and_last_8(&chars))
}

/// The day a date text names.
enum Day {
    Is(i32),
    DoesNotExist,
}

/// The time after a date text.
enum Clock {
    /// Milliseconds after midnight.
    Is(i64),
    /// An hour from 24, a minute or a second from 60, or an hour from 13 with AM.
    DoesNotExist,
    /// An hour from 13 to 23 with PM.
    AfternoonTwice,
}

/// The reading, and whether the text has the form the control shows (zeros in front allowed): a four-digit year between slashes
/// and an hour from 1 to 12 with AM or PM.
fn classify(t: &str, f: &ControlFormat) -> (Typed, bool) {
    let (date, rest) = t.split_once(' ').unwrap_or((t, ""));
    // One blank more before the time is dropped (`02/04/27  05:06 PM`).
    let time = rest.strip_prefix(' ').unwrap_or(rest);
    if regrouped(date, time) {
        return (Typed::Regrouped, false);
    }
    let clock = if time.is_empty() {
        Some((Clock::Is(0), false))
    } else {
        clock(time)
    };
    let (Some((day, year_as_shown)), Some((clock, clock_as_shown))) = (day(date, f), clock) else {
        return (Typed::Other, false);
    };
    let typed = match (day, clock) {
        (Day::DoesNotExist, _) | (_, Clock::DoesNotExist) => Typed::NotEvaluated,
        (_, Clock::AfternoonTwice) => Typed::NotValid,
        // The first moment of the calendar is the undefined DateTime (`1/1/0001 12:00 AM`).
        (Day::Is(1), Clock::Is(0)) => Typed::Value(0),
        (Day::Is(day), Clock::Is(ms)) => Typed::Value(i64::from(day - 1) * 86_400_000 + ms + 1),
    };
    (typed, year_as_shown && clock_as_shown && rest.len() == time.len())
}

fn digits(s: &str, lens: std::ops::RangeInclusive<usize>) -> bool {
    lens.contains(&s.len()) && s.bytes().all(|b| b.is_ascii_digit())
}

/// Three or more digits for the month, the day, the hour or a later part of the time, or seven or more for the year, in a text
/// that would name a day and a 12-hour time if zeros in front did not count.
fn regrouped(date: &str, time: &str) -> bool {
    let number = |s: &str| digits(s, 1..=9).then(|| s.parse::<u32>().ok()).flatten();
    let parts: Vec<&str> = date.split('/').collect();
    let [m, d, y] = parts.as_slice() else {
        return false;
    };
    let named = number(m).is_some_and(|m| (1..=12).contains(&m))
        && number(d).is_some_and(|d| (1..=31).contains(&d))
        && digits(y, 1..=usize::MAX);
    let clock = &time[..time
        .find(|c: char| !c.is_ascii_digit() && c != ':')
        .unwrap_or(time.len())];
    named
        && (m.len() > 2 || d.len() > 2 || y.len() > 6 || (clock.contains(':') && clock.split(':').any(|p| p.len() > 2)))
}

/// The day of a date text, and whether its year has four digits between slashes. `None`: no measured shape.
fn day(date: &str, f: &ControlFormat) -> Option<(Day, bool)> {
    match date.to_ascii_lowercase().as_str() {
        "t" | "today" => return Some((Day::Is(f.today?), false)),
        "w" | "workdate" => return Some((Day::Is(f.work_date?), false)),
        _ => {}
    }
    let sep = ['/', '-', '.'].into_iter().find(|s| date.contains(*s))?;
    let parts: Vec<&str> = date.split(sep).collect();
    let [a, b, c] = parts.as_slice() else {
        return None;
    };
    let (y, m, d) = if sep == '-' && digits(a, 4..=4) && digits(b, 2..=2) && digits(c, 2..=2) {
        (*a, *b, *c)
    } else if digits(a, 1..=2) && digits(b, 1..=2) && digits(c, 1..=6) && (sep == '/' || matches!(c.len(), 2 | 4)) {
        (*c, *a, *b)
    } else {
        return None;
    };
    let (m, d, n): (u32, u32, i32) = (m.parse().ok()?, d.parse().ok()?, y.parse().ok()?);
    let year = if y.len() <= 2 {
        crate::evaluate::two_digit_year(n)
    } else {
        n
    };
    let exists =
        (1..=9999).contains(&year) && (1..=12).contains(&m) && (1..=crate::iso::days_in_month(year, m)).contains(&d);
    let day = if exists {
        Day::Is(day_from_civil(year, m, d))
    } else {
        Day::DoesNotExist
    };
    Some((day, sep == '/' && y.len() == 4))
}

/// `h:m[:s[.f]]`, with or without AM or PM, or `hhmm`; and whether it is the 12-hour form of the hours 1 to 12.
/// `None`: no measured shape.
fn clock(time: &str) -> Option<(Clock, bool)> {
    let two = |s: &str| digits(s, 1..=2).then(|| s.parse::<i64>().ok()).flatten();
    let designator = time.len().checked_sub(2).and_then(|i| time.get(i..));
    let pm = match designator {
        Some(x) if x.eq_ignore_ascii_case("AM") => Some(false),
        Some(x) if x.eq_ignore_ascii_case("PM") => Some(true),
        _ => None,
    };
    let clock = if pm.is_some() {
        let c = &time[..time.len() - 2];
        // No blank, one or two before AM or PM.
        let bare = c.trim_end_matches(' ');
        if c.len() - bare.len() > 2 {
            return None;
        }
        bare
    } else {
        time
    };
    let (h, m, s, ms) = if pm.is_none() && digits(clock, 4..=4) {
        (two(&clock[..2])?, two(&clock[2..])?, 0, 0)
    } else {
        let parts: Vec<&str> = clock.split(':').collect();
        let (h, m, s) = match parts.as_slice() {
            [h, m] => (*h, *m, "0"),
            [h, m, s] => (*h, *m, *s),
            _ => return None,
        };
        let (s, ms) = match s.split_once('.') {
            Some((s, f)) if digits(f, 1..=1) => (s, f.parse::<i64>().ok()? * 100),
            Some((s, f)) if digits(f, 3..=3) => (s, f.parse().ok()?),
            Some(_) => return None,
            None => (s, 0),
        };
        (two(h)?, two(m)?, two(s)?, ms)
    };
    let sixty = m > 59 || s > 59;
    let hour = match pm {
        // Which of the two errors wins with a minute or second from 60 is not measured.
        Some(true) if (13..24).contains(&h) => return (!sixty).then_some((Clock::AfternoonTwice, false)),
        Some(false) if h > 12 => return Some((Clock::DoesNotExist, false)),
        Some(pm) => h % 12 + if pm { 12 } else { 0 },
        None => h,
    };
    if h > 23 || sixty {
        return Some((Clock::DoesNotExist, false));
    }
    let shown_form = pm.is_some() && (1..=12).contains(&h) && ms == 0 && time.len() == clock.len() + 3;
    Some((Clock::Is(((hour * 60 + m) * 60 + s) * 1000 + ms), shown_form))
}

/// The year of a DateTime as a control shows it: four digits, zeros in front (`2/4/0027 5:06 PM`).
pub(super) fn shown_year(y: i32) -> String {
    if y < 1000 {
        assume(Assumption::TestPageTypedDateText);
    }
    format!("{y:04}")
}

/// The two-digit years of a Date control whose century only the probe measures.
fn century_is_assumed(yy: i32) -> bool {
    (31..50).contains(&yy)
}

pub(super) fn note_date_century(yy: i32) {
    if century_is_assumed(yy) {
        assume(Assumption::TestPageTypedDateText);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::format::civil_from_day;

    /// A session whose today is 2026-12-24 and whose work date is 2027-01-28.
    fn f() -> ControlFormat {
        ControlFormat {
            today: Some(day_from_civil(2026, 12, 24)),
            work_date: Some(day_from_civil(2027, 1, 28)),
            ..Default::default()
        }
    }

    fn stored(text: &str) -> String {
        match read(text, &f()) {
            Typed::Value(0) => "0DT".into(),
            Typed::Value(v) => {
                let ms = v - 1;
                let (y, m, d) = civil_from_day(ms.div_euclid(86_400_000) as i32 + 1);
                let t = ms.rem_euclid(86_400_000);
                format!(
                    "{y:04}-{m:02}-{d:02} {:02}:{:02}:{:02}.{:03}",
                    t / 3_600_000,
                    t / 60_000 % 60,
                    t / 1000 % 60,
                    t % 1000
                )
            }
            other => format!("{other:?}"),
        }
    }

    /// The shapes the probe does not measure or that BC groups in another way: no value.
    #[test]
    fn texts_outside_the_measured_shapes_give_no_value() {
        for (text, want) in [
            ("02/004/27 05:06 PM", "Regrouped"),
            ("002/04/27 05:06 PM", "Regrouped"),
            ("02/04/27 005:06 PM", "Regrouped"),
            ("2/4/27 5:006 PM", "Regrouped"),
            ("02/04/1202700 05:06 PM", "Regrouped"),
            ("2027/02/04 05:06 PM", "Other"),
            ("02 04 27 05:06 PM", "Other"),
            ("020427 05:06 PM", "Other"),
            ("02/04-27 05:06 PM", "Other"),
            ("02/04 05:06 PM", "Other"),
            ("02/04/27 5", "Other"),
            ("02/04/27 5 PM", "Other"),
            ("02/04/27 5:06 P", "Other"),
            ("02/04/27T17:06", "Other"),
            ("02/04/27 5:06:07.12 PM", "Other"),
            ("02/04/27   5:06 PM", "Other"),
            ("02/04/27 13:60 PM", "Other"),
            ("2-4-7 5:06 PM", "Other"),
            ("+2/4/27 5:06 PM", "Other"),
            ("noon", "Other"),
            ("é 5:06 PM", "Other"),
            ("02/04/27 5é", "Other"),
        ] {
            assert_eq!(stored(text), want, "{text}");
        }
    }

    #[test]
    fn date_words_read_in_any_case() {
        assert_eq!(stored("TODAY"), "2026-12-24 00:00:00.000");
        assert_eq!(stored("t 17:06"), "2026-12-24 17:06:00.000");
        assert_eq!(stored("w 05:06 PM"), "2027-01-28 17:06:00.000");
        assert_eq!(read("t", &ControlFormat::default()), Typed::Other);
    }

    /// Only a text main read in the same way before stays unflagged.
    #[test]
    fn the_form_the_control_shows_is_the_pinned_one() {
        for (text, shown_form) in [
            ("2/4/2027 5:06 PM", true),
            ("02/04/2027 05:06:07 pm", true),
            ("2/4/27 5:06 PM", false),
            ("2/4/2027 17:06", false),
            ("2/4/2027 0:30 AM", false),
            ("2/4/2027 5:06PM", false),
            ("2/4/2027  5:06 PM", false),
            ("2/4/2027", false),
            ("2-4-2027 5:06 PM", false),
        ] {
            assert_eq!(classify(text, &f()).1, shown_form, "{text}");
        }
    }

    #[test]
    fn only_answers_the_assumption_gives_are_assumed() {
        use crate::value::RtType as T;
        for (text, ty, want) in [
            ("02/04/27 05:06 PM", T::DateTime, Some(AssumedDateText::Read)),
            ("02/30/27 05:06 PM", T::DateTime, Some(AssumedDateText::Refused)),
            ("02/04/27 13:00 PM", T::DateTime, Some(AssumedDateText::Refused)),
            ("2/4/2027 5:06 PM", T::DateTime, None),
            ("noon", T::DateTime, None),
            ("", T::DateTime, None),
            ("02/04/31", T::Date, Some(AssumedDateText::Read)),
            ("02/04/30", T::Date, None),
            ("02/04/2031", T::Date, None),
            ("02/04/31", T::Time, None),
        ] {
            assert_eq!(assumed(text, &ty, &f()), want, "{text}");
        }
    }

    #[test]
    fn a_refused_entry_is_shortened_at_the_measured_lengths_only() {
        let long = "02/04/12027 05:06 PM";
        assert_eq!(shortened(long, &f()).as_deref(), Some("02/04/12...05:06 PM"));
        assert_eq!(shortened("02/30/27 05:06 PM", &f()), None);
        assert_eq!(shortened("a text that is no date ", &f()), None);
        assert_eq!(shortened("   02/30/2027 05:06:07 PM   ", &f()), None);
    }
}
