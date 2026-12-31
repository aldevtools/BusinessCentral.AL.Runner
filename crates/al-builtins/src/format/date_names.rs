//! The month and weekday names of a Date in each language: the one table behind standard formats 4 and 7, the codes
//! `<Month Text>` and `<Weekday Text>`, and the long date of a format region.
//!
//! Entry points: `standard_month`, `code_name`, `closing_month_text`.

use super::region::long_month;
use super::{FormatCtx, civil_from_day, in_document, language_closing_letter, region_in_force};
use crate::assumptions::{Assumption, assume};
use crate::value::Value;

type Months = [&'static str; 12];
type Weekdays = [&'static str; 7];

pub(super) const MONTHS: Months = [
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
];
const MONTHS_SHORT: Months = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];
const WEEKDAYS: Weekdays = [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
];

// German, French and Spanish: corpus:"LT AX Language Formats"/Months_Format4_German, corpus:"LT AX Language Formats"/Months_Format7_German,
// corpus:"LT AX Language Formats"/Months_Format4_French, corpus:"LT AX Language Formats"/Months_Format7_French,
// corpus:"LT AX Language Formats"/Months_Format4_Spanish, corpus:"LT AX Language Formats"/Months_Format7_Spanish.
// Swiss German (2055) has the German names, Belgian (2060) and Swiss (4108) French the French ones:
// corpus:"LT Month Names Languages"/Months_German_Switzerland_2055, corpus:"LT Month Names Languages"/Months_French_Belgium_2060,
// corpus:"LT Month Names Languages"/Months_French_Switzerland_4108.
pub(super) const MONTHS_DE: Months = [
    "Januar",
    "Februar",
    "März",
    "April",
    "Mai",
    "Juni",
    "Juli",
    "August",
    "September",
    "Oktober",
    "November",
    "Dezember",
];
const MONTHS_DE_SHORT: Months = [
    "Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez.",
];
pub(super) const MONTHS_FR: Months = [
    "janvier",
    "février",
    "mars",
    "avril",
    "mai",
    "juin",
    "juillet",
    "août",
    "septembre",
    "octobre",
    "novembre",
    "décembre",
];
const MONTHS_FR_SHORT: Months = [
    "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc.",
];
const MONTHS_ES: Months = [
    "enero",
    "febrero",
    "marzo",
    "abril",
    "mayo",
    "junio",
    "julio",
    "agosto",
    "septiembre",
    "octubre",
    "noviembre",
    "diciembre",
];
const MONTHS_ES_SHORT: Months = [
    "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic",
];
// Dutch, the same in 2067 and 1043: corpus:"LT Month Names Languages"/Months_Dutch_Belgium_2067,
// corpus:"LT Month Names Languages"/Months_Dutch_1043.
const MONTHS_NL: Months = [
    "januari",
    "februari",
    "maart",
    "april",
    "mei",
    "juni",
    "juli",
    "augustus",
    "september",
    "oktober",
    "november",
    "december",
];
const MONTHS_NL_SHORT: Months = [
    "jan", "feb", "mrt", "apr", "mei", "jun", "jul", "aug", "sep", "okt", "nov", "dec",
];
// Austrian German: corpus:"LT Month Names Languages"/Months_German_Austria_3079.
const MONTHS_DE_AT: Months = [
    "Jänner",
    "Februar",
    "März",
    "April",
    "Mai",
    "Juni",
    "Juli",
    "August",
    "September",
    "Oktober",
    "November",
    "Dezember",
];
const MONTHS_DE_AT_SHORT: Months = [
    "Jän.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sep.", "Okt.", "Nov.", "Dez.",
];
// corpus:"LT Month Names Languages"/Months_Finnish_1035.
const MONTHS_FI: Months = [
    "tammikuuta",
    "helmikuuta",
    "maaliskuuta",
    "huhtikuuta",
    "toukokuuta",
    "kesäkuuta",
    "heinäkuuta",
    "elokuuta",
    "syyskuuta",
    "lokakuuta",
    "marraskuuta",
    "joulukuuta",
];
const MONTHS_FI_SHORT: Months = [
    "tammik.", "helmik.", "maalisk.", "huhtik.", "toukok.", "kesäk.", "heinäk.", "elok.", "syysk.", "lokak.",
    "marrask.", "jouluk.",
];
// Danish, Norwegian and Swedish, long names only: corpus:"LT Month Names Languages"/Months_Danish_1030,
// corpus:"LT Month Names Languages"/Months_Norwegian_1044, corpus:"LT Month Names Languages"/Months_Swedish_1053. The short names of
// format 7 are left out of those tests: Windows and Linux give different ones.
const MONTHS_DA: Months = [
    "januar",
    "februar",
    "marts",
    "april",
    "maj",
    "juni",
    "juli",
    "august",
    "september",
    "oktober",
    "november",
    "december",
];
const MONTHS_NB: Months = [
    "januar",
    "februar",
    "mars",
    "april",
    "mai",
    "juni",
    "juli",
    "august",
    "september",
    "oktober",
    "november",
    "desember",
];
const MONTHS_SV: Months = [
    "januari",
    "februari",
    "mars",
    "april",
    "maj",
    "juni",
    "juli",
    "augusti",
    "september",
    "oktober",
    "november",
    "december",
];

// corpus:"LT GL Month Weekday"/WeekdayText_German1031, corpus:"LT GL Month Weekday"/WeekdayText_French1036,
// corpus:"LT GL Month Weekday"/WeekdayText_Danish1030, corpus:"LT GL Month Weekday"/WeekdayText_Norwegian1044 (the Danish names),
// corpus:"LT GL Month Weekday"/WeekdayText_Swedish1053.
const WEEKDAYS_DE: Weekdays = [
    "Montag",
    "Dienstag",
    "Mittwoch",
    "Donnerstag",
    "Freitag",
    "Samstag",
    "Sonntag",
];
const WEEKDAYS_FR: Weekdays = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"];
const WEEKDAYS_DA: Weekdays = ["mandag", "tirsdag", "onsdag", "torsdag", "fredag", "lørdag", "søndag"];
const WEEKDAYS_SV: Weekdays = ["måndag", "tisdag", "onsdag", "torsdag", "fredag", "lördag", "söndag"];

/// Whether the texts are written in the language of `GlobalLanguage` alone, as the corpus files of this module measure them: no
/// report runs and no format region is in force.
fn session_language(ctx: &dyn FormatCtx) -> bool {
    !ctx.report_running() && ctx.region_unpinned().is_none() && region_in_force(ctx).is_none()
}

/// The month name that standard formats 4 and 7 (`standard`) write for month `m` in the language in force, `None` where it is
/// not pinned. English, German, French, Spanish and Dutch run in every context and length; the languages of
/// corpus:"LT Month Names Languages" only as measured there, in the session's language and with no `length`.
pub(super) fn standard_month(standard: i32, m: u32, length: i32, ctx: &dyn FormatCtx) -> Option<&'static str> {
    let names = match (ctx.language(), standard) {
        // Danish December runs in every context: corpus:"LT EL Evaluate Language"/EL_Date_DAN_1030 (`december 31, 2026`).
        (1030, 4) if m == 12 => &MONTHS_DA,
        // corpus:"LT AX Language Formats"/Months_Format4_English, corpus:"LT AX Language Formats"/Months_Format7_English.
        (1033, 4) => &MONTHS,
        (1033, 7) => &MONTHS_SHORT,
        (1031, 4) => &MONTHS_DE,
        (1031, 7) => &MONTHS_DE_SHORT,
        (1036, 4) => &MONTHS_FR,
        (1036, 7) => &MONTHS_FR_SHORT,
        (3082, 4) => &MONTHS_ES,
        (3082, 7) => &MONTHS_ES_SHORT,
        (1043 | 2067, 4) => &MONTHS_NL,
        (1043 | 2067, 7) => &MONTHS_NL_SHORT,
        // The long date of 25 December (corpus PR 2444 "LT RLN Tests" RLN_Alone*, `d4=`) and of 25 March in a report.
        (lang @ (2057 | 3079), 4)
            if matches!(m, 3 | 12)
                && length == 0
                && ctx.measured_report_language() == Some(lang)
                && region_in_force(ctx).is_none()
                && !ctx.report_columns_left_out() =>
        {
            assume(Assumption::ReportLanguageEveryStart);
            if lang == 2057 { &MONTHS } else { &MONTHS_DE_AT }
        }
        _ if length != 0 || !session_language(ctx) => return None,
        (1030, 4) => &MONTHS_DA,
        (1035, 4) => &MONTHS_FI,
        (1035, 7) => &MONTHS_FI_SHORT,
        (1044, 4) => &MONTHS_NB,
        (1053, 4) => &MONTHS_SV,
        (2055, 4) => &MONTHS_DE,
        (2055, 7) => &MONTHS_DE_SHORT,
        (2060 | 4108, 4) => &MONTHS_FR,
        (2060 | 4108, 7) => &MONTHS_FR_SHORT,
        (3079, 4) => &MONTHS_DE_AT,
        (3079, 7) => &MONTHS_DE_AT_SHORT,
        _ => return None,
    };
    names.get(m.checked_sub(1)? as usize).copied()
}

/// The languages of corpus:"LT GL Month Weekday" other than English, each with the names of `<Month Text>`
/// (corpus:"LT GL Month Weekday"/Months) and `<Weekday Text>` (corpus:"LT GL Month Weekday"/Weekdays).
fn code_names(language: i32) -> Option<(&'static Months, &'static Weekdays)> {
    Some(match language {
        1030 => (&MONTHS_DA, &WEEKDAYS_DA),
        1031 => (&MONTHS_DE, &WEEKDAYS_DE),
        1036 => (&MONTHS_FR, &WEEKDAYS_FR),
        1044 => (&MONTHS_NB, &WEEKDAYS_DA),
        1053 => (&MONTHS_SV, &WEEKDAYS_SV),
        _ => return None,
    })
}

/// The names measured in a report, with no width and no format region, for a language set alone (corpus PR 2444 "LT RLN Tests"
/// RLN_Alone*): December, January (`month`, `None` for the weekday) and Wednesday of 2057 and 3079, and Wednesday of 1031,
/// which a report under the session language 1031 writes too.
fn alone_name(
    v: &Value,
    language: i32,
    month: Option<u32>,
    weekday: usize,
    ctx: &dyn FormatCtx,
) -> Option<&'static str> {
    if !matches!(v, Value::Date(_, false)) || !ctx.report_running() || region_in_force(ctx).is_some() {
        return None;
    }
    let set = ctx.measured_report_language() == Some(language);
    let name = match (language, month) {
        (1031, None) if weekday == 2 => WEEKDAYS_DE[2],
        (2057, Some(m @ (1 | 12))) if set => MONTHS[m as usize - 1],
        (2057, None) if set && weekday == 2 => WEEKDAYS[2],
        (3079, Some(m @ (1 | 12))) if set => MONTHS_DE_AT[m as usize - 1],
        (3079, None) if set && weekday == 2 => WEEKDAYS_DE[2],
        _ => return None,
    };
    (!ctx.report_columns_left_out()).then_some(name)
}

/// The name that `<Month Text>` or `<Weekday Text>` (`base`; `width` `Some(N)` for `<Month Text,N>`, before the cut) shows of
/// `v`, a Date or DateTime in month `month` on `weekday` (Monday is 0).
pub(crate) fn code_name(
    v: &Value,
    base: &str,
    month: u32,
    weekday: usize,
    width: Option<usize>,
    ctx: &dyn FormatCtx,
) -> Result<&'static str, String> {
    let language = ctx.language();
    let is_month = base == "Month Text";
    let of = |(months, weekdays): (&'static Months, &'static Weekdays)| {
        if is_month {
            months[month as usize - 1]
        } else {
            weekdays[weekday]
        }
    };
    let refuse = |why: &str| {
        let width = width.map_or_else(String::new, |w| format!(",{w}"));
        Err(format!("{base}{width} in the language {language} ({why})"))
    };
    if width.is_none()
        && let Some(name) = alone_name(v, language, is_month.then_some(month), weekday, ctx)
    {
        assume(Assumption::ReportLanguageEveryStart);
        return Ok(name);
    }
    // March and Tuesday under a report document's pair, and in 2067 also without a region (corpus PR 3087).
    let march_or_tuesday =
        width.is_none() && matches!(v, Value::Date(_, false)) && if is_month { month == 3 } else { weekday == 1 };
    let document = march_or_tuesday
        && (region_in_force(ctx).is_some_and(|r| in_document(&r, ctx))
            || language == 2067 && ctx.measured_report_language() == Some(2067));
    let tuesday = match language {
        2067 | 1043 => Some("dinsdag"),
        2060 | 4108 => Some("mardi"),
        2055 => Some("Dienstag"),
        _ => None,
    };
    if document && let Some(tuesday) = tuesday {
        assume(Assumption::ReportDocumentCulturePairs);
        return match (is_month, long_month(language, month, true)) {
            (true, Some(name)) => Ok(name),
            (true, None) => refuse("the name is not pinned"),
            (false, _) => Ok(tuesday),
        };
    }
    match language {
        1033 => return Ok(of((&MONTHS, &WEEKDAYS))),
        // `december woensdag` as a report's language (corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067); no other name and no
        // width of them is pinned.
        2067 if width.is_none() && ctx.measured_report_language() == Some(2067) => {
            return match (is_month, month, weekday) {
                (true, 12, _) => Ok(MONTHS_NL[11]),
                (false, _, 2) => Ok("woensdag"),
                _ => refuse("the name is not pinned"),
            };
        }
        _ => {}
    }
    let Some(names) = code_names(language) else {
        return refuse("not pinned");
    };
    // The German month names (corpus:"LT PlT Session"/GlobalLanguage_SetAndRestore), Monday and Thursday
    // (corpus:"LT P144 Date Text Width"/P144_TextCodes_German) run on every value, in every width and context.
    if language == 1031 && (is_month || matches!(weekday, 0 | 3)) {
        return Ok(of(names));
    }
    if !matches!(v, Value::Date(_, false)) {
        return refuse("measured for a Date that is not a closing date");
    }
    let measured = if session_language(ctx) {
        // Each width is measured in each language, on both sides of the name's length (corpus:"LT GL Month Weekday"/Weekdays, the
        // lines `weekday` and `Sep 2`): the name of the language, then the cut every name takes.
        matches!(width, None | Some(1..=4 | 20))
    } else if is_month {
        // A report keeps the names that ran there before the others were added; the rest is not measured in one.
        matches!(month, 3 | 8) && matches!(width, None | Some(3))
    } else {
        matches!(weekday, 1 | 4) && matches!(width, None | Some(2))
    };
    if !measured {
        return refuse("the width, or the name in a report, is not measured");
    }
    Ok(of(names))
}

/// `Format(D, 0, '<Closing><Month Text>')` of a closing date in the languages of [`code_names`]: the language's closing letter,
/// then the month name, `Umarts` under 1030 (corpus:"LT GL Month Weekday"/Weekdays, the line `Format of a closing date`). `None`
/// for every other format string: the letter alone and beside other codes is not measured there.
pub(crate) fn closing_month_text(v: &Value, template: &str, ctx: &dyn FormatCtx) -> Option<String> {
    let Value::Date(day, true) = v else { return None };
    if template != "<Closing><Month Text>" || !session_language(ctx) {
        return None;
    }
    let (months, _) = code_names(ctx.language())?;
    let letter = language_closing_letter(ctx.language())?;
    let (_, m, _) = civil_from_day(*day);
    Some(format!("{letter}{}", months[m as usize - 1]))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::format::{day_from_civil, format_value};
    use crate::formatstr::format_with_string;

    struct In(i32, bool);
    impl FormatCtx for In {
        fn enum_name(&self, _: u32, _: i32) -> String {
            unreachable!()
        }
        fn language(&self) -> i32 {
            self.0
        }
        fn report_running(&self) -> bool {
            self.1
        }
    }

    /// The name of `code` on `day` of `year`-`month` under `language`; `dutch`: a report set it
    /// ([`FormatCtx::measured_report_language`]).
    fn name(code: &str, (y, m, d): (i32, u32, u32), language: i32, dutch: bool) -> Option<String> {
        struct Dutch(i32, bool);
        impl FormatCtx for Dutch {
            fn enum_name(&self, _: u32, _: i32) -> String {
                unreachable!()
            }
            fn language(&self) -> i32 {
                self.0
            }
            fn measured_report_language(&self) -> Option<i32> {
                self.1.then_some(self.0)
            }
        }
        let day = Value::Date(day_from_civil(y, m, d), false);
        format_with_string(&day, 0, code, &Dutch(language, dutch)).ok()
    }

    // corpus:"LT GL Month Weekday"/WeekdayText_German1031. A DateTime has Monday and Thursday only
    // (corpus:"LT P144 Date Text Width"/P144_TextCodes_German names them; a DateTime keeps what it had).
    #[test]
    fn german_weekday_names() {
        let german = |d| name("<Weekday Text>", (2027, 3, d), 1031, false).unwrap();
        assert_eq!(
            [15, 16, 17, 18].map(german),
            ["Montag", "Dienstag", "Mittwoch", "Donnerstag"]
        );
        let stamp = |d| Value::DateTime(i64::from(day_from_civil(2027, 3, d) - 1) * 86_400_000 + 1);
        let of_stamp = |d| format_with_string(&stamp(d), 0, "<Weekday Text>", &In(1031, false)).ok();
        assert_eq!(of_stamp(15).unwrap(), "Montag");
        assert_eq!(of_stamp(16), None);
    }

    // corpus PR 2444 "LT RLN Tests" RLN_AloneRun_*: December, January and Wednesday of a language set alone, and nothing else;
    // none of them in a report whose columns the runner leaves out.
    #[test]
    fn names_of_a_language_set_alone() {
        struct Alone(i32, bool);
        impl FormatCtx for Alone {
            fn enum_name(&self, _: u32, _: i32) -> String {
                unreachable!()
            }
            fn language(&self) -> i32 {
                self.0
            }
            fn measured_report_language(&self) -> Option<i32> {
                Some(self.0)
            }
            fn report_running(&self) -> bool {
                true
            }
            fn report_columns_left_out(&self) -> bool {
                self.1
            }
        }
        let of = |code: &str, (y, m, d), language, left_out| {
            let day = Value::Date(day_from_civil(y, m, d), false);
            format_with_string(&day, 0, code, &Alone(language, left_out)).ok()
        };
        let wed_dec = (2024, 12, 25);
        for (language, december, january, wednesday) in [
            (2057, "December", "January", "Wednesday"),
            (3079, "Dezember", "J\u{E4}nner", "Mittwoch"),
        ] {
            assert_eq!(of("<Month Text>", wed_dec, language, false).unwrap(), december);
            assert_eq!(of("<Month Text>", (2024, 1, 5), language, false).unwrap(), january);
            assert_eq!(of("<Weekday Text>", wed_dec, language, false).unwrap(), wednesday);
            assert_eq!(of("<Month Text>", (2024, 4, 13), language, false), None);
            assert_eq!(of("<Weekday Text>", (2024, 12, 26), language, false), None);
            assert_eq!(of("<Month Text>", wed_dec, language, true), None);
        }
        assert_eq!(of("<Weekday Text>", wed_dec, 1031, false).unwrap(), "Mittwoch");
        assert_eq!(of("<Weekday Text>", wed_dec, 1031, true), None);
    }

    // corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067: Dutch December and Wednesday as a report's language. March and Tuesday
    // are `maart dinsdag` for 5 March 2024 (corpus PR 3087, `Docs_LanguageOnly`). The other months and days, and 2067 that is not
    // a report's language, are refused.
    #[test]
    fn dutch_names_that_are_pinned() {
        let wed_dec = (2024, 12, 25);
        assert_eq!(name("<Month Text>", wed_dec, 2067, true).unwrap(), "december");
        assert_eq!(name("<Weekday Text>", wed_dec, 2067, true).unwrap(), "woensdag");
        assert_eq!(name("<Month Text>", (2024, 3, 5), 2067, true).unwrap(), "maart");
        assert_eq!(name("<Weekday Text>", (2024, 3, 5), 2067, true).unwrap(), "dinsdag");
        assert_eq!(name("<Weekday Text>", (2024, 12, 23), 2067, true), None);
        assert_eq!(name("<Month Text>", (2024, 4, 13), 2067, true), None);
        assert_eq!(name("<Month Text,3>", wed_dec, 2067, true), None);
        assert_eq!(name("<Month Text>", wed_dec, 2067, false), None);
        assert_eq!(name("<Weekday Text>", wed_dec, 2067, false), None);
    }

    // The same call in the session and in a running report, which no corpus test reaches.
    #[test]
    fn a_running_report_keeps_only_the_names_it_had() {
        let date = |m, d| Value::Date(day_from_civil(2024, m, d), false);
        let picture = |v: &Value, p: &str, report| format_with_string(v, 0, p, &In(1030, report)).ok();
        assert_eq!(picture(&date(1, 15), "<Month Text>", false).unwrap(), "januar");
        assert_eq!(picture(&date(1, 15), "<Month Text>", true), None);
        assert_eq!(picture(&date(3, 15), "<Month Text,3>", true).unwrap(), "mar");
        assert_eq!(picture(&date(3, 15), "<Month Text,4>", true), None);
        assert_eq!(picture(&date(3, 15), "<Weekday Text,2>", true).unwrap(), "fr");
        assert_eq!(picture(&date(3, 15), "<Weekday Text,3>", true), None);
        assert_eq!(picture(&date(3, 13), "<Weekday Text>", true), None);
        let closing = Value::Date(day_from_civil(2024, 3, 15), true);
        assert_eq!(picture(&closing, "<Closing><Month Text>", false).unwrap(), "Umarts");
        assert_eq!(picture(&closing, "<Closing><Month Text>", true), None);
        let four = |m, report| format_value(&date(m, 15), 0, 4, &In(1030, report)).ok();
        assert_eq!(four(1, false).unwrap(), "januar 15, 2024");
        assert_eq!(four(1, true), None);
        assert_eq!(four(12, true).unwrap(), "december 15, 2024");
    }
}
