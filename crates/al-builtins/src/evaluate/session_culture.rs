//! The measured de-DE cells of `Evaluate` (ADR-012 amendment 2026-12-08, al-runner issue 10456): the texts a real
//! Business Central de-DE session produced between 2026-12-08 and 2026-12-12, in the shapes of
//! `docs/probes-needed.md` rows `session-culture-de-evaluate-*`. A cell no probe measured refuses through
//! [`crate::culture`]; the cells a probe measured and no culture changes (a Char, an Integer, a BigInteger, a Guid, a
//! DateFormula, and the measured Option cells of `session_culture_option`) take the en-US reader.

use super::{Parsed, Value, decimal};
use crate::culture::{self, CultureBuiltin};
use crate::native::Signal;
use rust_decimal::Decimal;

/// `Evaluate` into `target` in `culture`: `None` where the target does not depend on the culture (a Text, a Code, a
/// Boolean, a Guid, an Enum, ...), so the caller takes its own path. A number of ASCII digits with an optional sign is
/// culture-free; every other text of a number or a date asks the culture owner, which serves the measured cells and
/// refuses the rest.
pub(super) fn read(
    culture: &str,
    language: i32,
    text: &str,
    number: i64,
    target: &Value,
    ret_used: bool,
    variable_option: bool,
) -> Option<Result<Parsed, Signal>> {
    use crate::culture::{CultureBuiltin as B, measured, refusal_named};
    use crate::describe::Describe;
    // The culture-free targets keep the en-US path (measured in a de-DE session on 2026-12-09): a Char, an Integer,
    // a BigInteger and a Guid. `None` hands the target back to the caller's own reader.
    if matches!(
        target,
        Value::Char(_) | Value::Integer(_) | Value::BigInteger(_) | Value::Guid(_) | Value::DateFormula(_)
    ) {
        crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateCultureFree);
        return None;
    }
    // The Option cells a de-DE session measured (2026-12-12) keep the Option readers; every other Option cell and
    // every platform option refuses (`session_culture_option`). The culture owner decides which cultures and the
    // session language decides which word list a probe measured: the cells were read with GlobalLanguage 1031 at
    // session start, so a changed language or another culture refuses before the Option reader runs (review round 4).
    if let Value::Option(_, members) = target {
        if !measured(CultureBuiltin::EvaluateOption, culture) || language != 1031 {
            return Some(culture::refuse(CultureBuiltin::EvaluateOption, culture));
        }
        if super::session_culture_option::measured_cell(text, members, number, ret_used, variable_option) {
            crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateOption);
            return None;
        }
        return Some(Err(refusal_named(
            &format!("Evaluate into {}", target.describe()),
            culture,
        )));
    }
    let builtin = match target {
        Value::Decimal(_) => B::EvaluateDecimal,
        Value::Date(..) => B::EvaluateDate,
        Value::Time(_) => B::EvaluateTime,
        Value::DateTime(_) => B::EvaluateDateTime,
        // Every other target refuses under a culture: no probe measured it there.
        _ => {
            return Some(Err(refusal_named(
                &format!("Evaluate into {}", target.describe()),
                culture,
            )));
        }
    };
    if !measured(builtin, culture) {
        return Some(culture::refuse(builtin, culture));
    }
    // No probe measured a non-zero format number for a Decimal, a Date, a Time or a DateTime in the culture (review
    // round 2); the check comes before the Decimal's culture-free digits path.
    if number != 0
        && matches!(
            builtin,
            B::EvaluateDecimal | B::EvaluateDate | B::EvaluateTime | B::EvaluateDateTime
        )
    {
        return Some(culture::refuse(builtin, culture));
    }
    Some(match builtin {
        B::EvaluateDecimal => {
            // A number of ASCII digits with an optional sign is culture-free and reads as everywhere; the cell is not
            // yet in a probe, so it carries the de-DE entry and is flagged (review point 7). The measured number is 0,
            // so the en-US reader takes it with that one.
            if culture_free_number(text) {
                crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateDecimal);
                decimal(text, 0)
            } else {
                de_decimal(culture, text)
            }
        }
        B::EvaluateDate => de_date(culture, text),
        B::EvaluateTime => de_time(culture, text),
        B::EvaluateDateTime => de_datetime(culture, text),
        _ => unreachable!(),
    })
}

/// The measured de-DE Decimal texts (format 0): `-0,5`, `0,5`, `12,5`, `125`, `1.234,5` (the point is the group
/// separator and is dropped), `1,5e3`, `+0,5`, `0.5` (5) and `-0.5` (-5). `1,5.5` is the measured error: with the result
/// used it is false and leaves the pinned German Decimal text as the last error, and as a statement it raises that
/// text (measured 2026-12-08; corpus:"LT P175 Eval Dec De"/P175_De_StatementErrorText). Every other form refuses.
fn de_decimal(culture: &str, text: &str) -> Result<Parsed, Signal> {
    // The corpus-pinned German Decimal error text (corpus:"LT P175 Eval Dec De"/P175_De_StatementErrorText).
    let rejected = || {
        crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateDecimal);
        crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateErrorTexts);
        Ok(Parsed::RejectedLastError(
            format!("Der Wert \u{201e}{text}\u{201c} kann nicht in Typ Decimal ausgewertet werden."),
            "Evaluate",
        ))
    };
    match de_decimal_value(text) {
        Some(Ok(d)) => {
            crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateDecimal);
            Ok(Parsed::Value(Value::Decimal(d)))
        }
        // `1,5.5`: the measured error.
        Some(Err(())) => rejected(),
        // A text outside the measured number shapes refuses; no probe measured a Decimal error text for it.
        None => Err(culture::refusal(CultureBuiltin::EvaluateDecimal, culture)),
    }
}

/// The de-DE Decimal number text of the measured `Evaluate` cells (2026-12-08), which a filter text reads alike: an
/// optional sign, digit groups joined by the point as the group separator, the comma as the decimal separator and an
/// optional exponent. `None` for a text that is no such number, `Some(Err(()))` for `1,5.5`, the measured error.
pub(crate) fn de_decimal_value(text: &str) -> Option<Result<Decimal, ()>> {
    let (mantissa, exp) = match text.find(['e', 'E']) {
        Some(i) => {
            let (m, e) = text.split_at(i);
            let e = &e[1..];
            let digits = e.strip_prefix(['+', '-']).unwrap_or(e);
            if digits.is_empty() || !digits.bytes().all(|b| b.is_ascii_digit()) {
                return None;
            }
            (m, Some(e))
        }
        None => (text, None),
    };
    let plus = mantissa.starts_with('+');
    let (sign, body) = match mantissa.strip_prefix('-') {
        Some(rest) => ("-", rest),
        None => ("", mantissa.strip_prefix('+').unwrap_or(mantissa)),
    };
    let (int, frac) = match body.split_once(',') {
        Some((i, f)) => (i, Some(f)),
        None => (body, None),
    };
    // The integer part must be a numeric mantissa first (digits joined by the group point). A currency prefix or any
    // other character is no mantissa, so the text refuses instead of taking the measured malformed-number error.
    let int_digits: String = int.chars().filter(|c| *c != '.').collect();
    if int_digits.is_empty() || !int_digits.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    if let Some(f) = frac {
        // `1,5.5`: the one measured error shape (digits, comma, one digit, point, digits, no sign, grouping point or
        // exponent). Any other fractional shape refuses (unmeasured).
        if let Some((a, b)) = f.split_once('.') {
            let measured = exp.is_none()
                && !plus
                && sign.is_empty()
                && !int.is_empty()
                && int.bytes().all(|b| b.is_ascii_digit())
                && a.len() == 1
                && a.bytes().all(|b| b.is_ascii_digit())
                && !b.is_empty()
                && b.bytes().all(|b| b.is_ascii_digit());
            return measured.then_some(Err(()));
        }
        if f.is_empty() || !f.bytes().all(|b| b.is_ascii_digit()) {
            return None;
        }
    }
    let int = int_digits;
    let mut s = format!("{sign}{int}");
    if let Some(f) = frac {
        s.push('.');
        s.push_str(f);
    }
    if let Some(e) = exp {
        s.push('e');
        s.push_str(e);
    }
    s.parse::<Decimal>().ok().map(Ok)
}

/// The measured de-DE Date texts: `31.12.2024`, `31-12-2024`, `2024-12-31`, `12/31/2024` and `31/12/2024` for
/// 2024-12-31, the dotted two-digit-year forms of `dotted_two_digit_year`. A slash date whose day and month are both at
/// most 12 is ambiguous and refuses; so does every other form (the measured `T`, `W` and `C12/31/24` errors have no
/// corpus-pinned German text).
fn de_date(culture: &str, text: &str) -> Result<Parsed, Signal> {
    crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateTemporal);
    let Some((y, m, d)) = date_parts(text).or_else(|| dotted_two_digit_year(text)) else {
        // A date-shaped and time-shaped text whose date part does not resolve raises the same German Date text with
        // the full input (measured 2026-12-09); a valid date with a time part stays refused (not measured).
        if let Some((date, time)) = text.split_once(' ')
            && date_parts(date).is_some_and(|(y, m, d)| valid(y, m, d).is_none())
            && time_parts(time).is_some()
        {
            crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateErrorTexts);
            return Ok(Parsed::RejectedLastError(date_error_text(text), "Evaluate"));
        }
        return Err(culture::refusal(CultureBuiltin::EvaluateDate, culture));
    };
    let Some((y, m, d)) = valid(y, m, d) else {
        // The measured de-DE Date error text (2026-12-09, not corpus-pinned).
        crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateErrorTexts);
        // With the result used, Evaluate answers false and leaves this text as the last error; as a statement it
        // raises (the same semantics as the en-US Date error).
        return Ok(Parsed::RejectedLastError(date_error_text(text), "Evaluate"));
    };
    Ok(Parsed::Value(Value::Date(
        crate::format::day_from_civil(y, m, d),
        false,
    )))
}

/// The German Date error text of a rejected input, as measured (2026-12-09, not corpus-pinned).
fn date_error_text(text: &str) -> String {
    format!(
        "Das Format Date \u{201e}{text}\u{201c} stimmt nicht mit den Datumseinstellungen Ihres Ger\u{e4}ts \u{fc}berein.\\Stellen Sie sicher, dass Tag, Monat und Jahr die richtige Reihenfolge aufweisen und das richtige Trennzeichen verwendet wird (z. b. - oder /). Alternativ k\u{f6}nnen Sie das Format \u{201e}jjjj-mm-tt\u{201c} verwenden."
    )
}

/// Year, month and day of a measured de-DE date text.
fn date_parts(text: &str) -> Option<(i32, u32, u32)> {
    let parts = |sep: char| -> Option<[&str; 3]> {
        let v: Vec<&str> = text.split(sep).collect();
        v.try_into().ok()
    };
    let num = |s: &str| {
        s.parse::<i32>()
            .ok()
            .filter(|_| !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()))
    };
    if let Some([d, m, y]) = parts('.') {
        if !year4(y) {
            return None;
        }
        return Some((num(y)?, num(m)? as u32, num(d)? as u32));
    }
    if let Some([a, b, c]) = parts('-') {
        // 2024-12-31 is the ISO form measured; anything else is day-month-year.
        return if a.len() == 4 {
            Some((num(a)?, num(b)? as u32, num(c)? as u32))
        } else if year4(c) {
            Some((num(c)?, num(b)? as u32, num(a)? as u32))
        } else {
            None
        };
    }
    if let Some([a, b, c]) = parts('/') {
        if !year4(c) {
            return None;
        }
        let (a, b, y) = (num(a)?, num(b)?, num(c)?);
        return if a > 12 {
            Some((y, b as u32, a as u32))
        } else if b > 12 {
            Some((y, a as u32, b as u32))
        } else {
            None
        };
    }
    None
}

/// The measured date texts carry the year with four digits.
fn year4(s: &str) -> bool {
    s.len() == 4 && s.bytes().all(|b| b.is_ascii_digit())
}

/// A measured dotted date with a one- or two-digit year (`01.10.22`, `1.10.22`, `1.1.22`, `01.10.2`): day, month and
/// year with the year pivoting at 50 (`00` is 2000, `49` is 2049, `50` is 1950, `99` is 1999). A dotted date with an
/// invalid value (`31.02.22`) is read by the caller as the measured error. The width combinations are those the
/// assumption names: a two-digit year with a one- or two-digit day and month, and a one-digit year only with a
/// two-digit day and month (`01.10.2`); any other width refuses (review round 4). The measured two-digit-year dash and
/// slash forms (`01-10-22`, `01/10/22`) refuse, and so does a three-digit year (`01.10.022`).
fn dotted_two_digit_year(text: &str) -> Option<(i32, u32, u32)> {
    let [d, m, y]: [&str; 3] = text.split('.').collect::<Vec<_>>().try_into().ok()?;
    let num = |s: &str, lo: usize, hi: usize| {
        (s.len() >= lo && s.len() <= hi && s.bytes().all(|b| b.is_ascii_digit()))
            .then(|| s.parse::<u32>().ok())
            .flatten()
    };
    let (d, m, y) = if y.len() == 2 {
        (num(d, 1, 2)?, num(m, 1, 2)?, num(y, 2, 2)?)
    } else if y.len() == 1 {
        (num(d, 2, 2)?, num(m, 2, 2)?, num(y, 1, 1)?)
    } else {
        return None;
    };
    let year = (if y < 50 { 2000 + y } else { 1900 + y }) as i32;
    Some((year, m, d))
}

/// A valid calendar date: the year with the four digits the measurement used, month 1 to 12, day within the month.
fn valid(y: i32, m: u32, d: u32) -> Option<(i32, u32, u32)> {
    let leap = |y: i32| (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    let days = match m {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 if leap(y) => 29,
        2 => 28,
        _ => return None,
    };
    ((1000..=9999).contains(&y) && d >= 1 && d <= days).then_some((y, m, d))
}

/// The measured de-DE Time texts: `09:05:07`, `9:5:7` and `090507` for 09:05:07.
fn de_time(culture: &str, text: &str) -> Result<Parsed, Signal> {
    crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateTemporal);
    let (h, m, s) = time_parts(text).ok_or_else(|| culture::refusal(CultureBuiltin::EvaluateTime, culture))?;
    Ok(Parsed::Value(Value::Time(
        (i64::from(h) * 3_600_000 + i64::from(m) * 60_000 + i64::from(s) * 1000) + 1,
    )))
}

/// Hour, minute and second of a measured de-DE time text.
fn time_parts(text: &str) -> Option<(u32, u32, u32)> {
    let num = |s: &str| {
        (!s.is_empty() && s.len() <= 2 && s.bytes().all(|b| b.is_ascii_digit()))
            .then(|| s.parse::<u32>().ok())
            .flatten()
    };
    let parts: Vec<&str> = text.split(':').collect();
    let (h, m, s) = if let [h, m, s] = parts.as_slice() {
        (num(h)?, num(m)?, num(s)?)
    } else if text.len() == 6 && text.bytes().all(|b| b.is_ascii_digit()) {
        (num(&text[..2])?, num(&text[2..4])?, num(&text[4..])?)
    } else {
        return None;
    };
    (h < 24 && m < 60 && s < 60).then_some((h, m, s))
}

/// The measured de-DE DateTime texts: a measured date, one space and a measured time (`31.12.2024 09:05:07`,
/// `12/31/2024 09:05:07`).
fn de_datetime(culture: &str, text: &str) -> Result<Parsed, Signal> {
    crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateTemporal);
    let refuse = || culture::refusal(CultureBuiltin::EvaluateDateTime, culture);
    let (d, t) = text.split_once(' ').ok_or_else(refuse)?;
    let Some((y, m, day)) = date_parts(d).and_then(|(y, m, day)| valid(y, m, day)) else {
        // A date-shaped and time-shaped text with invalid values raises the measured German DateTime text
        // (2026-12-09, not corpus-pinned); anything outside the grammar refuses.
        if date_parts(d).is_some() && time_parts(t).is_some() {
            crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDeEvaluateErrorTexts);
            return Ok(Parsed::RejectedLastError(
                format!("Der Wert \u{201e}{text}\u{201c} kann nicht in Typ DateTime ausgewertet werden."),
                "Evaluate",
            ));
        }
        return Err(refuse());
    };
    let (h, mi, s) = time_parts(t).ok_or_else(refuse)?;
    let ms = i64::from(h) * 3_600_000 + i64::from(mi) * 60_000 + i64::from(s) * 1000;
    let day = crate::format::day_from_civil(y, m, day);
    Ok(Parsed::Value(Value::DateTime(
        (i64::from(day) - 1) * 86_400_000 + ms + 1,
    )))
}

/// Whether `text` is a number no culture changes: ASCII digits with an optional leading sign, blanks around them.
fn culture_free_number(text: &str) -> bool {
    let t = text.trim_matches(' ');
    let body = t.strip_prefix('-').or_else(|| t.strip_prefix('+')).unwrap_or(t);
    !body.is_empty() && body.bytes().all(|b| b.is_ascii_digit())
}
