//! What a DateTime control reads from a typed text (`TestPage` `SetValue`), en-US: a date, alone or with a time after it.
//! Measured by corpus pull request 2681, codeunit "TP DateTime Text Tests" (assumption `testpage-typed-date-text`); the text the
//! control itself shows (`2/4/2027 5:06 PM`) is pinned (corpus:"TPF Tests"/SetValue_DateTime_LosesItsSeconds).
//! A text of no shape below keeps the plain refusal of `parse_control_text`.
//!
//! Entry points: `read`, `refusal`, `assumed`.

use super::ControlFormat;
use crate::assumptions::{Assumption, assume};
use crate::format::{civil_from_day, day_from_civil};

/// What a typed text is to a DateTime control.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Typed {
    /// The DateTime it reads as (`Value::DateTime`).
    Value(i64),
    /// `The value "..." can't be evaluated into type DateTime.`
    NotEvaluated,
    /// `The date is not valid.`
    NotValid,
    /// BC reads the text, but how is not modelled (`other_datetime.rs`).
    NotModelled,
    /// `Cannot specify a closing date.`
    Closing,
    /// None of these: the plain refusal, which has the text of `NotValid`.
    Other,
    /// No cell has the text: main's refusal, in English under every language.
    NoCell,
}

/// The reading of `t`, a text without blanks around it that is not empty.
pub(super) fn read(t: &str, f: &ControlFormat) -> Typed {
    let (typed, shown_form) = classify(t, f);
    if matches!(typed, Typed::Value(_)) && !shown_form {
        assume(Assumption::TestPageTypedDateText);
    }
    typed
}

/// What the error says after the entry it names, for a text the control refuses. Under GlobalLanguage 1031 it is German
/// (corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueUnderGlobalLanguage1031_OtherTexts_RefusedInGerman), except for a
/// text no cell has.
pub fn refusal(text: &str, f: &ControlFormat) -> String {
    let t = text.trim();
    let german = f.language == Some(1031);
    let sentence = match classify(t, f).0 {
        Typed::NotEvaluated if german => format!("Der Wert „{t}“ {NOT_EVALUATED_GERMAN}"),
        Typed::NotEvaluated => format!("The value \"{t}\" can't be evaluated into type DateTime."),
        Typed::Closing if german => CLOSING_GERMAN.into(),
        Typed::Closing => "Cannot specify a closing date.".into(),
        Typed::NoCell => return NOT_VALID.into(),
        _ if german => NOT_VALID_GERMAN.into(),
        _ => return NOT_VALID.into(),
    };
    assume(Assumption::TestPageTypedDateText);
    sentence
}

const NOT_VALID: &str = "The date is not valid.";
const NOT_VALID_GERMAN: &str = "Das Datum ist ungültig.";
const CLOSING_GERMAN: &str = "Hier kann kein Ultimodatum angegeben werden.";
const NOT_EVALUATED_GERMAN: &str = "kann nicht in Typ DateTime ausgewertet werden.";

/// The whole error of a refused entry whose reason is German (`refusal`); `hint` is the Refresh hint of a field on a card. `None`: no
/// such entry. corpus-pr2681:"TP DateTime Text More Tests"/DateTimeField_SetValueUnderGlobalLanguage1031_AsVariable.
pub fn german_refusal(msg: &str, hint: &str) -> Option<String> {
    let german = [NOT_VALID_GERMAN, CLOSING_GERMAN, NOT_EVALUATED_GERMAN];
    if !german.iter().any(|sentence| msg.ends_with(sentence)) {
        return None;
    }
    let hint = match hint {
        "" => "",
        " (Select Refresh to discard errors)" => " (Wählen Sie 'Aktualisieren' aus, um Fehler zu verwerfen.)",
        _ => return None,
    };
    Some(format!("{msg}{hint}"))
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
    /// A day whose year from 1000 to 9999 has zeros in front (`2/4/02027`).
    PaddedYear,
    DoesNotExist,
}

/// The time after a date text.
pub(super) enum Clock {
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
    let (typed, shown_form) = classify_measured(t, f);
    if f.typed_date_language_measured() || shown_form && matches!(typed, Typed::Value(_)) {
        return (typed, shown_form);
    }
    // No other language is measured: a text main reads in its own way refuses, and so does a text only the probe reads. Every other
    // text keeps the plain refusal.
    let refuses = matches!(typed, Typed::Value(_)) || reads_as_twelve_hour_form(t);
    (if refuses { Typed::NotModelled } else { Typed::Other }, false)
}

/// `m/d/y h:mm[:ss] AM|PM` with a month to 12 and a day to 31.
fn reads_as_twelve_hour_form(t: &str) -> bool {
    let Some((date, time)) = t.split_once(' ') else {
        return false;
    };
    let parts: Vec<Option<u32>> = date.split('/').map(|p| p.parse().ok()).collect();
    matches!(parts.as_slice(), [Some(1..=12), Some(1..=31), Some(_)]) && super::parse_time(time.trim()).is_some()
}

fn classify_measured(t: &str, f: &ControlFormat) -> (Typed, bool) {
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
            None => (
                with_evaluate_clock(t, date, rest, f, super::other_datetime::outcome(t, f)),
                false,
            ),
        };
    };
    let typed = match (day, clock) {
        // A day that does not exist wins over 13 to 23 PM (corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValue_TwoFaultsDayAndPmHour13_NotEvaluated).
        (Day::DoesNotExist, _) | (_, Clock::DoesNotExist) => Typed::NotEvaluated,
        // After a word it is the other text (`t 13:00 PM`: corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_DateWordWithPmHour13_NotEvaluated).
        (_, Clock::AfternoonTwice) if date.starts_with(char::is_alphabetic) => Typed::NotEvaluated,
        (Day::PaddedYear, _) | (_, Clock::AfternoonTwice) => Typed::NotValid,
        // The first moment of the calendar is the undefined DateTime (`1/1/0001 12:00 AM`).
        (Day::Is(1), Clock::Is(0)) => return (Typed::Value(0), false),
        (Day::Is(day), Clock::Is(ms)) => Typed::Value(moment(day, ms)),
    };
    (typed, year_as_shown && clock_as_shown && rest.len() == time.len())
}

/// `outcome`, or what corpus-pr3118:"CTX Clock Route Tests" measures for an en-US text the other readers leave open:
/// a date `m/d/y`, one to three blanks and a text the Time control reads or refuses (DateAndClockCells), or a clock
/// text without a date (BareCells). `rest` is the text after the first blank of `t`.
fn with_evaluate_clock(t: &str, date: &str, rest: &str, f: &ControlFormat, outcome: Typed) -> Typed {
    if !matches!(f.language, None | Some(1033)) {
        return outcome;
    }
    let time = rest.trim_start_matches(' ');
    let after_date = match day(date, f) {
        Some((Day::Is(day), _)) if date.contains('/') && !time.is_empty() && rest.len() - time.len() <= 2 => Some(day),
        _ => None,
    };
    let read = match after_date {
        // The refusal wins over the outcome `not valid` that a longer spelling has.
        Some(_) if refused_time_text(time) => Some(Typed::NotEvaluated),
        _ if outcome != Typed::NotModelled => None,
        // The first moment of the calendar is the undefined DateTime (`1/1/0001 0`).
        Some(day) => super::control_time(time, f).map(|c| Typed::Value(if (day, c) == (1, 1) { 0 } else { moment(day, c - 1) })),
        None => without_date(t, f),
    };
    let Some(read) = read else {
        return outcome;
    };
    assume(Assumption::TestPageTypedClockText);
    read
}

/// The clock texts measured without a date (BareCells): `9` is that day of the work date's month.
fn without_date(t: &str, f: &ControlFormat) -> Option<Typed> {
    Some(match shape(t).as_str() {
        "9" => {
            let (y, m, _) = civil_from_day(f.work_date?);
            Typed::Value(moment(day_from_civil(y, m, t.parse().ok().filter(|d| *d > 0)?), 0))
        }
        "99:99:99.999" => Typed::NotValid,
        "99:99" if !refused_time_text(t) => Typed::NotValid,
        "99:99" | "99.99" | "99.99." | "9999" | "9:99 A" => Typed::NotEvaluated,
        _ => return None,
    })
}

/// `t` with every digit written `9`.
fn shape(t: &str) -> String {
    t.chars().map(|c| if c.is_ascii_digit() { '9' } else { c }).collect()
}

/// The two texts the Time control refuses with a measured message: `12.34.` and `25:00`
/// (corpus-pr3118:"CTX Clock Route Tests", TimeCells).
pub(super) fn refused_time_text(time: &str) -> bool {
    let shape = shape(time);
    shape == "99.99." || (shape == "99:99" && time >= "24")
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

fn has_long_group(time: &str) -> bool {
    time.split(|c: char| !c.is_ascii_digit()).any(|g| g.len() > 2)
}

pub(super) fn digits(s: &str, lens: std::ops::RangeInclusive<usize>) -> bool {
    lens.contains(&s.len()) && s.bytes().all(|b| b.is_ascii_digit())
}

/// The day of a date text, and whether its year has four digits between slashes. `None`: no measured shape.
fn day(date: &str, f: &ControlFormat) -> Option<(Day, bool)> {
    // The words belong to the session language: under 1031 BC refuses the four
    // (corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueUnderGlobalLanguage1031_DateWords_Refused).
    match date.to_ascii_lowercase().as_str() {
        _ if f.language == Some(1031) => {}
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
    } else if digits(a, 1..=2) && digits(b, 1..=2) && digits(c, 1..=7) {
        (*c, *a, *b)
    } else {
        return None;
    };
    let (m, d, year): (u32, u32, i32) = (m.parse().ok()?, d.parse().ok()?, year_of(y)?);
    let exists =
        (1..=9999).contains(&year) && (1..=12).contains(&m) && (1..=crate::iso::days_in_month(year, m)).contains(&d);
    let day = if exists && y.len() > 4 && year >= 1000 {
        // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_YearWithZerosInFront_PerLength
        Day::PaddedYear
    } else if exists {
        Day::Is(day_from_civil(year, m, d))
    } else {
        Day::DoesNotExist
    };
    Some((day, sep == '/' && y.len() == 4))
}

/// One and two digits name a year from 1950 to 2049, more digits the year itself. One digit and three digits are measured with `-` and
/// with `.` too: corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValue_OneOrThreeDigitYearOtherSeparators_AsWithSlash.
pub(super) fn year_of(y: &str) -> Option<i32> {
    let n = y.parse().ok()?;
    Some(if y.len() <= 2 {
        crate::evaluate::two_digit_year(n)
    } else {
        n
    })
}

/// `h:m[:s[.f]]`, with or without AM or PM, or `hhmm`; and whether it is the 12-hour form of the hours 1 to 12.
/// `None`: no measured shape.
pub(super) fn clock(time: &str) -> Option<(Clock, bool)> {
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
            // `13 PM` (corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValue_HourAloneOrLetterOtherDates_PerText); other hours alone are read and not modelled.
            [h] if pm == Some(true) && two(h).is_some_and(|h| (13..24).contains(&h)) => (*h, "0", "0"),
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

    /// Texts of each kind, with the outcome of their corpus cells.
    #[test]
    fn other_texts_have_the_outcome_bc_gives() {
        for (want, texts) in [
            (
                Typed::NotModelled,
                &[
                    "02/004/27 05:06 PM",
                    "02/04/27 5:06 P",
                    "02/04/27 9p",
                    "02/04/27 123456",
                    "02/04/27T17:06",
                    "02/04/27x",
                    "5",
                    "5:06",
                    "5P",
                    "2/4",
                    "2/2027",
                    "0204",
                    "020427 1706",
                    "02/04-27 05:06 PM",
                    "tod",
                    "mon 17:06",
                    "workdate 5 PM",
                    "2/4/27   5:06 PM",
                ][..],
            ),
            (
                Typed::NotEvaluated,
                &[
                    "noon",
                    "not a datetime",
                    "P5",
                    "today!",
                    "am 5",
                    "t noon",
                    "t 24",
                    "t 13:00 PM",
                    "13/04",
                    "2/32",
                    "0",
                    "32",
                    "45",
                    "1304 17:06",
                    "13/04/27 5 PM",
                    "02/30/27 13 PM",
                    "02/30/27T17:06",
                    "2027/02/30",
                    "02/04/27 24",
                    "02/04/27 noon",
                    "02/04/27 05:06 PM x",
                    "02/04/27 13 P",
                    "2/4 13:00 PM",
                    "2/4 PM",
                    "24 PM",
                    "5 P",
                    "5:06 P",
                    "25:00",
                    "?",
                    "c45",
                    "002/04/2027",
                    "h",
                ][..],
            ),
            (Typed::Closing, &["c", "C5", "c020427"][..]),
            (Typed::NotValid, &["2/4/02027", "02/04/27 13 PM", "02/04/27 23 PM"][..]),
            (
                Typed::Other,
                &[
                    "5 PM",
                    "05:06 PM",
                    "17:06",
                    "2027/02/04",
                    "2027-02-04T17:06",
                    "2027 02 04",
                    "Feb 4 2027",
                    "02/04/27 PM",
                    "02/04/27 13:00 A",
                    "2/4 24",
                    "2/4 13 PM",
                    "2/4 1706 PM",
                ][..],
            ),
        ] {
            for text in texts {
                assert_eq!(read(text, &f()), want, "{text}");
            }
        }
        // corpus-pr3118:"CTX TestPage Clock Text Tests", DateTimeTexts: `03/05/25 9` is 9 o'clock of the date.
        assert_eq!(stored("02/04/27 5"), "2027-02-04 05:00:00.000");
        let german = ControlFormat {
            language: Some(1031),
            ..f()
        };
        for (want, texts) in [
            (
                Typed::NotEvaluated,
                &["t", "w 05:06 PM", "heute", "c", "noon", "13/04"][..],
            ),
            (Typed::NotModelled, &["h", "heut", "a 17:06", "tu", "montag", "5"][..]),
            (Typed::Closing, &["u", "u5"][..]),
            (Typed::Other, &["05:06 PM", "2/4 24"][..]),
        ] {
            for text in texts {
                assert_eq!(read(text, &german), want, "{text}");
            }
        }
    }

    /// Next to a measured text; each keeps the plain refusal.
    #[test]
    fn signs_and_times_nobody_measured_keep_the_plain_refusal() {
        for text in [
            "c-5",
            "c/5",
            "c.",
            "c5 x",
            "c 5 x",
            "C2/4 25:06",
            "t.1",
            "t,1",
            "w.1",
            "today.",
            "w1",
            "c 0",
            "c 45",
            "c0204",
            "c2/4",
            "Sept 4 2027",
            "Febr 4 2027",
            "Thu Feb 4 2027",
            "a 17:06",
            "a/b/c",
            "bad dec 5",
            "02/04/27 dec",
            "45 dec",
            "4-Dec-2027",
            "13/Dec/27",
            "2/004x",
            "5:06 T",
            "2:30 t",
            "02/04/27 T",
            "02/04/27 T 5",
            "t T 5",
            "1304 5-6",
            "1304 5 6 17:06",
            "1304 5 6 PM",
            "1304 5-6 17:06",
            "1304 5 6 x",
            "0230 5 6 5:06 PM",
            "204 5 6",
            "204 17:06",
            "0230 5.6",
            "02/04/27 D",
            "02/04/27 w",
            "c1//",
            "+5",
            "\"dec\"",
        ] {
            assert!(matches!(read(text, &f()), Typed::Other | Typed::NoCell), "{text}");
        }
        let german = ControlFormat {
            language: Some(1031),
            ..f()
        };
        for text in [
            "u 45",
            "u45",
            "Mai 4 2027",
            "März 4 2027",
            "4 Dez 2027",
            "Okt 5",
            "Dez",
            "Do Dez 4 2027",
            "Thu Feb 4 2027",
            "02/04/27 Dez",
            "45 Dez",
        ] {
            assert_eq!(read(text, &german), Typed::NoCell, "{text}");
            assert_eq!(refusal(text, &german), "The date is not valid.");
        }
        for text in [
            "t1",
            "t-1",
            "t/1",
            "02/04/27 -5",
            "2027-02-04Z",
            "2027-02-04-05",
            "1304 5",
            "0230 5 6",
            "02/04/27 5:06 PM z",
        ] {
            assert_eq!(read(text, &f()), Typed::NotModelled, "{text}");
        }
    }

    /// Danish has no cell: a text main read or the probe reads refuses, every other text keeps the plain refusal.
    #[test]
    fn a_language_without_cells_keeps_the_plain_refusal() {
        let danish = ControlFormat {
            language: Some(1030),
            ..f()
        };
        for text in ["02/04/27 05:06 PM", "02/30/27 05:06 PM", "02/30/2027 5:06 PM", "t"] {
            assert_eq!(read(text, &danish), Typed::NotModelled, "{text}");
        }
        for text in ["noon", "02/04/27 25:00", "tod", "13/04", "5"] {
            assert_eq!(read(text, &danish), Typed::Other, "{text}");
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
        // No known date order: nothing is read.
        assert_eq!(read("t", &ControlFormat::default()), Typed::NotModelled);
    }

    /// An empty text clears the field, and is no word.
    #[test]
    fn an_empty_text_stays_as_it_is() {
        for text in ["", " ", "   "] {
            assert_eq!(read(text, &f()), Typed::Other, "{text:?}");
        }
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
    fn a_refused_entry_is_shortened_at_the_measured_lengths_only() {
        let long = "02/04/12027 05:06 PM";
        assert_eq!(shortened(long, &f()).as_deref(), Some("02/04/12...05:06 PM"));
        assert_eq!(shortened("02/30/27 05:06 PM", &f()), None);
        assert_eq!(shortened("a text that is no date ", &f()), None);
        assert_eq!(shortened("   02/30/2027 05:06:07 PM   ", &f()), None);
    }
}
