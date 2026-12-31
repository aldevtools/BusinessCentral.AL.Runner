//! A constant filter written as one AL string, `filter('A.1..AB')`: its content, and how a `CalcFormula` reads it.
//! BC reads the content as a filter expression on the source field's type (a single quote inside is a character).
//!
//! Entry points: `whole_literal`, `calc_formula_read`.

use crate::types::Ty;
use al_builtins::assumptions::Assumption;

/// The text of `'...'` as one AL string (`''` is `'`), or `None` when `raw` is not one string.
pub(crate) fn whole_literal(raw: &str) -> Option<String> {
    let t = raw.trim();
    let inner = t.strip_prefix('\'')?.strip_suffix('\'')?;
    // A quote inside must be doubled, or the literal ended early.
    let mut rest = inner;
    while let Some(i) = rest.find('\'') {
        rest = rest[i + 1..].strip_prefix('\'')?;
    }
    Some(inner.replace("''", "'"))
}

/// How a `CalcFormula` condition reads the content of one quoted literal.
#[derive(Debug, PartialEq)]
pub(crate) enum CalcQuoted {
    /// `'@'` or `'<>@'`: has its own gate (`calc_formula_at_sign_measured`).
    AtSign,
    /// The filter reader of the source field's type reads it at run time, with BC's errors.
    Reader(Option<Assumption>),
    /// The content is read as a filter text, as `ValueFilter`.
    Operators,
    /// No operator: read like an unquoted constant.
    Plain,
    /// Not measured, so the formula is not run.
    Refused,
}

/// The reading of `inner` on a source field of type `ty`.
///
/// Pinned (corpus:"W4 CalcFields Tests"/QZ_CalcFormula_QuotedLiteralFilters, fixtures corpus:table:"LT QZ CF Line",
/// corpus:table:"LT QZ CF Head"): `'<>'''''` is `<>''`, `''''''` is `''`, `'''x|y'''` the literal x|y, `'x|y'` the
/// union, `'<>''x'''` is `<>'x'`, and `*` stays a wildcard. Ranges (`200..299`, `..199`, `400..`), `&`, `>=` and blanks
/// around `|` read as the unquoted form does, on a Code or Text field as text
/// (corpus:"W4 CalcFields Tests"/RO_CalcFormula_QuotedRangesAndUnions,
/// corpus:"W4 CalcFields Tests"/RO_CalcFormula_QuotedUnion_Repro; al-runner issues 5575, 5745).
///
/// The reader serves the measured types: Code, Text, Integer, Decimal, Date, Boolean, Guid, Option and Enum
/// (corpus:"QCF Quoted Filter Tests", assumption `CalcFormulaQuotedFilterText`). Contents with `%` or `"`, an empty
/// content on Code, Text, Date and Enum, a word on Date and every other type have no cell and keep the other readings.
/// No mark: `<>`, `>=` and `..` with `|`, `&` and `*` (corpus:"W4 CalcFields Tests"/RO_CalcFormula_QuotedRangesAndUnions,
/// corpus:"W4 CalcFields Tests"/QZ_CalcFormula_QuotedLiteralFilters), and a content without any operator.
pub(crate) fn calc_formula_read(inner: &str, ty: &Ty) -> CalcQuoted {
    if inner == "@" || inner == "<>@" {
        return CalcQuoted::AtSign;
    }
    let other = inner.replace("<>", "").replace(">=", "").replace("..", "");
    let marked = other.contains(['.', '<', '>', '=', '@', '(', ')']);
    let measured = match ty {
        Ty::Code(_) | Ty::Text(_) | Ty::Enum(_) => !inner.is_empty(),
        Ty::Date => !inner.is_empty() && !inner.chars().any(|c| c.is_ascii_alphabetic()),
        Ty::Integer | Ty::Decimal | Ty::Boolean | Ty::Guid | Ty::Option(_) => true,
        _ => false,
    };
    if measured && !inner.contains(['%', '"']) {
        // `?` alone among the operators: a wildcard, which no pinned case holds.
        let assumed = marked || other.contains('?');
        CalcQuoted::Reader(assumed.then_some(Assumption::CalcFormulaQuotedFilterText))
    } else if marked {
        CalcQuoted::Refused
    } else if inner.contains(['|', '&', '.', '<', '>', '=', '*', '@', '(', ')', '\'']) {
        CalcQuoted::Operators
    } else {
        CalcQuoted::Plain
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn measured_types_read_through_the_filter_reader() {
        let assumed = CalcQuoted::Reader(Some(Assumption::CalcFormulaQuotedFilterText));
        for ty in [Ty::Code(None), Ty::Integer, Ty::Boolean, Ty::Guid] {
            assert_eq!(calc_formula_read("A?", &ty), assumed);
            assert_eq!(calc_formula_read("abc", &ty), CalcQuoted::Reader(None));
            assert_eq!(calc_formula_read("1..2|3", &ty), CalcQuoted::Reader(None));
        }
        assert_eq!(calc_formula_read("", &Ty::Integer), CalcQuoted::Reader(None));
    }

    #[test]
    fn unmeasured_types_and_contents_keep_their_reading() {
        for (inner, ty) in [("t..", Ty::Date), ("1|2", Ty::BigInteger), ("A%|B", Ty::Code(None))] {
            assert_eq!(calc_formula_read(inner, &ty), CalcQuoted::Operators);
        }
        assert_eq!(calc_formula_read(">1", &Ty::Time), CalcQuoted::Refused);
        assert_eq!(calc_formula_read("A%", &Ty::Code(None)), CalcQuoted::Plain);
        assert_eq!(calc_formula_read("", &Ty::Text(None)), CalcQuoted::Plain);
        assert_eq!(calc_formula_read("@", &Ty::Integer), CalcQuoted::AtSign);
    }
}
