//! The format number of `Evaluate(Variable, Text, Number)`: which number the reader of a target runs with.
//! Entry: `reading_number`. A Duration reads the numbers 1 and 2 itself (`duration`), Text and Code in `text_or_code`.

use super::{platform_options, unsupported};
use crate::native::Signal;
use crate::value::Value;

/// The number the reader of `target` runs with for the number given, or a refusal where that number is not pinned for it.
/// A number the corpus pins for the target is handed on as it is. Else 1 and 2 under language 1033 read as 0, for the
/// targets `reads_as_default` names: the same result, value and statement error for every text measured.
pub(super) fn reading_number(
    number: i64,
    target: &Value,
    text: &str,
    variable_option: bool,
    language: i32,
) -> Result<i64, Signal> {
    if let Some(n) = pinned_number(number, target, variable_option) {
        return Ok(n);
    }
    // BC reads `Name` into a RecordId as a table name and answers true; number 0 answers false here. Serving 1 and 2 would
    // hand on that wrong answer, so this one measured text stays refused.
    let wrong_by_default =
        text == "Name" && matches!(target, Value::Library(crate::library_kind::LibraryKind::RecordId, _));
    if matches!(number, 1 | 2) && language == 1033 && !wrong_by_default && reads_as_default(target, variable_option) {
        crate::assumptions::assume(crate::assumptions::Assumption::EvaluateFormatOneTwo);
        return Ok(0);
    }
    unsupported(format!(
        "Evaluate with format number {number} (not pinned by the corpus)"
    ))
}

/// The targets measured with the numbers 1 and 2 that `pinned_number` does not already answer. A FieldRef and an Option
/// field with an OptionCaption were not measured.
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
        Value::Option(_, members) => {
            variable_option && !platform_options::reads(members) && !crate::system_option_eval::reads(members)
        }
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
