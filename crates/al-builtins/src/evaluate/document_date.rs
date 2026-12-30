//! `Evaluate` while a report's `FormatRegion` that a trigger set is in force (assumption `report-document-culture-pairs`,
//! corpus PR 3087 and BC 28.5 standalone apps), without a format number or with 0, into a variable.
//! - A region set after the language (`FormatCtx::region_of_document`): the short date that `Format` writes there, day before
//!   month, reads back into a Date; every other Date or DateTime text is refused. A Decimal reads as without a region.
//! - A region set before any language (`FormatCtx::region_set_first`): the text that `Format` writes for a Date or a DateTime
//!   reads back; every other text and target keeps `evaluate`'s answer.
//!
//! Format 9 does not go by the region. Entry point: `read` (by `evaluate_with_max`).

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
        Value::Decimal(_) if after => return decimal(c, text, number == 0),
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

/// A Decimal in a report document: BC reads it as without a region, so the region's own text of 1234.5 is false and `1234,5`
/// is 12345. The de-CH group separator U+2019 is false there too, a text that `evaluate` refuses elsewhere.
fn decimal(c: &dyn Ctx, text: &str, unformatted: bool) -> Option<Result<Value, Signal>> {
    if !unformatted {
        return Some(unsupported(
            "Evaluate into a Decimal with a format number in a report document with CurrReport.FormatRegion (not measured)",
        ));
    }
    assume(Assumption::ReportDocumentCulturePairs);
    (text.contains('\u{2019}') && c.region().as_deref() == Some("de-CH")).then_some(Ok(Value::Boolean(false)))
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
