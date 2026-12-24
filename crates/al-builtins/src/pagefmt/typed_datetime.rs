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
    /// BC reads the text, but how is not modelled (`not_modelled`).
    NotModelled,
    /// None of these: the plain refusal.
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
    /// A date word, which belongs to the session language: under 1031 BC refuses the four words
    /// (corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueUnderGlobalLanguage1031_DateWords_Refused).
    ReadWord,
    Refused,
}

/// Whether the answer for `text` on a Date or DateTime control rests on the assumption. `None`: it does not.
pub fn assumed(text: &str, ty: &crate::value::RtType, f: &ControlFormat) -> Option<AssumedDateText> {
    use crate::value::RtType as T;
    let t = text.trim();
    match ty {
        T::Date => super::month_first_date(t)?.1.then_some(AssumedDateText::Read),
        T::DateTime => match classify(t, f) {
            (Typed::Value(_), false) if t.starts_with(|c: char| c.is_ascii_digit()) => Some(AssumedDateText::Read),
            (Typed::Value(_), false) => Some(AssumedDateText::ReadWord),
            (Typed::NotEvaluated | Typed::NotValid, _) => Some(AssumedDateText::Refused),
            _ => None,
        },
        _ => None,
    }
}

/// How the error names a refused entry of 20 to 25 characters: its first and last 8 (`02/04/12...05:06 PM`). `None` when the
/// length or the reason of the refusal is not measured.
pub(super) fn shortened(text: &str, f: &ControlFormat) -> Option<String> {
    let chars: Vec<char> = text.chars().collect();
    let measured = matches!(classify(text.trim(), f).0, Typed::NotEvaluated | Typed::NotValid);
    // 20: corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValue_YearOfFourDigitsAsWritten_OfFiveRefused; 21 to 24:
    // corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValue_RefusedEntryOf21To24_NamedShortened; 25:
    // corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValue_PmHour13LongEntry_NamedShortened.
    if !measured || !(20..=25).contains(&chars.len()) {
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

/// The reading, and whether it needs no assumption: the form the control shows (zeros in front allowed), a four-digit year between
/// slashes and an hour from 1 to 12 with AM or PM.
fn classify(t: &str, f: &ControlFormat) -> (Typed, bool) {
    let (date, rest) = t.split_once(' ').unwrap_or((t, ""));
    // One blank more before the time is dropped (`02/04/27  05:06 PM`).
    let time = rest.strip_prefix(' ').unwrap_or(rest);
    let clock = if time.is_empty() {
        Some((Clock::Is(0), false))
    } else {
        clock(time)
    };
    let (Some((day, year_as_shown)), Some((clock, clock_as_shown))) = (day(date, f), clock) else {
        return match shown_form_with_other_blanks(date, rest, f) {
            Some(v) => (Typed::Value(v), true),
            None if not_modelled(date, rest, f) => (Typed::NotModelled, false),
            None => (Typed::Other, false),
        };
    };
    let typed = match (day, clock) {
        // A day that does not exist wins over 13 to 23 PM (corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValue_TwoFaultsDayAndPmHour13_NotEvaluated).
        (Day::DoesNotExist, _) | (_, Clock::DoesNotExist) => Typed::NotEvaluated,
        (_, Clock::AfternoonTwice) => Typed::NotValid,
        // The first moment of the calendar is the undefined DateTime (`1/1/0001 12:00 AM`).
        (Day::Is(1), Clock::Is(0)) => return (Typed::Value(0), false),
        (Day::Is(day), Clock::Is(ms)) => Typed::Value(moment(day, ms)),
    };
    (typed, year_as_shown && clock_as_shown && rest.len() == time.len())
}

/// `Value::DateTime` of `ms` milliseconds after the midnight of `day`.
fn moment(day: i32, ms: i64) -> i64 {
    i64::from(day - 1) * 86_400_000 + ms + 1
}

/// The form the control shows with blanks the probe has no cell for: three or more before the time, or a narrow no-break space
/// before AM or PM, as `Format` writes it.
fn shown_form_with_other_blanks(date: &str, time: &str, f: &ControlFormat) -> Option<i64> {
    let ms = super::parse_time(time.trim()).filter(|_| !has_long_group(time))?;
    match day(date, f)? {
        (Day::Is(day), true) => Some(moment(day, ms)),
        _ => None,
    }
}

/// Whether BC reads the text, or words its refusal, in a way that is not modelled (corpus-pr2681:"TP DateTime Text More Tests"):
/// - three or more digits for the month, the day, the hour or a later part of the time, or seven or more for the year: the digits are
///   grouped in another way (`02/004/27` is 27 February of the year 4);
/// - an hour alone (`02/04/27 5 PM`), or A or P for AM or PM; a time after T, which is dropped (`02/04/27T17:06`);
/// - six digits, two different separators, no year, or only a day (`5` is the 5th of this month);
/// - a time alone with P (`5:06 P`), which is refused with the other text.
///
/// And a two-digit year with blanks of `shown_form_with_other_blanks`.
fn not_modelled(date: &str, time: &str, f: &ControlFormat) -> bool {
    if time.eq_ignore_ascii_case("P") && names_a_time(date) {
        return true;
    }
    let (before_t, has_t) = match date.split_once(['T', 't']) {
        Some((d, _)) if !d.is_empty() => (d, true),
        _ => (date, false),
    };
    let names_a_day = if !has_t && matches!(day(date, f), Some((Day::Is(_), _))) {
        true
    } else {
        names_a_day_in_another_form(before_t, has_t, time.is_empty())
    };
    names_a_day && (time.is_empty() || names_a_time(time.trim()))
}

/// A date of digits only that BC reads although `day` does not, in one of the forms `not_modelled` lists.
fn names_a_day_in_another_form(date: &str, before_t: bool, alone: bool) -> bool {
    let parts: Vec<&str> = date.split(['/', '-', '.']).collect();
    let month_and_day = |m: &str, d: &str| in_range(m, 1..=12) && in_range(d, 1..=31);
    parts.iter().all(|p| digits(p, 1..=usize::MAX))
        && match parts.as_slice() {
            [d] if alone && !before_t && d.len() <= 2 => in_range(d, 1..=31),
            [ymd] => ymd.len() == 6,
            [m, d] => month_and_day(m, d),
            // `2-4-02027` is refused with the plain text, as other texts are.
            [m, d, y] => {
                month_and_day(m, d) && (m.len() > 2 || d.len() > 2 || !(5..=6).contains(&y.len()) || date.contains('/'))
            }
            _ => false,
        }
}

/// Zeros in front do not count.
fn in_range(s: &str, range: std::ops::RangeInclusive<u32>) -> bool {
    s.parse().is_ok_and(|n| range.contains(&n))
}

/// Hours, minutes and seconds, or an hour alone, with nothing, A, P, AM or PM after them.
fn names_a_time(time: &str) -> bool {
    let (clock, rest) = time.split_at(
        time.find(|c: char| !c.is_ascii_digit() && c != ':')
            .unwrap_or(time.len()),
    );
    let hours = match rest.trim_matches([' ', '\u{202f}']).to_ascii_uppercase().as_str() {
        "" => 0..=23,
        "A" | "P" | "AM" | "PM" => 0..=12,
        _ => return false,
    };
    let mut parts = clock.split(':');
    parts.next().is_some_and(|h| in_range(h, hours)) && parts.all(|p| in_range(p, 0..=59))
}

fn has_long_group(time: &str) -> bool {
    time.split(|c: char| !c.is_ascii_digit()).any(|g| g.len() > 2)
}

fn digits(s: &str, lens: std::ops::RangeInclusive<usize>) -> bool {
    lens.contains(&s.len()) && s.bytes().all(|b| b.is_ascii_digit())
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
    } else if digits(a, 1..=2) && digits(b, 1..=2) && digits(c, 1..=if sep == '/' { 6 } else { 4 }) {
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
        // A minute or second from 60 wins (corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValue_PmHour13AndMinuteOrSecond60_Refused).
        Some(true) if (13..24).contains(&h) && !sixty => return Some((Clock::AfternoonTwice, false)),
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

/// The year of a DateTime: a control shows four digits, zeros in front (`2/4/0027 5:06 PM`); other texts, such as a page caption, are
/// not measured and have the plain number.
pub(super) fn shown_year(y: i32, f: &ControlFormat) -> String {
    if y >= 1000 || !f.shown_in_control {
        return y.to_string();
    }
    assume(Assumption::TestPageTypedDateText);
    format!("{y:04}")
}

/// The century of a Date control's year 31 to 49, which only the probe measures.
pub(super) fn note_date_century() {
    assume(Assumption::TestPageTypedDateText);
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

    #[test]
    fn texts_bc_reads_in_a_way_not_modelled_are_kept_apart_from_other_texts() {
        for text in [
            "02/004/27 05:06 PM",
            "002/04/27 05:06 PM",
            "02/04/27 005:06 PM",
            "2/4/27 5:006 PM",
            "2/4/2027 5:006 PM",
            "02/04/1202700 05:06 PM",
            "020427 05:06 PM",
            "02/04-27 05:06 PM",
            "02/04 05:06 PM",
            "02/04/27 5",
            "02/04/27 5 PM",
            "02/04/27 5:06 P",
            "02/04/27T17:06",
            "02/04/27   5:06 PM",
            "2/4/27 5:06\u{202f}PM",
            "5",
            "17",
            "5 P",
            "5:06 P",
            "02-04",
            "02.04 05:06 PM",
            "002-04",
            "002-04-27",
            "02.004.27 05:06 PM",
            "02-04-1202700",
            "02-04-27 5 PM",
            "2027-02-04 5:06 P",
            "02-04-27T17:06",
            "t 5 PM",
        ] {
            assert_eq!(stored(text), "NotModelled", "{text}");
        }
        for text in [
            "2027/02/04 05:06 PM",
            "2027-2-4 17:06",
            "2026-03-04T17:06:00Z",
            "02 04 27 05:06 PM",
            "05:06 PM",
            "2-4-02027 5:06 PM",
            "2027-02/04",
            "2027-02-04T17:06",
            "5 PM",
            "5:06 A",
            "45",
            "02/04/27 5:06:07.12 PM",
            "+2/4/27 5:06 PM",
            "02/04/27 noon",
            "noon",
            "é 5:06 PM",
            "02/04/27 5é",
        ] {
            assert_eq!(stored(text), "Other", "{text}");
        }
    }

    /// Main read these; the probe has no cell for the blanks.
    #[test]
    fn the_shown_form_with_other_blanks_is_read_without_the_assumption() {
        for text in ["2/4/2027 5:06\u{202f}PM", "2/4/2027   5:06 PM"] {
            assert_eq!(stored(text), "2027-02-04 17:06:00.000", "{text}");
            assert!(classify(text, &f()).1, "{text}");
        }
        assert_eq!(classify("1/1/0001 12:00 AM", &f()), (Typed::Value(0), false));
    }

    #[test]
    fn only_a_control_pads_the_year() {
        let control = ControlFormat {
            shown_in_control: true,
            ..Default::default()
        };
        assert_eq!(shown_year(27, &control), "0027");
        assert_eq!(shown_year(27, &ControlFormat::default()), "27");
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
            ("t 17:06", T::DateTime, Some(AssumedDateText::ReadWord)),
            ("02/04/31", T::Date, Some(AssumedDateText::Read)),
            ("02/30/31", T::Date, None),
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
