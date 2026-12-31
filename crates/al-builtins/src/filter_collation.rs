//! Where a filter's answer for a text rests on accents under `@` or on a blank at an end that no measurement covers (al-runner
//! issue 8196): a reader refuses such a value; every other value keeps the answer of [`FilterExpr::matches_checked`]. The checks (`FilterExpr::collation_refusal`, `collation_open`), and the row checks built on it
//! (`row_passes_collation` for the store, `all_match_on` for a record's own filters). Entry points:
//! `collation_refusal`.

use crate::filter::{FieldFilter, FilterExpr, OR_GROUP, blank_if_spaces, like};
use crate::value::Value;

impl FilterExpr {
    /// Why the answer of this filter for the text value `v` rests on a match no measurement covers: an `@` filter whose answer
    /// changes when the accents are ignored ([`at_refusal`]), or a wildcard with a blank at one end. `normal_record`: the value
    /// is of a normal record, the only kind the measurement of `@` covers.
    pub fn collation_refusal(&self, v: &Value, normal_record: bool) -> Option<String> {
        // `<>'XYZ-* '` of a Text field (al-vm `placeholder_wildcard_edge`) is measured on rows without a blank at either end (corpus
        // PR 1503 rows `XYZ-1 `, ` XYZ-1` are not in its table), so it is read before `blank_if_spaces` trims the row.
        if let (Some(_), Value::Text(row)) = (self.edge_blank_not_like(), v)
            && edge_blank(row)
        {
            return Some(format!(
                "a row '{}' with a blank at one end under the filter `<>%1` with a wildcard text with a blank at one end (not measured)",
                row.as_str()
            ));
        }
        // A wildcard sees the trailing spaces (`filter::wildcard_matches`), so its accent check does too.
        let raw = v;
        let v = &*blank_if_spaces(v);
        let (Value::Text(t) | Value::Code(t)) = v else {
            return None;
        };
        match self {
            FilterExpr::Like(p, true) | FilterExpr::NotLike(p, true) => {
                let t = match raw {
                    Value::Text(s) if !p.is_empty() => s,
                    _ => t,
                };
                at_refusal(t, p, matches!(v, Value::Text(_)), normal_record)
            }
            FilterExpr::Or(xs) | FilterExpr::And(xs) => xs.iter().find_map(|x| x.collation_refusal(raw, normal_record)),
            FilterExpr::NumCode(inner) | FilterExpr::UnpinnedText(inner) => inner.collation_refusal(raw, normal_record),
            _ => None,
        }
    }

    /// The pattern of `<>` before a wildcard text with a blank at one end: the filter al-vm `placeholder_wildcard_edge` builds for a
    /// Text field (the parser builds none), whose rows and readers are measured in part only.
    pub fn edge_blank_not_like(&self) -> Option<&str> {
        match self {
            FilterExpr::NotLike(p, false) if edge_blank(p) => Some(p),
            _ => None,
        }
    }

    /// Whether [`FilterExpr::collation_refusal`] can refuse some value. A store checks no row for the other filters.
    pub fn collation_open(&self) -> bool {
        match self {
            FilterExpr::Like(_, true) | FilterExpr::NotLike(_, true) => true,
            FilterExpr::NotLike(..) => self.edge_blank_not_like().is_some(),
            FilterExpr::Or(xs) | FilterExpr::And(xs) => xs.iter().any(FilterExpr::collation_open),
            FilterExpr::NumCode(inner) | FilterExpr::UnpinnedText(inner) => inner.collation_open(),
            _ => false,
        }
    }

    /// Whether a value or a pattern of this filter holds a letter outside ASCII: a store checks its rows with
    /// [`FilterExpr::collation_refusal`] then, whatever letters they hold.
    pub fn holds_non_ascii(&self) -> bool {
        let non_ascii = |x: &Value| matches!(x, Value::Text(s) | Value::Code(s) if !s.is_ascii());
        match self {
            FilterExpr::Range(lo, hi) => lo.iter().chain(hi.iter()).any(non_ascii),
            FilterExpr::Eq(x)
            | FilterExpr::RangeSame(x)
            | FilterExpr::Ne(x)
            | FilterExpr::Lt(x)
            | FilterExpr::Le(x)
            | FilterExpr::Gt(x)
            | FilterExpr::Ge(x) => non_ascii(x),
            FilterExpr::Like(p, _) | FilterExpr::NotLike(p, _) => !p.is_ascii(),
            FilterExpr::Or(xs) | FilterExpr::And(xs) => xs.iter().any(FilterExpr::holds_non_ascii),
            FilterExpr::NumCode(inner) | FilterExpr::UnpinnedText(inner) => inner.holds_non_ascii(),
            _ => false,
        }
    }

    /// Whether this filter holds an `@` comparison, the only kind accents can leave open.
    pub fn holds_at(&self) -> bool {
        match self {
            FilterExpr::Like(_, true) | FilterExpr::NotLike(_, true) => true,
            FilterExpr::Or(xs) | FilterExpr::And(xs) => xs.iter().any(FilterExpr::holds_at),
            FilterExpr::NumCode(inner) | FilterExpr::UnpinnedText(inner) => inner.holds_at(),
            _ => false,
        }
    }
}

/// A blank at either end.
fn edge_blank(s: &str) -> bool {
    s.starts_with(' ') || s.ends_with(' ')
}

/// Why an `@` filter's answer for `text` is not measured: on a temporary record, a Text value with the capital `É` the
/// assumption `at-filter-e-matches-e-acute` reads (measured on a normal table, al-runner issue 8196); on any record, an
/// accented letter in the text or the pattern where the answer with the accents ignored differs (issue 8196: BC ignores
/// accents; only `É` in a Text value against `e` is measured).
fn at_refusal(text: &str, pattern: &str, text_value: bool, normal_record: bool) -> Option<String> {
    if text.is_ascii() && pattern.is_ascii() {
        return None;
    }
    if text_value && !normal_record && text.contains('É') {
        return Some(format!(
            "the filter '@{pattern}' on '{text}' of a temporary record (É under @ is measured on a normal record only)"
        ));
    }
    let folded = |s: &str| crate::collation::fold_accents(s);
    (like(text, pattern, true, text_value) != like(&folded(text), &folded(pattern), true, false))
        .then(|| format!("the filter '@{pattern}' on '{text}': whether @ ignores these accents is not measured"))
}

/// Whether `row` passes `filters`, every group as [`crate::filter::row_passes_checked`] reads them, or why that answer is not
/// measured. A row that a filter with a measured answer keeps out is out, whatever the other filters leave open.
pub fn row_passes_collation(row: &[Value], filters: &[FieldFilter], normal_record: bool) -> Result<bool, String> {
    let (mut or_seen, mut or_matched) = (false, false);
    let (mut open, mut or_open): (Option<String>, Option<String>) = (None, None);
    for f in filters {
        let why = f.expr.collation_refusal(&row[f.field], normal_record);
        let matched = why.is_none() && f.expr.matches_checked(&row[f.field]);
        if f.group == OR_GROUP {
            or_seen = true;
            or_matched |= matched;
            or_open = or_open.or(why);
        } else if why.is_some() {
            open = open.or(why);
        } else if !matched {
            return Ok(false);
        }
    }
    if or_seen && !or_matched && or_open.is_none() {
        return Ok(false);
    }
    match open.or(if or_matched { None } else { or_open }) {
        Some(why) => Err(why),
        None => Ok(true),
    }
}

/// Whether every filter matches its field of `row`, whatever its group, for a reader that knows whether the record is a normal
/// one: a filter whose matching is not pinned refuses; a row that a filter with a measured answer keeps out does not match;
/// else a filter whose answer is not measured ([`FilterExpr::collation_refusal`]) refuses.
pub fn all_match_on(
    filters: &[FieldFilter],
    row: &[Value],
    normal_record: bool,
) -> Result<bool, crate::native::Signal> {
    let mut open = None;
    for f in filters {
        if let Some(why) = f.expr.unpinned_match() {
            return Err(crate::native::Signal::unsupported(why));
        }
        let v = &row[f.field];
        match f.expr.collation_refusal(v, normal_record) {
            Some(why) => open = open.or(Some(why)),
            None if !f.expr.matches_checked(v) => return Ok(false),
            None => {}
        }
    }
    match open {
        Some(why) => Err(crate::native::Signal::unsupported(why)),
        None => Ok(true),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn t(s: &str) -> Value {
        Value::Text(s.to_string().into())
    }

    fn on(field: usize, expr: FilterExpr, group: i32) -> FieldFilter {
        FieldFilter {
            equal_ends: None,
            lang: crate::filter::filter_language(),
            field,
            expr,
            group,
        }
    }

    /// corpus:"Filter Collation Nordic"/Equality_Database_Expansions: `Æ` finds `AE`; no equality and no range is open.
    #[test]
    fn ae_is_answered_in_an_equality_and_a_range() {
        let same = FilterExpr::Eq(t("Baek"));
        assert!(!same.collation_open() && same.matches_checked(&t("Bæk")));
        assert!(!same.matches_checked(&t("Bak")) && !same.matches_checked(&t("BAEK")));
        let range = FilterExpr::Range(Some(t("A")), Some(t("B")));
        assert!(!range.collation_open() && range.matches_checked(&t("ærø")));
        assert!(!FilterExpr::Like("a*".into(), false).collation_open());
    }

    /// A row that a measured filter keeps out is out; a row only an unmeasured answer could let in refuses; groups as
    /// `row_passes_checked` reads them.
    #[test]
    fn a_measured_filter_that_keeps_a_row_out_decides() {
        // `@emile` on `émile`: whether `@` ignores the accent of a small letter is not measured.
        let range = FilterExpr::Like("emile".into(), true);
        let row = [t("émile"), t("X")];
        assert_eq!(
            row_passes_collation(&row, &[on(0, range.clone(), 0), on(1, FilterExpr::Eq(t("Y")), 0)], true),
            Ok(false)
        );
        assert!(row_passes_collation(&row, &[on(0, range.clone(), 0)], true).is_err());
        assert_eq!(
            row_passes_collation(&[t("Emile"), t("X")], &[on(0, range.clone(), 0)], true),
            Ok(true)
        );
        // OR group: one member that matches for certain is enough; else the open member refuses.
        let or = [on(0, range.clone(), OR_GROUP), on(1, FilterExpr::Eq(t("X")), OR_GROUP)];
        assert_eq!(row_passes_collation(&row, &or, true), Ok(true));
        let or = [on(0, range.clone(), OR_GROUP), on(1, FilterExpr::Eq(t("Y")), OR_GROUP)];
        assert!(row_passes_collation(&row, &or, true).is_err());
        // all_match_on, as a record's own filters read a loaded row.
        assert!(all_match_on(&[on(0, range.clone(), 0)], &row, true).is_err());
        assert!(!all_match_on(&[on(0, range, 0), on(1, FilterExpr::Eq(t("Y")), 0)], &row, false).unwrap());
    }
}
