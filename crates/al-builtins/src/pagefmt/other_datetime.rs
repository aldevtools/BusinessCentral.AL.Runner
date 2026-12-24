//! The typed texts a DateTime control does not serve (`typed_datetime.rs`): which of them BC reads, so that they refuse, and which
//! error the others raise. Measured by corpus-pr2681:"TP DateTime Other Texts"; a text of no measured kind keeps the plain refusal.
//!
//! BC reads the text up to the first blank as the date and the rest as the time. In the date only the groups of digits count
//! (`02/04/27x`, `5h` and `02:04:27` are dates), and a word may be cut short (`tod`, `mon`).
//!
//! Entry point: `outcome`.

use super::ControlFormat;
use super::typed_datetime::{Clock, Typed, clock, digits, year_of};
use crate::format::civil_from_day;

/// The words of a session language, in any case (corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_DateWordCutShort_Read,
/// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValueUnderGlobalLanguage1031_GermanDayNames_Read).
struct Words {
    /// Read as a date, also when cut short.
    days: [&'static str; 9],
    /// Read as a date only as written here.
    short_days: &'static [&'static str],
    /// Read as the time of now after a date, also when cut short.
    time: &'static str,
    /// Asks for a closing date.
    closing: char,
}

const ENGLISH: Words = Words {
    days: [
        "today",
        "workdate",
        "monday",
        "tuesday",
        "wednesday",
        "thursday",
        "friday",
        "saturday",
        "sunday",
    ],
    short_days: &[],
    time: "time",
    closing: 'c',
};

const GERMAN: Words = Words {
    days: [
        // Not `heute`.
        "heut",
        "arbeitsdatum",
        "montag",
        "dienstag",
        "mittwoch",
        "donnerstag",
        "freitag",
        "samstag",
        "sonntag",
    ],
    short_days: &["tu", "we", "th", "su"],
    time: "zeit",
    closing: 'u',
};

const MONTHS: [&str; 12] = [
    "january",
    "february",
    "march",
    "april",
    "may",
    "june",
    "july",
    "august",
    "september",
    "october",
    "november",
    "december",
];

/// What stands before the first blank.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Date {
    Word,
    /// `5`: a day of the month of the work date.
    DayAlone,
    /// `0204`, `020427`.
    Digits,
    /// `2/4`: in the year of the work date.
    DayAndMonth,
    /// `2/4/27`.
    Whole,
    /// A date that does not exist, or a word that is none.
    Missing,
}

/// What BC does with `t`, a text without blanks around it that is not served.
pub(super) fn outcome(t: &str, f: &ControlFormat) -> Typed {
    let words = if f.language == Some(1031) { &GERMAN } else { &ENGLISH };
    let (date, time) = t.split_once(' ').unwrap_or((t, ""));
    let time = time.trim();
    let mut chars = date.chars();
    let Some(first) = chars.next() else {
        return Typed::Other;
    };
    if first.is_ascii_digit() {
        return digits_first(t, date, time, words, f);
    }
    if first.eq_ignore_ascii_case(&words.closing) && date.len() == 1 {
        return Typed::Closing;
    }
    let letters = date.split(|c: char| !c.is_alphabetic()).next().unwrap_or_default();
    if letters.is_empty() {
        let symbol = first.is_ascii_punctuation() && time.is_empty();
        return if symbol { Typed::NotEvaluated } else { Typed::Other };
    }
    let day_word = words.days.iter().any(|w| starts(w, letters));
    if letters.len() < date.len() {
        let after = &date[letters.len()..];
        if letters.len() == 1
            && first.eq_ignore_ascii_case(&words.closing)
            && after.starts_with(|c: char| c.is_ascii_digit())
        {
            // `c020427`, unless the date does not exist.
            return match date_of(&digit_groups(after), f) {
                Some(Date::Missing) => Typed::NotEvaluated,
                Some(_) => Typed::Closing,
                None => Typed::Other,
            };
        }
        // BC reads some of `t1`, `t-1` and `t+1`, but not `today!`.
        let counts = after.starts_with(|c: char| c.is_ascii_digit() || matches!(c, '+' | '-'));
        let other = day_word && counts
            || designator(letters).is_some()
            || is_month(letters)
            || letters.eq_ignore_ascii_case("z");
        return if other { Typed::Other } else { Typed::NotEvaluated };
    }
    if day_word || words.short_days.iter().any(|w| w.eq_ignore_ascii_case(date)) {
        return with_time(Date::Word, time, words);
    }
    // `a 17:06`, `Feb 4 2027` and, under 1031, `Thu Feb 4 2027` have the plain refusal.
    let half = matches!(
        (designator(date), digits(time, 1..=2)),
        (Some("a" | "pm"), _) | (Some("am"), false)
    );
    let day_of_week = ENGLISH.days.iter().any(|w| starts(w, date)) && runs(time).next().is_some_and(is_month);
    if !time.is_empty() && (half || is_month(date) || day_of_week) {
        return Typed::Other;
    }
    Typed::NotEvaluated
}

/// A text that starts with a digit.
fn digits_first(t: &str, date: &str, time: &str, words: &Words, f: &ControlFormat) -> Typed {
    let groups = digit_groups(date);
    if date.chars().find(|c| !c.is_ascii_digit()) == Some(':') {
        return clock_first(t, date, time, &groups, words, f);
    }
    // `5 PM` is an hour without a date. BC refuses it with the plain text, and an hour that does not exist with the other one.
    if let ([hour], Some(half)) = (groups.as_slice(), designator(time))
        && hour.len() <= 2
        && date.len() == hour.len()
    {
        let last = match half {
            "pm" => 23,
            "am" => 12,
            _ => return Typed::NotEvaluated,
        };
        return if number(hour) <= last {
            Typed::Other
        } else {
            Typed::NotEvaluated
        };
    }
    // `2027-02-04 T17:06` and `2/004x`: single forms BC refuses, the first with the plain text.
    let iso = iso_date(date);
    if iso && time.starts_with(['T', 't'])
        || groups.len() == 2 && groups[1].len() == 3 && date.ends_with(|c: char| !c.is_ascii_digit())
    {
        return Typed::Other;
    }
    let parsed = if iso { Some(Date::Whole) } else { date_of(&groups, f) };
    match parsed {
        // `2027 02 04` and `2027 Feb 4` keep the plain refusal. BC reads `1304 5 6`.
        Some(Date::Missing) if digits(date, 4..=4) && time.split(' ').all(|g| digits(g, 1..=2)) => Typed::Other,
        Some(Date::Missing) if runs(time).any(is_month) => Typed::Other,
        Some(Date::Missing) => Typed::NotEvaluated,
        Some(date) => with_time(date, time, words),
        None => Typed::Other,
    }
}

/// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_TimeWithoutDate_NotValid: `5:06` is the 6th of May. A clock time that is no such date (`17:06`), or has AM or PM, has the plain refusal.
fn clock_first(t: &str, date: &str, time: &str, groups: &[&str], words: &Words, f: &ControlFormat) -> Typed {
    let as_clock = clock(t).map(|(c, _)| c);
    if matches!(as_clock, Some(Clock::DoesNotExist)) || designator(time) == Some("p") {
        return Typed::NotEvaluated;
    }
    let day = date_of(groups, f);
    let missing = matches!(day, None | Some(Date::Missing));
    if time.is_empty() {
        let midnight = matches!(as_clock, Some(Clock::Is(0))) && date.bytes().all(|b| b == b'0' || b == b':');
        return match (missing, midnight) {
            (true, false) if has_other_words(date) => Typed::NotEvaluated,
            (true, false) => Typed::Other,
            _ => Typed::NotModelled,
        };
    }
    if has_other_words(time) {
        return Typed::NotEvaluated;
    }
    match day {
        _ if !time.starts_with(|c: char| c.is_ascii_digit()) => Typed::Other,
        Some(day) if !missing => with_time(if day == Date::Whole { day } else { Date::Digits }, time, words),
        _ => Typed::NotEvaluated,
    }
}

/// The date `groups` of digits name (corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_DateOfDigits_Read,
/// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_MissingPartsOfTheDate_ComeFromTheWorkDate). `None`: not measured, or the plain refusal (`2027/02/04`).
fn date_of(groups: &[&str], f: &ControlFormat) -> Option<Date> {
    let (work_year, work_month, _) = civil_from_day(f.work_date?);
    let long = |g: &str| g.len() > 2;
    let (kind, y, m, d) = match *groups {
        [g] if !long(g) => (Date::DayAlone, work_year, work_month as i32, number(g)),
        [g] => {
            let (m, rest) = g.split_at(2);
            let (d, y) = rest.split_at(rest.len().min(2));
            let y = match y.len() {
                0 => work_year,
                // `020427050` is the year 27050.
                _ => year_of(y).filter(|n| y.len() <= 4 || *n > 9999)?,
            };
            (Date::Digits, y, number(m), number(d))
        }
        [m, d] if !long(m) && !long(d) => (Date::DayAndMonth, work_year, number(m), number(d)),
        [y, m] if (3..=4).contains(&y.len()) && !long(m) => (Date::DayAndMonth, number(y), number(m), 1),
        [m, y] if !long(m) && y.len() == 3 => (Date::DayAndMonth, number(y), number(m), 1),
        // `2/2027` is the 20th of February 2027.
        [m, dy] if !long(m) && dy.len() == 4 => (Date::DayAndMonth, year_of(&dy[2..])?, number(m), number(&dy[..2])),
        [a, b, c, ..] => match (long(a), long(b), long(c)) {
            (false, false, _) if c.len() <= 4 => (Date::Whole, year_of(c)?, number(a), number(b)),
            (true, false, false) if a.len() <= 4 => {
                // `2027/02/04`: a year from 1000 on in front has the plain refusal, except in the ISO form.
                if number(a) >= 1000 && exists(number(a), number(b), number(c)) {
                    return None;
                }
                (Date::Whole, number(a), number(b), number(c))
            }
            (false, true, false) if b.len() <= 4 => (Date::Whole, number(b), number(a), number(c)),
            (true, true, _) | (true, _, true) => return Some(Date::Missing),
            _ => return None,
        },
        _ => return None,
    };
    Some(if exists(y, m, d) { kind } else { Date::Missing })
}

/// What BC does with `time` after a date it reads.
fn with_time(date: Date, time: &str, words: &Words) -> Typed {
    if time.is_empty() || starts(words.time, time) || date != Date::Word && time.eq_ignore_ascii_case("z") {
        return Typed::NotModelled;
    }
    if let Some(half) = designator(time) {
        return match (date, half) {
            (Date::Word | Date::Digits, _) | (_, "p") | (Date::DayAndMonth, "am" | "pm") => Typed::NotEvaluated,
            _ => Typed::Other,
        };
    }
    // `4 Feb 2027`.
    if date != Date::Whole && runs(time).any(is_month) {
        return Typed::Other;
    }
    let iso_time = time
        .strip_prefix(['T', 't'])
        .is_some_and(|r| r.starts_with(|c: char| c.is_ascii_digit()));
    if iso_time
        || has_other_words(time)
        || date == Date::Word && time.eq_ignore_ascii_case("z")
        || time.starts_with(':')
        || time.ends_with(':')
    {
        return Typed::NotEvaluated;
    }
    let half = runs(time).last().and_then(designator);
    let body = time.trim_end_matches(|c: char| c.is_alphabetic()).trim_end();
    if runs(body).next().is_some() || !body.starts_with(|c: char| c.is_ascii_digit()) {
        return Typed::Other;
    }
    numbers(date, body, half)
}

/// A time of digits, with the half of the day after it (corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_HourThatDoesNotExist_NotEvaluated,
/// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_TimeAfterShortDateThatDoesNotExist_PerDateForm).
fn numbers(date: Date, body: &str, half: Option<&str>) -> Typed {
    let groups = digit_groups(body);
    // `506` is the hour 50, `1706` is 17:06.
    let run = groups.len() == 1 && (3..=6).contains(&groups[0].len());
    let parts: Vec<i32> = if run {
        (0..groups[0].len())
            .step_by(2)
            .map(|i| number(&groups[0][i..(i + 2).min(groups[0].len())]))
            .collect()
    } else {
        groups.iter().map(|g| number(&g[..g.len().min(2)])).collect()
    };
    if groups.len() > 3 && groups[3].len() > 3 || body.ends_with(|c: char| !c.is_ascii_digit()) {
        return Typed::Other;
    }
    let hour = parts[0];
    // An hour alone that does not exist after `5` or `2/4` has the plain refusal.
    let plain = parts.len() == 1
        && match date {
            Date::DayAlone => true,
            Date::DayAndMonth => matches!((half, hour > 23), (None, true) | (Some("pm" | "a"), false)),
            _ => false,
        }
        || run && date == Date::DayAndMonth && half == Some("pm") && hour <= 23;
    let too_late = hour > 23 || half.is_some() && hour > 12;
    if parts.iter().skip(1).take(2).any(|n| *n > 59) {
        return Typed::NotEvaluated;
    }
    match half {
        _ if !too_late => Typed::NotModelled,
        _ if plain => Typed::Other,
        Some("pm") if date == Date::Whole && hour <= 23 && !run => Typed::NotValid,
        Some("a") if date == Date::Whole && hour <= 23 && !run && parts.len() > 1 => Typed::Other,
        _ => Typed::NotEvaluated,
    }
}

/// Whether a word other than AM, PM, A, P and Z stands in a time.
fn has_other_words(time: &str) -> bool {
    runs(time).any(|w| designator(w).is_none() && !w.eq_ignore_ascii_case("z"))
}

fn digit_groups(t: &str) -> Vec<&str> {
    t.split(|c: char| !c.is_ascii_digit())
        .filter(|g| !g.is_empty())
        .collect()
}

fn runs(t: &str) -> impl Iterator<Item = &str> {
    t.split(|c: char| !c.is_alphabetic()).filter(|w| !w.is_empty())
}

fn designator(w: &str) -> Option<&'static str> {
    ["am", "pm", "a", "p"].into_iter().find(|d| w.eq_ignore_ascii_case(d))
}

fn is_month(w: &str) -> bool {
    MONTHS
        .iter()
        .any(|m| w.eq_ignore_ascii_case(m) || w.eq_ignore_ascii_case(&m[..3]))
}

/// Whether `short` is `word` or its start, in any case.
fn starts(word: &str, short: &str) -> bool {
    word.get(..short.len()).is_some_and(|w| w.eq_ignore_ascii_case(short))
}

/// Whether `date` is a day as `yyyy-mm-dd`.
fn iso_date(date: &str) -> bool {
    date.len() == 10 && crate::iso::parse_date(date).is_some()
}

/// The number of a group of digits; one that is too long is no day, month or year.
fn number(g: &str) -> i32 {
    g.parse().unwrap_or(i32::MAX)
}

fn exists(y: i32, m: i32, d: i32) -> bool {
    (1..=9999).contains(&y) && (1..=12).contains(&m) && d >= 1 && d <= crate::iso::days_in_month(y, m as u32) as i32
}
