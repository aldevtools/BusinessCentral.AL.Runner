//! A CalcFormula condition written as one AL string, `filter('...')` (`ir::CalcValue::QuotedFilter`): the content
//! is read by the filter reader `SetFilter` uses for the source field's type, and a text that is no value of the type
//! raises BC's `InvalidFilterExpression` error (corpus-pr3151:"QCF Quoted Filter Tests"). Every error text and code here is
//! measured on the 28 series, under 1033 and 1031; a text whose error no cell measures is not run, and another session
//! language runs only the contents without an operator that needs the reader.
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
        let measured_language = self.quoted_filter_language();
        if !measured_language && filter::quoted_content_marked(text) {
            return unsupported(format!(
                "CalcFormula filter '{text}' in a session language that is not 1033 or 1031 (not measured)"
            ));
        }
        let operator = text.trim();
        if measured_language && matches!(operator, "<" | "<=" | "=" | ">" | ">=" | "<>") {
            assume(Assumption::CalcFormulaQuotedFilterText);
            return Err(al_error_code(
                &format!("A value is expected after the '{operator}'."),
                SYNTAX,
            ));
        }
        // The reader passes over `@` on a value that is no text; BC does not.
        let parsed = if !matches!(ty, RtType::Code(_) | RtType::Text(_)) && text.contains('@') {
            Err(at_sign_error(ty, text)?)
        } else if self.reads_as_one_value(ty, text) {
            self.parse_one_value(ty, text)
        } else {
            self.parse_expression(t, pos, text)
        };
        match parsed {
            Ok(expr) => {
                if measured_language && blanks_dropped(ty, text) {
                    assume(Assumption::CalcFormulaQuotedFilterText);
                }
                // BC orders Guids otherwise than their text does (`>{..}` keeps other rows, cell GGT). A range or `>=`
                // alone keeps the text order it always had here (cell GRNG agrees; the order: al-runner issue 11531).
                if filter::orders_guids(&expr) && filter::quoted_content_marked(text) {
                    return unsupported(format!(
                        "CalcFormula filter '{text}' orders Guids (the order is not pinned)"
                    ));
                }
                // Any number of blanks is the empty value, so it has no length.
                if measured_language && !text.trim().is_empty() {
                    self.check_quoted_lengths(&expr, ty)?;
                }
                Ok(expr)
            }
            Err(e) => Err(self.quoted_filter_error(t, pos, text, &e)),
        }
    }

    /// Whether the session language is one the probe read the contents in: 1033 and 1031 give the same rows and texts.
    pub(crate) fn quoted_filter_language(&self) -> bool {
        matches!(self.global_language(), 1033 | 1031)
    }

    /// Whether `text` is one value, blanks kept, and no expression: blanks alone (BC reads any number of them as the empty
    /// value), and a text without an operator where the reading of the expression is not measured (another language, outer
    /// blanks on a Date) or depends on what was read before (a Boolean word under 1031, [`Self::parse_one_value`]).
    fn reads_as_one_value(&self, ty: &RtType, text: &str) -> bool {
        text.trim().is_empty()
            || !filter::quoted_content_has_operator(text)
                && match ty {
                    RtType::Boolean => self.global_language() != 1033,
                    RtType::Date => !self.quoted_filter_language() || text.trim() != text,
                    _ => !self.quoted_filter_language(),
                }
    }

    /// `text` as one quoted value. BC reads a formula once and keeps that reading for the field: `Yes` first read under 1031
    /// raises, but gives its rows when 1033 read it before. That history is not kept here, so `Yes` and `No` give their rows,
    /// and a word only 1031 knows (`Ja`) is read as an expression.
    fn parse_one_value(&self, ty: &RtType, text: &str) -> Result<FilterExpr, String> {
        let blank = text.trim().is_empty();
        if blank && *ty == RtType::Guid {
            return Err(filter::INVALID_GUID.to_string());
        }
        // Blanks on a Date are the undated rows, as the empty text.
        let value = if blank && *ty == RtType::Date && self.quoted_filter_language() {
            ""
        } else {
            text
        };
        let parsed = self.parse_quoted_content(ty, &format!("'{value}'"));
        if parsed.is_err() && !blank && *ty == RtType::Boolean && self.global_language() == 1031 {
            let parsed = self.parse_quoted_content(ty, text);
            if parsed.is_ok() {
                assume(Assumption::CalcFormulaQuotedFilterText);
            }
            return parsed;
        }
        parsed
    }

    /// `text` as a filter expression; an Option member may be named by its caption, where the captions are of the kind
    /// SetFilter measures.
    fn parse_expression(&self, t: &TableDef, pos: usize, text: &str) -> Result<FilterExpr, String> {
        let parse = || self.parse_quoted_content(&t.fields[pos].ty, text);
        let captions = (self.global_language() == 1033)
            .then(|| self.measured_option_captions(t, pos))
            .flatten();
        let Some((captions, _)) = captions else {
            return parse();
        };
        let (parsed, matches) = with_captions(captions, parse);
        if matches != CaptionMatches::default() {
            assume(Assumption::CalcFormulaQuotedFilterText);
        }
        parsed
    }

    fn parse_quoted_content(&self, ty: &RtType, text: &str) -> Result<FilterExpr, String> {
        filter::with_date_context(self.date_filter_context_for(text), || {
            filter::parse_filter_both_at_signs_measured(text, &[], ty, &self.enum_members_fn())
        })
    }

    /// A value longer than a Code or Text field raises what an assignment raises, under the filter's error code.
    fn check_quoted_lengths(&self, expr: &FilterExpr, ty: &RtType) -> Result<(), Signal> {
        use FilterExpr as F;
        let check = |v: &Value| match ops::convert(v.clone(), ty) {
            Err(Signal::Error(e)) if e.code == "StringLengthExceeded" => {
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
        let history = t.fields[pos].ty == RtType::Boolean && self.global_language() == 1031;
        if !self.quoted_filter_language() || history && may_be_boolean_word(text) {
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
            (not_evaluated(word.trim(), "Boolean"), EVALUATE)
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
            // A wildcard, `@` or blanks on an Option field.
            .or_else(|| {
                let word = e.strip_prefix('`')?.strip_suffix("` is not an option member")?;
                (word.contains(['*', '?', '@']) || word.trim().is_empty()).then_some(word)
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
        } else if let Some(reason) = (e == filter::EMPTY_TERM).then(|| empty_side(text)).flatten() {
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
        RtType::Decimal
            if text
                .strip_prefix('@')
                .is_some_and(|v| is_one_value(&v.replacen('.', "", 1))) =>
        {
            format!("{}Decimal\t{text}", filter::NOT_EVALUATED)
        }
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

/// The measured shapes of an empty filter term: `|A`, `|`, `A|`, `A||B`, `&A` and `A&`.
fn empty_side(text: &str) -> Option<&'static str> {
    let text = text.trim();
    if let Some((before, after)) = text.split_once('|') {
        if before.is_empty() {
            return (after.is_empty() || is_one_value(after)).then_some(filter::LEFT_OF_OR_EMPTY);
        }
        let nothing_next = after.is_empty() || after.strip_prefix('|').is_some_and(is_one_value);
        return (is_one_value(before) && nothing_next).then_some(filter::RIGHT_OF_OR_EMPTY);
    }
    match text.split_once('&')? {
        ("", after) => is_one_value(after).then_some(filter::LEFT_OF_AND_EMPTY),
        (before, "") => is_one_value(before).then_some(filter::RIGHT_OF_AND_EMPTY),
        _ => None,
    }
}

/// Whether BC drops outer blanks of the one value `text` that the quoted form kept: a number, a Boolean word and a Date read as
/// a value only without them, and a Text field compared them. Code, Option and Enum drop them in the quoted form too, and a
/// blank after a Text value never counts.
fn blanks_dropped(ty: &RtType, text: &str) -> bool {
    if filter::quoted_content_has_operator(text) {
        return false;
    }
    let (trimmed, blank) = (text.trim() != text, text.trim().is_empty());
    match ty {
        RtType::Integer | RtType::Decimal | RtType::Boolean => trimmed,
        RtType::Text(_) => !blank && text.trim_start() != text,
        RtType::Date => trimmed && blank,
        _ => false,
    }
}

/// Whether the error of a Boolean text under 1031 depends on a word BC may read there: anything but blanks and one word that
/// starts no English or German Boolean word (`zz`).
fn may_be_boolean_word(text: &str) -> bool {
    let word = text.trim().to_ascii_lowercase();
    let known = [
        "yes", "no", "true", "false", "on", "off", "ja", "nein", "wahr", "falsch",
    ];
    let one_word = word.bytes().all(|b| b.is_ascii_alphabetic());
    !word.is_empty() && (!one_word || known.iter().any(|k| k.starts_with(&word)))
}

fn not_evaluated(value: &str, type_name: &str) -> String {
    format!("The value \"{value}\" can't be evaluated into type {type_name}.")
}
