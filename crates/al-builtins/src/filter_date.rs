//! Date and DateFormula filter texts that are words: the letters, `T`, `W`, `today`, short digit forms.

use crate::filter::{DATE_CONTEXT, FilterExpr, INVALID_DATE, tuesday_of_iso_week};
use crate::value::Value;

/// A Date filter text that is one of the letters `M`, `D`, `CM` or `Y` alone, in an English session
/// (corpus:"LT AD Date Filter Letters", five work dates): `M` is the Monday of the week of the
/// work date and `D` the work date; `CM` is the last day of the month of Today; `Y` runs from the work date to the end of its year
/// when that is the year of Today (the work date 2026-01-01). `Y` in another year is refused: it gave `01/01/27..12/31/9999` for
/// the work date 2030-05-15, which no rule the corpus pins explains.
pub(crate) fn date_letter_filter(t: &str) -> Option<Result<FilterExpr, String>> {
    if !matches!(t, "M" | "D" | "CM" | "Y") {
        return None;
    }
    let c = DATE_CONTEXT.with(std::cell::Cell::get).filter(|c| c.language == 1033)?;
    let date = |d: i32| Value::Date(d, false);
    let (wy, _, _) = crate::format::civil_from_day(c.work_date);
    Some(Ok(match t {
        // 2024-01-01 was a Monday.
        "M" => FilterExpr::Eq(date(
            c.work_date - (c.work_date - crate::format::day_from_civil(2024, 1, 1)).rem_euclid(7),
        )),
        "D" => FilterExpr::Eq(date(c.work_date)),
        "CM" => {
            let (y, m, _) = crate::format::civil_from_day(c.today);
            FilterExpr::Eq(date(crate::format::day_from_civil(
                y,
                m,
                crate::iso::days_in_month(y, m),
            )))
        }
        _ if let Some((start, end)) = c.fiscal_year => FilterExpr::Range(Some(date(start)), Some(date(end))),
        _ if crate::format::civil_from_day(c.today).0 == wy => FilterExpr::Range(
            Some(date(c.work_date)),
            Some(date(crate::format::day_from_civil(wy, 12, 31))),
        ),
        _ => {
            return Some(Err(
                "the Date filter letter `Y` with a work date outside the year of Today (not pinned)".to_string(),
            ));
        }
    }))
}

/// `T-D` (0) and `T-1D` to `T-7D` (n): the texts that stand for a Tuesday of an ISO week ([`tuesday_of_iso_week`]).
fn t_weeks(t: &str) -> Option<i32> {
    let n = t.strip_prefix("T-")?.strip_suffix('D')?;
    match n {
        "" => Some(0),
        _ if n.len() == 1 => n.parse().ok().filter(|w| (1..=7).contains(w)),
        _ => None,
    }
}

/// The value of one Date filter text, or the error: `INVALID_DATE` and the text for a German session or an English text of a
/// shape the corpus pins as invalid, a refusal otherwise.
pub(crate) fn date_filter_value(t: &str) -> Result<Value, String> {
    let ctx = DATE_CONTEXT.with(std::cell::Cell::get);
    let german = ctx.is_some_and(|c| c.language == 1031);
    let english = ctx.is_some_and(|c| c.language == 1033);
    let needs_session =
        || format!("text filter value `{t}` for Date: the session's dates are not known here (not pinned)");
    match t {
        "T" | "t" => return ctx.map(|c| Value::Date(c.today, false)).ok_or_else(needs_session),
        "W" | "w" => return ctx.map(|c| Value::Date(c.work_date, false)).ok_or_else(needs_session),
        _ if english && ctx.is_some() && t_weeks(t).is_some() => {
            let week = t_weeks(t).unwrap_or(0);
            return Ok(Value::Date(
                tuesday_of_iso_week(ctx.map_or(0, |c| c.work_date), week),
                false,
            ));
        }
        "CD" if english => return ctx.map(|c| Value::Date(c.today, true)).ok_or_else(needs_session),
        "cd" | "0D" if english => return ctx.map(|c| Value::Date(c.today, false)).ok_or_else(needs_session),
        _ => {}
    }
    // The words for today and the work date, in any case, and `*` (P81DateFilters.al:SetFilter_Date_OtherKeywordLetters
    // `TODAY`, `Today`, `WORKDATE`; SetFilter_Date_InvalidTexts `*`).
    if english {
        if t.eq_ignore_ascii_case("today") || t == "*" {
            return ctx.map(|c| Value::Date(c.today, false)).ok_or_else(needs_session);
        }
        if t.eq_ignore_ascii_case("workdate") {
            return ctx.map(|c| Value::Date(c.work_date, false)).ok_or_else(needs_session);
        }
    }
    // The dotted spelling reads like the slashed one in German: `1.1.2027` is the first of January, `17.01.27` has no month 17.
    let slashed;
    // In an English session `03.01.2020` reads as `03/01/2020` too (corpus:"LT RcA SetFilter"/SetFilter_Decimal_Date_Boolean_Option_Enum, SetFilter_Decimal_Date_
    // Boolean_Option_Enum `dateDotted`); pinned for two digits, two digits and four digits only.
    let english_dotted = english && {
        let p: Vec<&str> = t.split('.').collect();
        p.len() == 3
            && [2, 2, 4]
                .iter()
                .zip(&p)
                .all(|(n, x)| x.len() == *n && x.bytes().all(|b| b.is_ascii_digit()))
    };
    let text = if (german && !t.contains('/') && t.matches('.').count() == 2) || english_dotted {
        slashed = t.replace('.', "/");
        slashed.as_str()
    } else {
        t
    };
    if let Some(v) = crate::evaluate::read_text(&crate::value::RtType::Date, text) {
        return Ok(v);
    }
    // Dashes read like slashes in an English session when the year has four digits (corpus:"LT P81 Date Filters"/SetFilter_Date_InvalidTexts
    // `01-01-2026`), and with two-digit numbers throughout (corpus:"LT DTF Tests":
    // GetRange_DateTextForms_English `separators_short_year` `02-01-26`, GetRange_DayAboveTwelve_English `mm_dd_yy_separators`).
    let dashed_short = t.split('-').count() == 3
        && t.split('-')
            .all(|p| p.len() == 2 && p.bytes().all(|b| b.is_ascii_digit()));
    if english {
        let b = text.as_bytes();
        if (b.len() == 10
            && b[2] == b'-'
            && b[5] == b'-'
            && b.iter()
                .enumerate()
                .all(|(i, c)| i == 2 || i == 5 || c.is_ascii_digit()))
            || dashed_short
        {
            if let Some(v) = crate::evaluate::read_text(&crate::value::RtType::Date, &text.replace('-', "/")) {
                return Ok(v);
            }
        }
    }
    // Six digits read as month, day, year in an English or a German session: `020126` is 2026-02-01 and `040126` is 2026-04-01
    // (corpus:"LT RMM Range MinMax Types"/GetRange_Date_Record_Closed, corpus:"LT RMM Range MinMax Types"/GetRange_Date_FieldRef_Closed, corpus:"LT RMM Range MinMax Types"/GetRange_Date_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Date_FieldRef_Open, filters of a Date field; corpus:"LT DTF Tests":
    // GetRange_SixDigits_German). Eight digits read the same way with a four-digit year in both (corpus:"LT DTF Tests":
    // GetRange_SixDigits_German `eight_digits`); seven digits in an English session (corpus:"LT P81 Date Filters"/SetFilter_Date_RangeForms
    // `01012026`, SetFilter_Date_InvalidTexts `0101202`).
    let digits_only = text.bytes().all(|b| b.is_ascii_digit());
    if (english || german) && digits_only {
        match text.len() {
            6 => {
                let spelled = format!("{}/{}/{}", &text[0..2], &text[2..4], &text[4..6]);
                if let Some(v) = crate::evaluate::read_text(&crate::value::RtType::Date, &spelled) {
                    return Ok(v);
                }
            }
            7 | 8 if english || text.len() == 8 => {
                let (m, d, y): (u32, u32, i32) = (
                    text[0..2].parse().unwrap_or(0),
                    text[2..4].parse().unwrap_or(0),
                    text[4..].parse().unwrap_or(0),
                );
                if (1..=12).contains(&m) && y >= 1 && d >= 1 && d <= crate::iso::days_in_month(y, m) {
                    return Ok(Value::Date(crate::format::day_from_civil(y, m, d), false));
                }
            }
            _ => {}
        }
    }
    // Four digits are month and day, the year is the work date's (corpus:"LT DTF Tests"/GetRange_DateTextForms_English
    // `four_digits` 0201 with work date 2031 gives 2031-02-01, GetRange_FourDigits_OtherWorkDate with 2038 gives 2038; German
    // :GetRange_SixDigits_German `four_digits`; `0113` reads, `1301` does not).
    if (english || german) && text.len() == 4 && digits_only {
        if let Some(c) = ctx {
            let year = crate::format::civil_from_day(c.work_date).0;
            let spelled = format!("{}/{}/{year:04}", &text[0..2], &text[2..4]);
            if let Some(v) = crate::evaluate::read_text(&crate::value::RtType::Date, &spelled) {
                return Ok(v);
            }
        } else {
            return Err(needs_session());
        }
    }
    // A month and a day without a year, and slash forms with impossible numbers (`date_filter_forms`).
    if let Some(c) = ctx.filter(|_| english)
        && let Some(read) = crate::date_filter_forms::english_date(text, c.work_date)
    {
        return read.map_err(|()| format!("{INVALID_DATE}{t}"));
    }
    // The texts the corpus pins as invalid: a number of 4 to 8 digits that is no date, `0`, a text with a letter no
    // date formula uses (corpus:"LT P81 Date Filters"/SetFilter_Date_InvalidTexts, EmptyAndZeroForms `0`, `000000`), and three two-digit
    // numbers split by dashes (corpus:"LT DTF Tests"/GetRange_DayAboveTwelve_English `dd_mm_yy_separators`).
    let invalid_shape = (digits_only && matches!(text.len(), 4..=8))
        || dashed_short
        || text == "0"
        || text
            .chars()
            .any(|c| c.is_ascii_alphabetic() && !"CDMQTWY".contains(c.to_ascii_uppercase()));
    if german || (english && invalid_shape) {
        return Err(format!("{INVALID_DATE}{t}"));
    }
    Err(format!(
        "text filter value `{t}` for Date: no form pinned for this language (formulas and other region formats are not pinned, docs/probes-needed.md)"
    ))
}

/// A DateFormula filter value of one step without brackets: digits and an upper-case unit (`1M`, `10D`).
pub(crate) fn date_formula_step(t: &str) -> bool {
    let digits = t.trim_end_matches(['D', 'W', 'M', 'Q', 'Y']);
    t.len() == digits.len() + 1 && !digits.is_empty() && digits.bytes().all(|c| c.is_ascii_digit())
}
