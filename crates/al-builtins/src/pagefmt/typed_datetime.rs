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
/// a date the control reads alone, blanks and a text the Time control reads or refuses
/// (PageVariable_DateAndClock_AnyBlankCountAndDateForm, PageVariable_TimeBoundsAfterDate), a tab alone or no blank
/// between them, or a text without a date. `rest` is the text after the first blank of `t`.
///
/// Before the clock stand blanks, or one blank and one tab (PageVariable_DateAndClock_AnyBlankCountAndDateForm); every
/// other mix keeps `outcome`. The other date forms are measured with one blank and the clock `12.34`.
fn with_evaluate_clock(t: &str, date: &str, rest: &str, f: &ControlFormat, outcome: Typed) -> Typed {
    if !matches!(f.language, None | Some(1033)) {
        return outcome;
    }
    let time = match rest.strip_prefix('\t') {
        Some(after_tab) => after_tab,
        None => rest.trim_start_matches(' '),
    };
    if time.starts_with([' ', '\t']) {
        return outcome;
    }
    let measured = full_date(date) || short_date_before_clock(date) && rest == "12.34";
    let after_date = (measured && !time.is_empty()).then(|| date_day(date, f)).flatten();
    let read = match after_date {
        // The refusal wins over the outcome `not valid` that a longer spelling has. With four decimals it is that one.
        // Before `A` the refusal is another reader's (`02/04/27 13:00 A`).
        Some(_)
            if self::day(date, f).is_some()
                && refused_time_text(time)
                && shape(time) != "99:99:99.9999"
                && !time.ends_with(" A") =>
        {
            Some(Typed::NotEvaluated)
        }
        // Another reader's cell keeps its answer; the plain refusal is no cell.
        _ if !matches!(outcome, Typed::NotModelled | Typed::Other | Typed::NoCell) => None,
        Some(_) if shape(time) == "99:99:99.9999" => Some(Typed::NotValid),
        // The first moment of the calendar is the undefined DateTime (`1/1/0001 0`).
        Some(day) => {
            super::control_time(time, f).map(|c| Typed::Value(if (day, c) == (1, 1) { 0 } else { moment(day, c - 1) }))
        }
        // PageVariable_DateAndClock_NoBlankAndNoSuchDate.
        None if measured && matches!(self::day(date, f), Some((Day::DoesNotExist, _))) && !time.is_empty() => {
            Some(Typed::NotEvaluated)
        }
        None => tab_alone(t, f).or_else(|| glued(t, f)).or_else(|| without_date(t, f)),
    };
    // The plain refusal has the text of `not valid`: it stays, without the assumption.
    let Some(read) = read.filter(|r| (*r, outcome) != (Typed::NotValid, Typed::Other)) else {
        return outcome;
    };
    assume(Assumption::TestPageTypedClockText);
    read
}

/// The day of a date text the control reads alone.
fn date_day(date: &str, f: &ControlFormat) -> Option<i32> {
    match day(date, f) {
        Some((Day::Is(day), _)) => Some(day),
        Some(_) => None,
        None => short_date(date, f).flatten(),
    }
}

/// `m/d` (this year), `mmddyy` and `mmddyyyy` (PageVariable_DateAndClock_AnyBlankCountAndDateForm's header). `None`:
/// another form; `Some(None)`: no such date.
fn short_date(date: &str, f: &ControlFormat) -> Option<Option<i32>> {
    let parts = match shape(date).as_str() {
        "999999" | "99999999" => vec![&date[..2], &date[2..4], &date[4..]],
        "9/9" | "9/99" | "99/9" | "99/99" => date.split('/').collect(),
        _ => return None,
    };
    Some(month_day(&parts, f))
}

/// The day of month, day and, when given, year.
fn month_day(parts: &[&str], f: &ControlFormat) -> Option<i32> {
    let (m, d): (u32, u32) = (parts.first()?.parse().ok()?, parts.get(1)?.parse().ok()?);
    let year = match parts.get(2) {
        Some(y) => year_of(y)?,
        None => civil_from_day(f.today?).0,
    };
    let exists = (1..=12).contains(&m) && (1..=crate::iso::days_in_month(year, m)).contains(&d);
    exists.then(|| day_from_civil(year, m, d))
}

/// Month, day and a year of two or four digits between slashes, or an ISO date: the forms measured with every clock
/// text (PageVariable_DateAndClock_AnyBlankCountAndDateForm, PageVariable_DateAndClock_TabAlone).
fn full_date(date: &str) -> bool {
    shape(date) == "9999-99-99" || matches!(year_digits(date, '/'), Some(2 | 4))
}

/// The other date forms measured before a clock text: `m/d`, `mmddyy`, `mmddyyyy`, `t`, `w` and dash or dot dates
/// with a two-digit year (PageVariable_DateAndClock_AnyBlankCountAndDateForm's header).
fn short_date_before_clock(date: &str) -> bool {
    date.eq_ignore_ascii_case("t")
        || date.eq_ignore_ascii_case("w")
        || matches!(
            shape(date).as_str(),
            "999999" | "99999999" | "9/9" | "9/99" | "99/9" | "99/99"
        )
        || ['-', '.'].iter().any(|&sep| year_digits(date, sep) == Some(2))
}

/// The length of the year of month, day and year with `sep` between them.
fn year_digits(date: &str, sep: char) -> Option<usize> {
    match date.split(sep).collect::<Vec<_>>().as_slice() {
        [m, d, y] if digits(m, 1..=2) && digits(d, 1..=2) && digits(y, 1..=4) => Some(y.len()),
        _ => None,
    }
}

/// A date and a clock text with a tab alone between them (PageVariable_DateAndClock_TabAlone): a slash date keeps the
/// day and drops the clock text; after an ISO date nothing is read.
fn tab_alone(t: &str, f: &ControlFormat) -> Option<Typed> {
    let (date, time) = t.split_once('\t')?;
    let Some((Day::Is(day), _)) = full_date(date).then(|| self::day(date, f)).flatten() else {
        return None;
    };
    Some(match (date.contains('/'), shape(time).as_str()) {
        (true, "99.99" | "99.99." | "9999" | "99:99" | "99:99:99.999") => Typed::Value(moment(day, 0)),
        (false, "99:99" | "99:99:99.999") => Typed::NotValid,
        (true, "9:99 A") | (false, "99.99" | "99.99." | "9999" | "9:99 A") => Typed::NotEvaluated,
        _ => return None,
    })
}

/// A clock text that follows the year of a date with no blank (PageVariable_DateAndClock_NoBlankAndNoSuchDate and its
/// header): after a two-digit year the four digits are the year and the rest is dropped. After an ISO date or a
/// four-digit year the text is refused.
fn glued(t: &str, f: &ControlFormat) -> Option<Typed> {
    let form = shape(t);
    if form.starts_with("9999-99-99") && form[10..].starts_with('9') {
        return Some(Typed::NotEvaluated);
    }
    let (month_day, tail) = t.rsplit_once('/')?;
    match shape(tail).as_str() {
        "9999.99" | "9999.99." | "9999:99" | "9999:99:99.999" => {
            match self::day(&format!("{month_day}/{}", &tail[..4]), f)? {
                (Day::Is(day), _) => Some(Typed::Value(moment(day, 0))),
                _ => None,
            }
        }
        "999999.99" | "999999.99." | "999999:99" | "999999:99:99.999" | "999:99 A" | "99999:99 A" => {
            Some(Typed::NotEvaluated)
        }
        _ => None,
    }
}

/// The texts measured without a date (PageVariable_TimeBoundsWithoutDate and its header): the control reads a date,
/// and one or two digits are that day of the work date's month.
fn without_date(t: &str, f: &ControlFormat) -> Option<Typed> {
    if t.contains(':') {
        return colon_without_date(t, f);
    }
    Some(match shape(t).as_str() {
        "9" | "99" => {
            let (y, m, _) = civil_from_day(f.work_date?);
            match t
                .parse()
                .ok()
                .filter(|d| (1..=crate::iso::days_in_month(y, m)).contains(d))
            {
                Some(d) => Typed::Value(moment(day_from_civil(y, m, d), 0)),
                None => Typed::NotEvaluated,
            }
        }
        "99.99" | "99.99." => Typed::NotEvaluated,
        // Digits that are a date are not evaluated here.
        "9999" if month_day(&[&t[..2], &t[2..]], f).is_none() => Typed::NotEvaluated,
        "999999" if matches!(short_date(t, f), Some(None)) => Typed::NotEvaluated,
        _ => return None,
    })
}

/// A text with `:` and no date: out of the Time bounds it is not evaluated; else `:` separates the parts of a date, and
/// a text that is no date is not valid. With AM or PM a date is not evaluated. Zero parts beside others: not measured.
fn colon_without_date(t: &str, f: &ControlFormat) -> Option<Typed> {
    let (body, suffix) = match t.split_once(' ') {
        Some((body, x @ ("A" | "P" | "AM" | "PM"))) => (body, Some(x)),
        Some(_) => return None,
        None => (t, None),
    };
    if matches!(shape(body).as_str(), "99:99:99.999" | "99:99:99.9999") {
        return Some(Typed::NotValid);
    }
    let parts: Vec<&str> = body.split(':').collect();
    if !(2..=3).contains(&parts.len()) || !parts.iter().all(|p| digits(p, 1..=2)) {
        return None;
    }
    if refused_time_text(body) {
        return Some(Typed::NotEvaluated);
    }
    let zeros = parts.iter().filter(|p| p.bytes().all(|b| b == b'0')).count();
    let date = if zeros == 0 {
        month_day(&parts, f).map(|day| moment(day, 0))
    } else {
        None
    };
    Some(match (suffix, date) {
        (Some(_), _) if parts.len() != 2 => return None,
        // `AM` and `PM` spelled out are not valid; the one letter after a date is not evaluated.
        (Some("AM" | "PM"), _) => Typed::NotValid,
        (Some(_), Some(_)) => Typed::NotEvaluated,
        (Some(_), None) => Typed::NotValid,
        (None, Some(v)) => Typed::Value(v),
        (None, None) if zeros == 0 => Typed::NotValid,
        // `0:00`, `00:00`: today.
        (None, None) if zeros == 2 && parts.len() == 2 => Typed::Value(moment(f.today?, 0)),
        (None, None) => return None,
    })
}

/// `t` with every digit written `9`.
fn shape(t: &str) -> String {
    t.chars().map(|c| if c.is_ascii_digit() { '9' } else { c }).collect()
}

/// A clock text the Time control refuses with a measured message: an hour from 24 (from 13 before `A` or `P`), a minute
/// or second from 60, four decimals, or two dot groups closed by a dot (corpus-pr3118:"CTX Clock Route Tests",
/// TimeBounds). One or two digits are an hour; three, four or six digits are hour, minute and second.
pub(super) fn refused_time_text(time: &str) -> bool {
    let (body, last_hour) = match time.strip_suffix(" A").or_else(|| time.strip_suffix(" P")) {
        Some(body) => (body, 12),
        None => (time, 23),
    };
    if shape(body) == "99.99." {
        return true;
    }
    let (clock, decimals) = match body.rsplit_once('.') {
        Some((clock, decimals)) if clock.contains(':') => (clock, decimals),
        _ => (body, ""),
    };
    let parts: Vec<&str> = if clock.contains(':') {
        clock.split(':').collect()
    } else if let Some((h, m)) = clock.split_once('.') {
        vec![h, m]
    } else if digits(clock, 3..=4) {
        vec![&clock[..2], &clock[2..]]
    } else if digits(clock, 6..=6) {
        vec![&clock[..2], &clock[2..4], &clock[4..]]
    } else {
        vec![clock]
    };
    if parts.len() > 3 || !parts.iter().all(|p| digits(p, 1..=2)) {
        return false;
    }
    let over = |i: usize, p: &&str| p.parse::<u32>().is_ok_and(|n| n > if i == 0 { last_hour } else { 59 });
    decimals.len() > 3 || parts.iter().enumerate().any(|(i, p)| over(i, p))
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
                    "02/04/27T17:06",
                    "02/04/27x",
                    "5P",
                    "2/4",
                    "2/2027",
                    "02/04-27 05:06 PM",
                    "tod",
                    "mon 17:06",
                    "020427 1706",
                    "workdate 5 PM",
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

    /// The cells of corpus-pr3118:"CTX Clock Route Tests" for dates before a clock, tabs, no blank, bare texts and the
    /// bounds of the Time control.
    #[test]
    fn clock_texts_have_the_outcome_of_the_probe() {
        let at = |t: &str| stored(t);
        for date in ["03/05/25", "3/5/25", "03/05/2025", "2025-03-05"] {
            for blanks in [" ", "  ", "    ", "          ", " \t"] {
                assert_eq!(
                    at(&format!("{date}{blanks}12.34")),
                    "2025-03-05 12:34:00.000",
                    "{date}{blanks:?}"
                );
                assert_eq!(at(&format!("{date}{blanks}25:00")), "NotEvaluated", "{date}{blanks:?}");
                assert_eq!(at(&format!("{date}{blanks}12.34.")), "NotEvaluated", "{date}{blanks:?}");
            }
        }
        // Unmeasured separators and date forms keep the plain refusal.
        for text in [
            "03/05/25 \t\t12.34",
            "03/05/25 \t \t12.34",
            "03/05/25 \t 12.34",
            "03/05/25  \t12.34",
            "03/05/25\t 12.34",
            "03/05/25\t\t12.34",
            "3-5-25  12.34",
            "3-5-25 \t12.34",
            "t \t12.34",
            "today 12.34",
            "3-5-25\t12.34",
            "3.5.25\t12.34",
            "t\t1234",
            "w\t12.34",
            "03052025\t12.34",
        ] {
            assert!(
                matches!(at(text).as_str(), "Other" | "NotModelled" | "NoCell"),
                "{text:?} {}",
                at(text)
            );
        }
        for (want, texts) in [
            (
                "2025-03-05 00:00:00.000",
                &["03/05/25\t12.34", "03/05/25\t25:00", "03/05/2025\t12:34"][..],
            ),
            ("2512-03-05 00:00:00.000", &["03/05/2512.34", "03/05/2512:34"]),
            ("2525-03-05 00:00:00.000", &["03/05/2525:00"]),
            (
                "NotEvaluated",
                &[
                    "03/05/251234",
                    "03/05/255:06 P",
                    "03/05/202512:34",
                    "2025-03-0512.34",
                    "02/30/25 12.34",
                    "2025-02-30 12:34",
                    "03/05/25\t5:06 P",
                    "2025-03-05\t1234",
                    "03/05/25 24:00",
                    "03/05/25 12:60",
                    "24:00",
                    "12:60",
                    "13:75",
                    "2359",
                    "2400",
                    "235959",
                    "000000",
                    "5:06 P",
                ],
            ),
            // The plain refusal: `The date is not valid.`
            (
                "Other",
                &[
                    "12:59",
                    "23:59",
                    "12:34:59",
                    "0:30 A",
                    "12:00 AM",
                    "12:00 PM",
                    "23:59:59.999",
                ],
            ),
            ("2026-12-24 00:00:00.000", &["0:00", "00:00"]),
            ("2026-09-05 00:00:00.000", &["9:05"]),
            ("2026-01-02 00:00:00.000", &["1:2"]),
            ("2003-01-02 00:00:00.000", &["1:2:3"]),
            ("2027-01-09 00:00:00.000", &["9"]),
            ("2027-01-25 00:00:00.000", &["25"]),
            ("2026-05-06 00:00:00.000", &["5:06"]),
            (
                "2025-03-05 12:34:00.000",
                &["030525 12.34", "3-5-25 12.34", "3.5.25 12.34"],
            ),
            ("2026-03-05 12:34:00.000", &["3/5 12.34"]),
            ("2026-12-24 12:34:00.000", &["t 12.34"]),
            ("2027-01-28 12:34:00.000", &["w 12.34"]),
        ] {
            for text in texts {
                assert_eq!(at(text), want, "{text:?}");
            }
        }
        for text in [
            "0:00",
            "9:05",
            "1:2:3",
            "123",
            "0030",
            "23:59:59.999",
            "12:00 AM",
            "0:30 A",
        ] {
            assert!(!refused_time_text(text), "{text}");
        }
        for text in
            "24:00 24:01 25:00 99:99 12:60 13:75 23:60 12:34:60 24:00:00 2400 2360 1260 9999 24 25 59 60 240000 961 \
             24.00 12.60 13.75 99.99 23:59:59.9999"
                .split(' ')
                .chain(["13:00 P", "24 P", "12.34."])
        {
            assert!(refused_time_text(text), "{text}");
        }
    }
}
