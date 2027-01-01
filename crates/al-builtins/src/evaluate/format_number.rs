//! The format number of `Evaluate(Variable, Text, Number)`: which number the reader of a target runs with.
//! Entry: `reading_number`. A Duration reads the numbers 1 and 2 itself (`duration`), Text and Code in `text_or_code`.

use super::{Place, document_date, platform_options, unsupported};
use crate::describe::Describe;
use crate::native::{Ctx, Signal};
use crate::value::Value;

/// The format number the call names: 0 without one.
pub(super) fn given_number(arg: Option<&Value>) -> Result<i64, Signal> {
    match arg {
        None => Ok(0),
        Some(Value::Integer(n)) => Ok(i64::from(*n)),
        Some(other) => unsupported(format!("Evaluate format number {}", other.describe())),
    }
}

/// The number the reader of `target` runs with for the number given, or a refusal where that number is not pinned for it.
/// A number the corpus pins for the target is handed on as it is. Else 1 and 2 under language 1033 read as 0, for the
/// targets `reads_as_default` names: the same result, value and statement error for every text measured. In a report
/// document whose trigger set the region de-DE they read as 0 only where the reader of 0 answers as BC does there.
pub(super) fn reading_number(
    c: &dyn Ctx,
    number: i64,
    target: &Value,
    text: &str,
    variable_option: bool,
    place: Place,
) -> Result<i64, Signal> {
    let one_or_two = matches!(number, 1 | 2);
    // `document_date::read` takes a Date or DateTime by the number, so these go to it as 0 in such a document.
    if one_or_two && german_document(c) && document_date::region_reads(c, target, text, place) {
        crate::assumptions::assume(crate::assumptions::Assumption::EvaluateFormatOneTwo);
        return Ok(0);
    }
    if let Some(n) = pinned_number(number, target, variable_option) {
        return Ok(n);
    }
    // BC reads a Decimal, Integer, Time and Boolean under de-DE as without a region, as the readers of 0 do here.
    let region_reads = crate::format::en_us_session(c)
        || german_document(c)
            && matches!(
                target,
                Value::Decimal(_) | Value::Integer(_) | Value::Time(_) | Value::Boolean(_)
            );
    if one_or_two && c.language() == 1033 && region_reads && reads_as_default(target, variable_option) {
        crate::assumptions::assume(crate::assumptions::Assumption::EvaluateFormatOneTwo);
        return Ok(0);
    }
    unsupported(format!(
        "Evaluate with format number {number} (not pinned by the corpus)"
    ))
}

/// A report document in an en-US session whose trigger set `CurrReport.FormatRegion` to de-DE.
fn german_document(c: &dyn Ctx) -> bool {
    c.language() == 1033
        && c.region_unpinned().is_none()
        && c.region().as_deref() == Some("de-DE")
        && (c.region_of_document() || c.region_set_first())
}

/// The targets measured with the numbers 1 and 2 that `pinned_number` does not already answer. A FieldRef and an Option
/// field with an OptionCaption were not measured, nor was a platform option type outside `measured_platform_option`.
fn reads_as_default(target: &Value, variable_option: bool) -> bool {
    match target {
        Value::Integer(_)
        | Value::BigInteger(_)
        | Value::Decimal(_)
        | Value::Boolean(_)
        | Value::Time(_)
        | Value::DateTime(_)
        | Value::Enum(..)
        | Value::DateFormula(_)
        | Value::Guid(_)
        | Value::Char(_)
        | Value::Byte(_) => true,
        Value::Option(_, members) => platform_options::reads_one_and_two_as_zero(members, variable_option),
        Value::Library(crate::library_kind::LibraryKind::RecordId, _) => true,
        _ => false,
    }
}

/// The format number `Evaluate` reads `target` with, for the number given, or `None` where the corpus does not pin it.
fn pinned_number(number: i64, target: &Value, variable_option: bool) -> Option<i64> {
    let pinned = number == 0
        || number == 9
        // Number 2 is read for a DateFormula only, as number 0 (docs/probes-needed.md).
        || (number == 2 && matches!(target, Value::DateFormula(_)))
        || (matches!(number, 1 | 2) && matches!(target, Value::Text(_) | Value::Code(_)))
        || (matches!(number, 1..=3) && matches!(target, Value::Duration(_)))
        || matches!(target, Value::Date(..))
        // An Option variable reads number 2 as 0 (corpus:"LT Option Evaluate Captions"/FormatNumber
        // `var 2 lower`).
        || (number == 2 && variable_option && matches!(target, Value::Option(..)))
        // An Enum reads number 2 as 0 (corpus:"LT OB Enum"/EnumBlank_FS_EvaluateFormat#'evf2_empty' `evf2_empty`, corpus:"LT OB Enum"/EnumBlank_FS_EvaluateFormat).
        || (number == 2 && matches!(target, Value::Enum(..)))
        // So do the platform's option types (corpus:"LT SO Eval ObjectType"/Format9 `f2 1`).
        || (number == 2 && matches!(target, Value::Option(_, m) if crate::system_option_eval::reads(m)))
        // Number 10 is the bookmark of a RecordId (`into_record_id`).
        || (number == 10 && matches!(target, Value::Library(crate::library_kind::LibraryKind::RecordId, _)));
    // A Text, an Integer and a Guid read number 10 as the default (corpus:"LT Y49 RecordId Format10"/Evaluate10_OtherTargets, corpus:"LT Y49 RecordId Format10"/ObsStmtRecId
    // `text` `Yes [x]`, `integer` `Yes 12`, `guid`, also as a statement).
    if number == 10 && matches!(target, Value::Text(_) | Value::Integer(_) | Value::Guid(_)) {
        return Some(0);
    }
    pinned.then_some(number)
}
