//! The typed texts a DateTime control does not serve (`typed_datetime.rs`): which of them BC reads, so that they refuse, and which
//! error the others raise. Measured by corpus-pr2681:"TP DateTime Other Texts"; a text of no measured kind keeps the plain refusal,
//! and so does every text with a word no cell has: `Dez` may be a month where `noon` is nothing.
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
    /// Texts that name no date, as the cells have them
    /// (corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_SymbolFirst_NotEvaluated,
    /// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_WordThatIsNoDate_NotEvaluated,
    /// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_WordThatIsNoDateWithMore_NotEvaluated,
    /// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValueUnderGlobalLanguage1031_WordThatIsNoDate_NotEvaluated,
    /// corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueUnderGlobalLanguage1031_DateWords_Refused).
    no_date: &'static [&'static str],
    /// Words the cells have in or after a date, apart from AM, PM, A, P and Z. None is part of a time
    /// (corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_TextAfterDate_NotEvaluated).
    no_time: &'static [&'static str],
    /// Read although a digit follows: `t1` is the Tuesday of week 1. Other days and weeks are not measured.
    numbered: &'static [&'static str],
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
    no_date: &[
        "noon",
        "now",
        "no",
        "n",
        "bad",
        "abc",
        "x",
        "h",
        "a",
        "p",
        "am",
        "pm",
        "jan",
        "feb",
        "yesterday",
        "tomorrow",
        "tom",
        "ti",
        "today!",
        "todayx",
        "todaz",
        "workdatex",
        "mondays",
        "sundays",
        "heute",
        "montag",
        "di",
        "date",
        "datetime",
        "time",
        "true",
        "null",
        "undefined",
        "cc",
        "cx",
        "closing",
        "marry",
        "b",
        "z",
        "é",
        "d1",
        "P5",
        "x02/04/27",
        "not a datetime",
        "abc def",
        "bad 5 PM",
        "bad 17:06",
        "bad 13 PM",
        "x 5",
        "y 5",
        "noon 5 PM",
        "now 17:06",
        "to day",
        "work date",
        "p 17:06",
        "am 5",
        "z 5",
        "gmt 5",
        "bad may 5",
        "mayor 5",
        "0D",
        "t w",
        "?",
        "*",
        ".",
        "/",
        ":",
        "-",
        "+1",
        "-1",
        "/2",
        "/2/4",
        "-2/4/27",
        "<>",
        "%1",
        "#",
        "(5)",
        "\"5\"",
        "$5",
        "=5",
        ":5",
    ],
    no_time: &[
        "noon", "x", "now", "today", "abc", "def", "m", "M", "h", "é", "t", "T", "PP", "PMx",
    ],
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_FormsOfOneText_Read
    numbered: &["t1", "t-1", "t/1"],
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
    no_date: &[
        "noon",
        "bad",
        "x",
        "b",
        "c",
        "c5",
        "heute",
        "HEUTE",
        "heutex",
        "to",
        "tod",
        "wo",
        "work",
        "monday",
        "tue",
        "tuesday",
        "wed",
        "friday",
        "yesterday",
        "morgen",
        "gestern",
        "sonnabend",
        "arbeitsdatumx",
        "ul",
        "ultimo",
        "ux",
        "true",
        "x 5",
        "heute 17:06",
        "t",
        "T",
        "today",
        "w",
        "workdate",
        "t 17:06",
        "w 05:06 PM",
        "?",
    ],
    no_time: &["noon", "x", "t"],
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValueUnderGlobalLanguage1031_GermanDayNames_Read
    numbered: &["d1"],
    closing: 'u',
};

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
    if words.no_date.contains(&t) {
        return Typed::NotEvaluated;
    }
    // BC reads `02/04/27 T`, which has no cell. `02/04/27 t` under 1031 is the only text with a T before a blank or the end.
    if time.split(' ').next().is_some_and(|w| w.eq_ignore_ascii_case("t")) {
        let measured = words.closing == 'u' && time == "t" && date_of(&digit_groups(date), f) == Some(Date::Whole);
        return if measured { Typed::NotEvaluated } else { Typed::NoCell };
    }
    if first.is_ascii_digit() {
        return digits_first(t, date, time, words, f);
    }
    if first.eq_ignore_ascii_case(&words.closing) {
        let closing = closing_date(&date[1..], time, words, f);
        if closing != Typed::Other {
            return closing;
        }
    }
    if words.numbered.iter().any(|w| w.eq_ignore_ascii_case(t)) {
        return Typed::NotModelled;
    }
    let day_word = words.days.iter().any(|w| starts(w, date));
    if (day_word || words.short_days.iter().any(|w| w.eq_ignore_ascii_case(date))) && has_cells(time, words) {
        return with_time(Date::Word, time);
    }
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValueUnderGlobalLanguage1031_DigitsRefused_AsUnder1033
    if t == "Feb 4 2027" {
        return Typed::Other;
    }
    Typed::NoCell
}

/// `after` and `time` follow the letter that asks for a closing date, `after` without a blank. A number of a day, six digits and
/// `m/d/y` are measured, and with a blank `c 5` alone
/// (corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_ClosingDateLetter_ClosingDateRefused,
/// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValueUnderGlobalLanguage1031_ClosingDateLetter_ClosingDateRefused).
fn closing_date(after: &str, time: &str, words: &Words, f: &ControlFormat) -> Typed {
    if after.is_empty() && matches!(time, "" | "5") {
        return Typed::Closing;
    }
    let english = words.closing == 'c';
    // `c1x`, `c020427x`
    let number = after.strip_suffix('x').filter(|_| english).unwrap_or(after);
    let slashes = matches!(after.split('/').collect::<Vec<_>>().as_slice(),
        [m, d, y] if digits(m, 1..=2) && digits(d, 1..=2) && (digits(y, 2..=2) || digits(y, 4..=4)));
    let measured = digits(number, 1..=2) || english && digits(number, 6..=6) || slashes;
    if !measured || !time.is_empty() {
        return Typed::Other;
    }
    match date_of(&digit_groups(number), f) {
        // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_ClosingDateLetterWithDayThatDoesNotExist_NotEvaluated
        Some(Date::Missing) if english && number == after && !digits(number, 6..=6) => Typed::NotEvaluated,
        Some(Date::DayAlone | Date::Digits | Date::Whole) => Typed::Closing,
        _ => Typed::Other,
    }
}

/// A text that starts with a digit.
fn digits_first(t: &str, date: &str, time: &str, words: &Words, f: &ControlFormat) -> Typed {
    let groups = digit_groups(date);
    if !has_cells(t, words) {
        // `02/04/27 jan` is measured, and no other name of a month after a whole date.
        let january = words.closing == 'c' && time == "jan" && date_of(&groups, f) == Some(Date::Whole);
        return if january { Typed::NotEvaluated } else { Typed::NoCell };
    }
    if date.chars().find(|c| !c.is_ascii_digit()) == Some(':') {
        return clock_first(t, date, time, &groups, f);
    }
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_HourWithoutDate_NotValid:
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
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_FormsOfOneText_Read: `2027-02-04Z`, `2027-02-04T17:06:00Z` and `2027-02-04-05` are read.
    if let Some((day, tail)) = date.split_at_checked(10)
        && iso_date(day)
        && (tail.ends_with('Z') || tail.strip_prefix('-').is_some_and(|h| digits(h, 2..=2)))
    {
        return Typed::NotModelled;
    }
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_YearInFront_NotValidExceptIso: `2027-02-04 T17:06` has the plain refusal. A day of three digits with a sign or a letter after it has no cell.
    let iso = iso_date(date);
    let one_long_day = groups.len() == 2 && groups[1].len() == 3;
    if one_long_day && date.ends_with(|c: char| !c.is_ascii_digit()) {
        return Typed::NoCell;
    }
    if iso && time.starts_with(['T', 't']) {
        return Typed::Other;
    }
    let parsed = if iso { Some(Date::Whole) } else { date_of(&groups, f) };
    match parsed {
        // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_FormsOfOneText_Read: BC reads `0230 5 6` and `1304 5`, and `2027 2 4` has the plain refusal. The years in between are not measured.
        // Three and four digits may be a year. The texts that raise have one clock (`1304 17:06`), one hour with PM (`0230 5 PM`) or PM alone.
        Some(Date::Missing) if digits(date, 3..=4) && !time.is_empty() => {
            let hour = time.strip_suffix("PM").map(str::trim_end);
            let raises = clock(time).is_some() && time.contains(':') || hour.is_some_and(|h| digits(h, 0..=2));
            match time.split(' ').all(|g| digits(g, 1..=2)) {
                _ if date.len() == 3 => Typed::NoCell,
                true if number(date) <= 1304 => Typed::NotModelled,
                true => Typed::Other,
                false if raises => Typed::NotEvaluated,
                false => Typed::NoCell,
            }
        }
        Some(Date::Missing) => Typed::NotEvaluated,
        Some(date) => with_time(date, time),
        None => Typed::Other,
    }
}

/// corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_TimeWithoutDate_NotValid: `5:06` is the 6th of May. A clock time that is no such date (`17:06`), or has AM or PM, has the plain refusal.
fn clock_first(t: &str, date: &str, time: &str, groups: &[&str], f: &ControlFormat) -> Typed {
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
        // `5:06 PM 5` and `25:00 A` have no cell.
        _ if !time.starts_with(|c: char| c.is_ascii_digit()) => {
            let measured = designator(time).is_some() && number(groups[0]) <= 23;
            if measured { Typed::Other } else { Typed::NoCell }
        }
        Some(day) if !missing => with_time(if day == Date::Whole { day } else { Date::Digits }, time),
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
fn with_time(date: Date, time: &str) -> Typed {
    if time.is_empty() || date != Date::Word && time.eq_ignore_ascii_case("z") {
        return Typed::NotModelled;
    }
    if let Some(half) = designator(time) {
        return match (date, half) {
            (Date::Word | Date::Digits, _) | (_, "p") | (Date::DayAndMonth, "am" | "pm") => Typed::NotEvaluated,
            _ => Typed::Other,
        };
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
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_FormsOfOneText_Read: `17:06 z`, `5:06 PM z`, `-5` and `+5` are read after a whole date.
    if date == Date::Whole && time.strip_prefix(['+', '-']).is_some_and(|h| digits(h, 1..=2)) {
        return Typed::NotModelled;
    }
    let time = match time.strip_suffix(['z', 'Z']) {
        Some(clock) if date == Date::Whole => clock.trim_end(),
        _ => time,
    };
    let half = runs(time).last().and_then(designator);
    let body = time.trim_end_matches(|c: char| c.is_alphabetic()).trim_end();
    if runs(body).next().is_some() || !body.starts_with(|c: char| c.is_ascii_digit()) {
        return Typed::NoCell;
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
    // corpus-pr2681:"TP DateTime Other Texts"/DateTimeControl_SetValue_TimeAfterShortDateThatDoesNotExist_PerDateForm:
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

/// Whether the cells have every word of `t`; if not, main's error stays.
fn has_cells(t: &str, words: &Words) -> bool {
    runs(t).all(|w| designator(w).is_some() || w.eq_ignore_ascii_case("z") || words.no_time.contains(&w))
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
