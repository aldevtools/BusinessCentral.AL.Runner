//! A constant filter written as one AL string, `filter('A.1..AB')`: its content, and which contents a
//! `CalcFormula` reads. BC reads the content as a filter text (range, `|`, `&`, `*`, `<>`, parentheses, a
//! single quote inside is a character).
//!
//! Entry points: `whole_literal`, `calc_formula_mark`.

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

/// What a `CalcFormula` condition on a source field of type `ty` rests on when it reads `inner`, the content of one
/// quoted literal, as a filter text. `Err`: not measured, so the formula is not run.
///
/// Pinned, no mark: `<>`, `>=` and `..` with `|`, `&` and `*` (corpus:"W4 CalcFields Tests"/RO_CalcFormula_QuotedRangesAndUnions,
/// corpus:"W4 CalcFields Tests"/QZ_CalcFormula_QuotedLiteralFilters). `@` and `<>@` alone have their own gate
/// (`calc_formula_at_sign_measured`). Every other operator or period rests on the assumption, on the measured types:
/// Code and Text, and Integer and Decimal without `@` and parentheses.
pub(crate) fn calc_formula_mark(inner: &str, ty: &Ty) -> Result<Option<Assumption>, ()> {
    let other = inner.replace("<>", "").replace(">=", "").replace("..", "");
    if inner == "@" || inner == "<>@" || !other.contains(['.', '<', '>', '=', '@', '(', ')']) {
        return Ok(None);
    }
    match ty {
        Ty::Code(_) | Ty::Text(_) => {}
        Ty::Integer | Ty::Decimal if !inner.contains(['@', '(', ')']) => {}
        _ => return Err(()),
    }
    Ok(Some(Assumption::CalcFormulaQuotedFilterText))
}
