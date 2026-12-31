//! `Evaluate` into a DateFormula and `CalcDate` of a text that is only signs, and, in German, of `1D` and `-1D`: BC's
//! error for them (issue 12763; corpus PR 3166, datatypes/system/calcdate/P132DateFormula.al, `P132_Evaluate_SignOnly_*`,
//! `P132_CalcDate_SignOnly` and their `P132_German_*` forms). Every other text keeps the grammar's answer.

use crate::assumptions::{Assumption, HitBits, assume};
use crate::datefns::Evaluated;
use crate::native::{Ctx, Signal, raise};
use crate::value::Value;

const ID: Assumption = Assumption::DateFormulaSignOnlyTexts;

/// The measured texts, by equality.
const SIGNS: &[&str] = &[
    "-", "+", "<->", "<+>", " - ", "--", "+-", "-<>", "- ", " +", "<-", "->", "< - >", "++", "-+", "<>-",
];

/// The error of a text of [`SIGNS`] under English or German: one outer pair of angle brackets is left out of the text shown.
fn no_number(text: &str, language: i32) -> Option<String> {
    if !SIGNS.contains(&text) {
        return None;
    }
    let shown = text.strip_prefix('<').and_then(|t| t.strip_suffix('>')).unwrap_or(text);
    match language {
        1033 => Some(format!("The date formula '{shown}' should include a number.")),
        1031 => Some(format!("Die Datumsformel '{shown}' sollte eine Zahl enthalten.")),
        _ => None,
    }
}

/// `1D` and `-1D` under German, whose letter is no German unit.
fn english_unit_in_german(text: &str, language: i32) -> bool {
    language == 1031 && matches!(text, "1D" | "-1D")
}

/// `Evaluate(DateFormula, text, number)` of one of these texts, or `None` to keep the grammar's answer. Measured: without a
/// format number with the result used or not, and with number 9 with the result used.
pub(crate) fn evaluate(c: &mut dyn Ctx, text: &str, number: i64) -> Option<Result<Value, Signal>> {
    let used = c.ret_used();
    if !(number == 0 || number == 9 && used) {
        return None;
    }
    let language = c.language();
    let message = match no_number(text, language) {
        Some(m) => m,
        // Format number 9 reads the English unit (`date_formula_language` has `-1D`).
        None if english_unit_in_german(text, language) && number == 0 => {
            crate::date_formula_language::german_unit_missing(text)
        }
        None => return None,
    };
    // What the grammar alone answers. Where a statement already raises this error, it keeps the call, unmarked. Where a
    // used result already is false, only a reader of the last error takes this answer.
    let grammar = crate::date_formula_language::evaluate(text, language, number, used);
    match &grammar {
        Err(Signal::Error(e)) if e.message == message => return None,
        Ok(Evaluated::Rejected(Some(m)) | Evaluated::Failed(m)) if !used && *m == message => return None,
        _ => {}
    }
    let kept_answer = used && matches!(grammar, Ok(Evaluated::Rejected(_) | Evaluated::Failed(_)));
    Some(match raise::<Value>(&message, "Evaluate") {
        Err(Signal::Error(mut e)) if used => {
            if kept_answer {
                e.read_hits = HitBits::EMPTY.with(ID);
            } else {
                assume(ID);
            }
            c.set_last_error(*e);
            Ok(Value::Boolean(false))
        }
        other => {
            assume(ID);
            other
        }
    })
}

/// `CalcDate(text, date)` of one of these texts (a Text value and a base date, the measured call), or `None`. `1D` under
/// German already raises its pinned error (`date_formula_language::calcdate_text`).
pub(crate) fn calcdate(text: &str, language: i32) -> Option<Result<Value, Signal>> {
    let message = no_number(text, language).or_else(|| {
        (english_unit_in_german(text, language) && text == "-1D")
            .then(|| crate::date_formula_language::german_unit_missing(text))
    })?;
    // `<->` and `<+>` raise this text from the grammar already (corpus:"LT P131 CalcDate"/P131_CalcDate_OneBracket).
    if matches!(super::parse_formula(text), Err(Signal::Error(e)) if e.message == message) {
        return None;
    }
    assume(ID);
    Some(raise(message, "Evaluate"))
}
