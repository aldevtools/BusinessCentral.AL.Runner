//! `Evaluate` into a Date or DateTime while a report document's region is in force (`FormatCtx::region_of_document`): the short
//! date that `Format` writes there, day before month, reads back as the same date (assumption
//! `report-document-culture-pairs`, corpus PR 3087). Measured: a Date variable, without a format number or with 0, the text `Format` gives,
//! while the language is the document's. Everything else is refused: `evaluate::date` reads the month first, which is
//! another date. Format 9 does not go by the region. Entry point: `read` (by `evaluate_with_max`).

use super::{Parsed, Place, date};
use crate::describe::Describe;
use crate::native::{Ctx, Signal, unsupported};
use crate::value::Value;

/// The result of `Evaluate` of `text` in a report document, with `target` written, `None` where no document's region is in
/// force.
pub(super) fn read(
    c: &dyn Ctx,
    target: &mut Value,
    text: &str,
    number: i64,
    place: Place,
) -> Option<Result<Value, Signal>> {
    if number == 9 || !matches!(target, Value::Date(..) | Value::DateTime(_)) || !c.region_of_document() {
        return None;
    }
    let measured = matches!(target, Value::Date(..)) && number == 0 && place == Place::Variable;
    match measured.then(|| day_first(c, text)).flatten() {
        Some(read) => {
            *target = read;
            Some(Ok(Value::Boolean(true)))
        }
        None => Some(unsupported(format!(
            "Evaluate of `{text}` into {} in a report document with CurrReport.FormatRegion (only the short date of the region into a Date variable is measured)",
            target.describe()
        ))),
    }
}

/// The date whose short text in the document's region and language is exactly `text`.
fn day_first(c: &dyn Ctx, text: &str) -> Option<Value> {
    c.document_language()?;
    let (day, month, year) = (text.get(..2)?, text.get(3..5)?, text.get(6..)?);
    let Ok(Parsed::Value(read)) = date(&format!("{month}/{day}/{year}"), 0, None, None, true) else {
        return None;
    };
    let written = crate::format::format_value(&read, 0, 0, c).ok()?;
    (written == text).then_some(read)
}
