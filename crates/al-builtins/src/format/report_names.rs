//! The month and weekday names `<Month Text>` and `<Weekday Text>` show in a report whose trigger set
//! `CurrReport.Language`, for the names no pin has. Entry: `report_name`.

use super::{MONTHS_DE, MONTHS_FR, MONTHS_NL};
use crate::assumptions::{Assumption, hit};

const WEEKDAYS_DE: [&str; 7] = [
    "Montag",
    "Dienstag",
    "Mittwoch",
    "Donnerstag",
    "Freitag",
    "Samstag",
    "Sonntag",
];
const WEEKDAYS_FR: [&str; 7] = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"];
const WEEKDAYS_NL: [&str; 7] = [
    "maandag",
    "dinsdag",
    "woensdag",
    "donderdag",
    "vrijdag",
    "zaterdag",
    "zondag",
];

/// The name of `month` (`base` `Month Text`) or of `weekday` (`Weekday Text`, Monday = 0) in `language`, the report's own
/// language: every month in 1036 and 2067 and every weekday in 1031, 1036 and 2067 (assumption
/// `report-region-language-words`, which also marks a use). `None` for another base or language. A caller asks only after
/// the pinned names refused, so a pinned name stays a clean pass.
pub(crate) fn report_name(base: &str, language: i32, month: u32, weekday: i32) -> Option<&'static str> {
    let (months, weekdays) = match language {
        1031 => (&MONTHS_DE, &WEEKDAYS_DE),
        1036 => (&MONTHS_FR, &WEEKDAYS_FR),
        2067 => (&MONTHS_NL, &WEEKDAYS_NL),
        _ => return None,
    };
    let name = match base {
        "Month Text" => months.get(month.checked_sub(1)? as usize),
        "Weekday Text" => weekdays.get(usize::try_from(weekday).ok()?),
        _ => None,
    }?;
    hit(Assumption::ReportRegionLanguageWords).then_some(*name)
}
