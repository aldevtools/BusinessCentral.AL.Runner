//! `Evaluate` while a report's `FormatRegion` that a trigger set is in force (assumption `report-document-culture-pairs`,
//! corpus PR 3103 and standalone apps on the 28 series).
//! - A region set after the language (`FormatCtx::region_of_document`): without a format number or with 0, the short date that
//!   `Format` writes there, day before month, reads back into a Date variable; every other Date or DateTime text is refused.
//!   A Decimal, variable or field, reads as without a region, with 0 and 9.
//! - A region set before any language (`FormatCtx::region_set_first`): the text that `Format` writes for a Date or a DateTime
//!   reads back into a variable; every other text and target keeps `evaluate`'s answer.
//!
//! Format 9 of a Date or DateTime does not go by the region. Entry points: `read` and `decimal` (by `evaluate_with_max`).

use super::{Parsed, Place, date, datetime};
use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::native::{Ctx, Signal, unsupported};
use crate::value::Value;

/// The result of `Evaluate` of `text` where the region decides it, with `target` written; `None` where `evaluate` answers.
pub(super) fn read(
    c: &dyn Ctx,
    target: &mut Value,
    text: &str,
    number: i64,
    place: Place,
) -> Option<Result<Value, Signal>> {
    let after = c.region_of_document();
    if number == 9 || !(after || c.region_set_first()) {
        return None;
    }
    let plain = number == 0 && place == Place::Variable;
    let measured = match target {
        Value::Date(..) => plain,
        Value::DateTime(_) => plain && !after,
        _ => return None,
    };
    match measured.then(|| day_first(c, target, text)).flatten() {
        Some(read) => {
            assume(Assumption::ReportDocumentCulturePairs);
            *target = read;
            Some(Ok(Value::Boolean(true)))
        }
        None if after => Some(unsupported(format!(
            "Evaluate of `{text}` into {} in a report document with CurrReport.FormatRegion (only the short date of the region into a Date variable is measured)",
            target.describe()
        ))),
        None => None,
    }
}

/// A Decimal in a report document: BC reads it as without a region, with format number 0 and 9, so `1234,5` is 12345 with 0 and
/// the region's own grouped text is rejected (nl-BE's `.` is the decimal point: `1.000` is 1). A number grouped with `’`
/// (U+2019, de-CH's separator) is rejected in every document, a text that `evaluate` refuses elsewhere; U+00A0 and U+202F,
/// fr-CH's and fr-BE's, are rejected by `evaluate` anyway. A rejected text is false when the result is used and raises when it
/// is not.
pub(super) fn decimal(c: &dyn Ctx, text: &str, number: i64) -> Result<Parsed, Signal> {
    if c.region_of_document() {
        assume(Assumption::ReportDocumentCulturePairs);
        if apostrophe_grouped(text) {
            return Ok(Parsed::Rejected);
        }
    }
    super::decimal(text, number).map(|read| super::inside_range(read, text))
}

/// Digit groups joined by U+2019, with an optional leading `-` and `.` fraction: `1’000`, `-1’234’567.5`, `1’23.5`.
fn apostrophe_grouped(text: &str) -> bool {
    let digits = |s: &str| !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit());
    let unsigned = text.strip_prefix('-').unwrap_or(text);
    let (whole, fraction) = match unsigned.split_once('.') {
        Some((whole, fraction)) => (whole, Some(fraction)),
        None => (unsigned, None),
    };
    whole.contains('\u{2019}') && whole.split('\u{2019}').all(digits) && fraction.is_none_or(digits)
}

/// Whether `read` with format number 0 reads `text` into `target`, at `place`, by the region.
pub(super) fn region_reads(c: &dyn Ctx, target: &Value, text: &str, place: Place) -> bool {
    if place != Place::Variable {
        return false;
    }
    let measured = match target {
        Value::Date(..) => true,
        Value::DateTime(_) => !c.region_of_document(),
        _ => false,
    };
    measured && day_first(c, target, text).is_some()
}

/// The Date or DateTime, as `target` is, whose text in the region in force is exactly `text`.
fn day_first(c: &dyn Ctx, target: &Value, text: &str) -> Option<Value> {
    let (day, month, rest) = (text.get(..2)?, text.get(3..5)?, text.get(6..)?);
    let month_first = format!("{month}/{day}/{rest}");
    let parsed = match target {
        Value::DateTime(_) => datetime(&month_first, 0, c.today_day()),
        _ => date(&month_first, 0, None, None, true),
    };
    let Ok(Parsed::Value(read)) = parsed else {
        return None;
    };
    let written = crate::format::format_value(&read, 0, 0, c).ok()?;
    (written == text).then_some(read)
}
