//! A CalcFormula condition written as one AL string, `filter('...')` (`ir::CalcValue::QuotedFilter`): the content
//! is read by the filter reader `SetFilter` uses for the source field's type, and a text that is no value of the type
//! raises BC's `InvalidFilterExpression` error (corpus-pr3151:"QCF Quoted Filter Tests"). Every error text and code here is
//! measured on the 28 series; a text whose error no cell measures, and another session language, is not run.
//!
//! Entry points: `Session::quoted_calc_filter`.

use crate::Session;
use crate::transactions::al_error_code;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{self, FilterExpr};
use al_builtins::filter_option_caption::{CaptionMatches, with_captions};
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

const SYNTAX: &str = "InvalidFilterExpression";
const EVALUATE: &str = "InvalidFilterExpression:Evaluate";

impl Session {
    /// The filter `text`, the content of the quoted literal, on the field `pos` of the source table `t`.
    pub(crate) fn quoted_calc_filter(&self, t: &TableDef, pos: usize, text: &str) -> Result<FilterExpr, Signal> {
        let ty = &t.fields[pos].ty;
        // The reader passes over `@` on a value that is no text; BC does not.
        let parsed = if !matches!(ty, RtType::Code(_) | RtType::Text(_)) && text.contains('@') {
            Err(at_sign_error(ty, text)?)
        // The reader takes an empty text as no filter.
        } else if text.is_empty() {
            Err(match ty {
                RtType::Integer => format!("{}Integer\t", filter::NOT_EVALUATED),
                RtType::Decimal => format!("{}Decimal\t", filter::NOT_EVALUATED),
                RtType::Boolean => format!("{}Boolean\t", filter::NOT_EVALUATED),
                RtType::Guid => filter::INVALID_GUID.to_string(),
                RtType::Option(_) => filter::OPTION_NOT_MEMBER.to_string(),
                _ => return unsupported("CalcFormula filter '' over a field of this type (not measured)"),
            })
        } else {
            let enums = self.enum_members_fn();
            let parse = || {
                filter::with_date_context(self.date_filter_context_for(text), || {
                    filter::parse_filter_both_at_signs_measured(text, &[], ty, &enums)
                })
            };
            // An Option member named by its caption, where the captions are of the kind SetFilter measures.
            let captions = (self.global_language() == 1033)
                .then(|| self.measured_option_captions(t, pos))
                .flatten();
            match captions {
                Some((captions, _)) => {
                    let (parsed, matches) = with_captions(captions, parse);
                    if matches != CaptionMatches::default() {
                        assume(Assumption::CalcFormulaQuotedFilterText);
                    }
                    parsed
                }
                None => parse(),
            }
        };
        match parsed {
            Ok(expr) => {
                // A date word (`t`, `CW`, ...) reads from the work date; no cell measures one in a CalcFormula.
                if *ty == RtType::Date && text.chars().any(|c| c.is_ascii_alphabetic()) {
                    return unsupported(format!("CalcFormula filter '{text}' with a date word (not measured)"));
                }
                // BC orders Guids otherwise than their text does (`>{..}` keeps other rows, cell GGT). A range or `>=`
                // alone keeps the text order it always had here (cell GRNG agrees; the order: al-runner issue 11531).
                if filter::orders_guids(&expr) && filter::quoted_content_marked(text) {
                    return unsupported(format!(
                        "CalcFormula filter '{text}' orders Guids (the order is not pinned)"
                    ));
                }
                self.check_quoted_lengths(&expr, ty)?;
                Ok(expr)
            }
            Err(e) => Err(self.quoted_filter_error(t, pos, text, &e)),
        }
    }

    /// A value longer than a Code or Text field raises what an assignment raises, under the filter's error code.
    fn check_quoted_lengths(&self, expr: &FilterExpr, ty: &RtType) -> Result<(), Signal> {
        use FilterExpr as F;
        let check = |v: &Value| match ops::convert(v.clone(), ty) {
            Err(Signal::Error(e)) if e.code == "StringLengthExceeded" && self.global_language() == 1033 => {
                assume(Assumption::CalcFormulaQuotedFilterText);
                Err(al_error_code(
                    &e.message,
                    "InvalidFilterExpression:StringLengthExceeded",
                ))
            }
            _ => Ok(()),
        };
        if !matches!(ty, RtType::Code(_) | RtType::Text(_)) {
            return Ok(());
        }
        match expr {
            F::Eq(v) | F::Ne(v) | F::Lt(v) | F::Le(v) | F::Gt(v) | F::Ge(v) | F::RangeSame(v) => check(v),
            F::Range(a, b) => a.iter().chain(b).try_for_each(check),
            F::Or(parts) | F::And(parts) => parts.iter().try_for_each(|p| self.check_quoted_lengths(p, ty)),
            _ => Ok(()),
        }
    }

    /// BC's error for the reader's error `e`, else the refusal.
    fn quoted_filter_error(&self, t: &TableDef, pos: usize, text: &str, e: &str) -> Signal {
        let refused = || Signal::unsupported(format!("CalcFormula filter '{text}': {e}"));
        if self.global_language() != 1033 {
            return refused();
        }
        let (message, code) = if text.trim() == ".." {
            (filter::BOTH_SIDES_EMPTY.to_string(), SYNTAX)
        } else if let Some((type_name, value)) = not_a_number(e) {
            (not_evaluated(value, type_name), EVALUATE)
        } else if let Some(word) = e
            .strip_prefix("text filter value `")
            .and_then(|rest| rest.split_once("` for Date:"))
            .and_then(|(word, _)| (word.contains(['*', '@']) || is_iso_date_shape(word)).then_some(word))
        {
            (crate::records::date_format_reason(word), EVALUATE)
        } else if let Some((type_name, value)) = e
            .strip_prefix(filter::NOT_EVALUATED)
            .and_then(|rest| rest.split_once('\t'))
        {
            (not_evaluated(value, type_name), EVALUATE)
        } else if let Some(word) = e.strip_prefix(filter::INVALID_BOOLEAN) {
            (not_evaluated(word, "Boolean"), EVALUATE)
        } else if let Some(bad) = e.strip_prefix(filter::INVALID_DATE) {
            (crate::records::date_format_reason(bad), EVALUATE)
        } else if e.starts_with(filter::INVALID_GUID) {
            (
                al_builtins::native::INVALID_GUID_FORMAT.to_string(),
                "InvalidFilterExpression:InvalidGuidFormat",
            )
        } else if let Some(word) = e
            .strip_prefix(filter::OPTION_NOT_MEMBER)
            .or_else(|| e.strip_prefix(filter::ENUM_NOT_MEMBER))
            // A wildcard or `@` on an Option field.
            .or_else(|| {
                let word = e.strip_prefix('`')?.strip_suffix("` is not an option member")?;
                word.contains(['*', '?', '@']).then_some(word)
            })
        {
            let members = match self.members_of_field(t, pos) {
                Ok(Some((_, members))) => members,
                Ok(None) => return refused(),
                Err(signal) => return signal,
            };
            let captions: Vec<String> = members.into_iter().map(|(_, _, caption)| caption).collect();
            (
                format!(
                    "'{word}' is not an option. The existing options are: {}",
                    captions.join(",")
                ),
                "InvalidFilterExpression:InvalidOptionString",
            )
        } else if let Some(reason) = e.strip_prefix(filter::FILTER_SYNTAX) {
            let reason = reason.strip_prefix(filter::AS_WRITTEN).unwrap_or(reason);
            (reason.to_string(), SYNTAX)
        } else if let Some(reason) = (e == filter::EMPTY_TERM).then(|| empty_right_side(text)).flatten() {
            (reason.to_string(), SYNTAX)
        } else if e == filter::UNCLOSED && text.trim().strip_prefix('(').is_some_and(is_one_value) {
            (filter::MISSING_PARENTHESIS.to_string(), SYNTAX)
        } else {
            return refused();
        };
        assume(Assumption::CalcFormulaQuotedFilterText);
        al_error_code(&message, code)
    }
}

/// The reader error for `@` before one value on a field that holds no text; other types and shapes have no cell.
fn at_sign_error(ty: &RtType, text: &str) -> Result<String, Signal> {
    let measured = text.strip_prefix('@').is_some_and(is_one_value);
    Ok(match ty {
        RtType::Integer if measured => format!("{}Integer\t{text}", filter::NOT_EVALUATED),
        RtType::Decimal if measured => format!("{}Decimal\t{text}", filter::NOT_EVALUATED),
        RtType::Date if measured => format!("{}{text}", filter::INVALID_DATE),
        RtType::Option(_) if measured => format!("{}{text}", filter::OPTION_NOT_MEMBER),
        _ => {
            return unsupported(format!(
                "CalcFormula filter '{text}' with `@` on this type (not measured)"
            ));
        }
    })
}

fn is_one_value(text: &str) -> bool {
    !text.is_empty() && text.chars().all(|c| c.is_ascii_alphanumeric() || c == '-')
}

/// `yyyy-mm-dd` in digits, whether or not it is a day.
fn is_iso_date_shape(text: &str) -> bool {
    let parts: Vec<&str> = text.split('-').collect();
    parts.len() == 3
        && parts
            .iter()
            .zip([4, 2, 2])
            .all(|(p, n)| p.len() == n && p.bytes().all(|b| b.is_ascii_digit()))
}

/// The type and the value of the reader's error for a text that is no Integer or Decimal.
fn not_a_number(e: &str) -> Option<(&'static str, &str)> {
    let rest = e.strip_prefix('`')?;
    ["Integer", "Decimal"].into_iter().find_map(|type_name| {
        let value = rest.strip_suffix(type_name)?;
        let value = value
            .strip_suffix("` is not an ")
            .or_else(|| value.strip_suffix("` is not a "))?;
        Some((type_name, value))
    })
}

/// One value with nothing after its `|` or `&`, the measured shapes of an empty filter term.
fn empty_right_side(text: &str) -> Option<&'static str> {
    let text = text.trim();
    let (value, reason) = match text.strip_suffix('|') {
        Some(value) => (value, filter::RIGHT_OF_OR_EMPTY),
        None => (
            text.strip_suffix('&')?,
            "The right side of '&' operators cannot be empty.",
        ),
    };
    is_one_value(value).then_some(reason)
}

fn not_evaluated(value: &str, type_name: &str) -> String {
    format!("The value \"{value}\" can't be evaluated into type {type_name}.")
}
