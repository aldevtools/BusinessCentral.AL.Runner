//! A filter that is a list (`4|2|3`), read as ranges: BC puts the parts into an ordered list of ranges, one after the other, and
//! joins the ones that touch, before it takes a bound from the filter. A list that is one range after that has bounds; more
//! ranges are an error that names the joined list.
//!
//! Entry points: `join` (the ranges, or `None` for a list this module does not know), `list_text` (the list as the error
//! writes it), `list_with_pattern`. Every fact here is measured in corpus "LT P68 Range MinMax" (GetRange_*,
//! assumption `filter-list-ranges-joined`).

use crate::collation::text_key_order;
use crate::filter::FilterExpr;
use crate::ops;
use crate::value::Value;
use std::cmp::Ordering;

/// What is left of a list after the join.
#[derive(Debug, Clone)]
pub enum Joined {
    /// One range; [`FilterExpr::EmptyViewValue`] (`==`) when every value passes.
    One(FilterExpr),
    /// The ranges, lowest first; `<>v` stands for the two ranges around `v`.
    Several(Vec<FilterExpr>),
}

/// An end of a range: the value and whether it belongs to the range; `None` is an open end.
type End = Option<(Value, bool)>;

struct Span {
    low: End,
    high: End,
}

/// The ranges of the list `e`. `None` when `e` is no list, or holds a part or a value whose place in the join is not measured
/// (a wildcard, a nested list, `&`, another type, a letter outside [`known_text`]).
pub fn join(e: &FilterExpr) -> Option<Joined> {
    let FilterExpr::Or(parts) = e else { return None };
    let mut spans = Vec::with_capacity(parts.len());
    for part in parts {
        push_spans(part, &mut spans)?;
    }
    let first = spans.iter().find_map(|s| s.low.as_ref().or(s.high.as_ref()))?.0.clone();
    let ends = || spans.iter().flat_map(|s| [&s.low, &s.high]).flatten();
    if !ends().all(|(v, _)| known_value(v) && same_type(v, &first)) {
        return None;
    }
    let joined = spans.into_iter().fold(Vec::with_capacity(parts.len()), insert);
    Some(match joined.as_slice() {
        [only] => Joined::One(only.expr()),
        [
            Span {
                low: None,
                high: Some((v, false)),
            },
            Span {
                low: Some((w, false)),
                high: None,
            },
        ] if order(v, w).is_eq() => Joined::Several(vec![FilterExpr::Ne(v.clone())]),
        many => Joined::Several(many.iter().map(Span::expr).collect()),
    })
}

/// Puts `next` into the ordered ranges. It joins the first range that starts at or before it and takes it up, else it gets a
/// place of its own; the ranges behind that place then join it where they can. The written order counts for `<4` and `>3` only:
/// `<4|>3|4` passes every value (4 joins `<4`), `>3|4|<4` stays two ranges (4 is in `>3` before `<4` comes).
fn insert(ranges: Vec<Span>, next: Span) -> Vec<Span> {
    let mut next = Some(next);
    let mut out: Vec<Span> = Vec::with_capacity(ranges.len() + 1);
    for range in ranges {
        if let Some(new) = next.take() {
            if low_order(&range.low, &new.low).is_le() {
                out.push(range);
                next = take_up(&mut out, new);
                continue;
            }
            out.push(new);
        }
        let rest = take_up(&mut out, range);
        out.extend(rest);
    }
    out.extend(next);
    out
}

/// Joins `next`, which starts at or above the start of the last range, to that range; gives it back when the two stay apart. A
/// range that ends at or below the end of the last one is dropped, also a reversed one that starts above it (`3..1|2`).
fn take_up(ranges: &mut [Span], next: Span) -> Option<Span> {
    let last = ranges.last_mut()?;
    if high_order(&next.high, &last.high).is_gt() {
        if !touches(last, &next) {
            return Some(next);
        }
        last.high = next.high;
    }
    None
}

/// The joined list as the error text writes it, from the texts of its parts: neighbors are paired, then the pairs, and so on,
/// and the right side of a pair stands in brackets when it is a list itself (`1|2|(3|4)|5`).
pub fn list_text(parts: &[String]) -> String {
    let mut level: Vec<(String, bool)> = parts.iter().map(|p| (p.clone(), false)).collect();
    while level.len() > 1 {
        level = level
            .chunks(2)
            .map(|pair| match pair {
                [(left, _), (right, true)] => (format!("{left}|({right})"), true),
                [(left, _), (right, false)] => (format!("{left}|{right}"), true),
                rest => rest[0].clone(),
            })
            .collect();
    }
    level.pop().map(|(text, _)| text).unwrap_or_default()
}

/// Whether `e` is a list with at least one wildcard or `@` pattern, also a negated one (`<>A*`), beside other patterns, values,
/// ranges and comparisons: BC finds no range in it, whatever the other parts are. Measured on Code and Text fields, for the
/// texts of `known_pattern` and the values of `known_beside_pattern`. A nested list and `&` are not.
pub fn list_with_pattern(e: &FilterExpr) -> bool {
    use FilterExpr as F;
    let plain = |p: &F| match p {
        F::Eq(v) | F::RangeSame(v) | F::Lt(v) | F::Le(v) | F::Gt(v) | F::Ge(v) | F::Ne(v) => known_beside_pattern(v),
        F::Range(a, b) => a.iter().chain(b).all(known_beside_pattern),
        _ => false,
    };
    let F::Or(parts) = e else { return false };
    parts.iter().any(known_pattern) && parts.iter().all(|p| known_pattern(p) || plain(p))
}

fn push_spans(part: &FilterExpr, out: &mut Vec<Span>) -> Option<()> {
    use FilterExpr as F;
    let end = |v: &Value, inside: bool| Some((v.clone(), inside));
    let (low, high) = match part {
        F::Eq(v) | F::RangeSame(v) => (end(v, true), end(v, true)),
        F::Range(None, None) => return None,
        // The ends of a reversed range stay as written.
        F::Range(a, b) => (
            a.as_ref().and_then(|v| end(v, true)),
            b.as_ref().and_then(|v| end(v, true)),
        ),
        F::Lt(v) => (None, end(v, false)),
        F::Le(v) => (None, end(v, true)),
        F::Gt(v) => (end(v, false), None),
        F::Ge(v) => (end(v, true), None),
        F::Ne(v) => {
            out.push(Span {
                low: None,
                high: end(v, false),
            });
            (end(v, false), None)
        }
        _ => return None,
    };
    out.push(Span { low, high });
    Some(())
}

impl Span {
    fn expr(&self) -> FilterExpr {
        use FilterExpr as F;
        match (&self.low, &self.high) {
            (None, None) => F::EmptyViewValue,
            (None, Some((v, true))) => F::Le(v.clone()),
            (None, Some((v, false))) => F::Lt(v.clone()),
            (Some((v, true)), None) => F::Ge(v.clone()),
            (Some((v, false)), None) => F::Gt(v.clone()),
            (Some((a, _)), Some((b, _))) if order(a, b).is_eq() => F::Eq(a.clone()),
            (Some((a, _)), Some((b, _))) => F::Range(Some(a.clone()), Some(b.clone())),
        }
    }
}

/// Whether `next`, which starts at or above the start of `last` and ends above its end, continues it.
fn touches(last: &Span, next: &Span) -> bool {
    let (Some((high, high_in)), Some((low, low_in))) = (&last.high, &next.low) else {
        return true;
    };
    match order(low, high) {
        Ordering::Less => !empty_gap(last, next),
        Ordering::Equal => *high_in || *low_in,
        Ordering::Greater => *high_in && *low_in && follows(high, low),
    }
}

/// Whether the two are `<4` and `>3`, where 4 follows 3: they stay two ranges, although no value lies between.
fn empty_gap(last: &Span, next: &Span) -> bool {
    matches!((&last.high, &next.low), (Some((high, false)), Some((low, false))) if follows(low, high))
}

/// Whether `b` is the next value after `a`, for the types whose neighbors join (an Option and an Enum by ordinal). Values of the
/// other types never join by being neighbors, not even two days.
fn follows(a: &Value, b: &Value) -> bool {
    matches!((whole(a), whole(b)), (Some(a), Some(b)) if a.checked_add(1) == Some(b))
}

/// The value as a whole number, for the types whose neighbors join.
fn whole(v: &Value) -> Option<i64> {
    match v {
        Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => Some(i64::from(*n)),
        Value::BigInteger(n) | Value::Duration(n) => Some(*n),
        _ => None,
    }
}

fn low_order(a: &End, b: &End) -> Ordering {
    match (a, b) {
        (None, None) => Ordering::Equal,
        (None, _) => Ordering::Less,
        (_, None) => Ordering::Greater,
        (Some((a, a_in)), Some((b, b_in))) => order(a, b).then(b_in.cmp(a_in)),
    }
}

/// The order of two upper ends. `<4` and `<=3` are the same end where neighbors join, so the one that came first stays
/// (`<=3|<4` has the bound 3, `<4|<=3` the bound 4).
fn high_order(a: &End, b: &End) -> Ordering {
    match (a, b) {
        (None, None) => Ordering::Equal,
        (None, _) => Ordering::Greater,
        (_, None) => Ordering::Less,
        (Some((a, false)), Some((b, true))) if follows(b, a) => Ordering::Equal,
        (Some((a, true)), Some((b, false))) if follows(a, b) => Ordering::Equal,
        (Some((a, a_in)), Some((b, b_in))) => order(a, b).then(a_in.cmp(b_in)),
    }
}

/// The order of two values that passed [`known_value`]. Text and Code have the order of a key: `ax` before `AX`, `10` before `9`.
fn order(a: &Value, b: &Value) -> Ordering {
    match (a, b) {
        (Value::Text(a), Value::Text(b)) | (Value::Code(a), Value::Code(b)) => text_key_order(a, b),
        (Value::Option(a, _), Value::Option(b, _)) | (Value::Enum(_, a), Value::Enum(_, b)) => a.cmp(b),
        _ => ops::compare(a, b).unwrap_or(Ordering::Equal),
    }
}

fn same_type(a: &Value, b: &Value) -> bool {
    match (a, b) {
        (Value::Enum(a, _), Value::Enum(b, _)) => a == b,
        _ => std::mem::discriminant(a) == std::mem::discriminant(b),
    }
}

/// The types measured. A blank Time and a blank DateTime are not (a blank Date, Code and Text are).
fn known_value(v: &Value) -> bool {
    match v {
        Value::Integer(_)
        | Value::BigInteger(_)
        | Value::Decimal(_)
        | Value::Duration(_)
        | Value::Date(..)
        | Value::Option(..)
        | Value::Enum(..) => true,
        Value::Time(t) | Value::DateTime(t) => *t != 0,
        Value::Text(t) | Value::Code(t) => !t.has_marker() && known_text(t),
        _ => false,
    }
}

/// Whether the place of the text is measured: letters `A` to `Z`, digits, `ä`, and a blank or a hyphen between them.
fn known_text(t: &str) -> bool {
    let inner = |c: char| matches!(c, ' ' | '-');
    !t.starts_with(inner)
        && !t.ends_with(inner)
        && t.chars()
            .all(|c| c.is_ascii_alphanumeric() || matches!(c, 'ä' | 'Ä') || inner(c))
}

/// Whether the error text of the pattern is measured (GetRange_CodePatternsInAList_*, GetRange_CodePatternSigns_*, the same for
/// Text): letters `A` to `Z`, digits and wildcards in every pattern; an apostrophe, or the other letters and signs below, only in
/// one that is not negated, and a sign only behind a letter or digit. A blank at the start or the end keeps the old answer: BC
/// writes such a pattern in quotes, the runner does not.
fn known_pattern(e: &FilterExpr) -> bool {
    let (t, signs, letters) = match e {
        FilterExpr::NotLike(t, _) => (t, "", ""),
        FilterExpr::Like(t, at_sign) if *at_sign || t.contains('\'') => (t, "'", ""),
        FilterExpr::Like(t, _) => (t, " _.-%&()|=<", "éÉäÄß"),
        _ => return false,
    };
    let mut behind_letter = false;
    !t.is_empty()
        && !t.ends_with(' ')
        && t.chars().all(|c| {
            let letter = c.is_ascii_alphanumeric() || letters.contains(c);
            let known = letter || matches!(c, '*' | '?') || (behind_letter && signs.contains(c));
            behind_letter = letter;
            known
        })
}

/// Whether the value is measured beside a pattern, where its place does not count, only how the error writes it: as `known_text`,
/// and the signs below (GetRange_CodePatternBesidePunctuation_*, GetRange_TextPatternBesideQuotedValue_*). A blank at the start or
/// the end is not: BC puts such a Text in quotes.
fn known_beside_pattern(v: &Value) -> bool {
    let (Value::Text(t) | Value::Code(t)) = v else {
        return false;
    };
    let signs = |c: char| matches!(c, '\'' | '|' | '(' | '*' | '.');
    !t.has_marker() && known_text(&t.replace(signs, "A"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_list_text_puts_the_right_side_of_a_pair_in_brackets() {
        // corpus "LT P68 Range MinMax"/GetRange_ManyRanges_ErrorTextHasBrackets
        let text = |n: usize| list_text(&(1..=n).map(|i| i.to_string()).collect::<Vec<_>>());
        assert_eq!(text(1), "1");
        assert_eq!(text(3), "1|2|3");
        assert_eq!(text(5), "1|2|(3|4)|5");
        assert_eq!(text(8), "1|2|(3|4)|(5|6|(7|8))");
        assert_eq!(text(17), "1|2|(3|4)|(5|6|(7|8))|(9|10|(11|12)|(13|14|(15|16)))|17");
    }

    #[test]
    fn a_list_outside_the_measured_shapes_is_not_joined() {
        let list = |a, b| join(&FilterExpr::Or(vec![a, b]));
        let text = |s: &str| FilterExpr::Eq(Value::Text(s.into()));
        assert!(list(text("ax"), text("bx")).is_some());
        assert!(list(text("ax"), text("b_x")).is_none());
        assert!(list(text("ax"), FilterExpr::Like("b*".into(), false)).is_none());
        let int = |n| FilterExpr::Eq(Value::Integer(n));
        assert!(list(int(1), FilterExpr::Or(vec![int(2), int(3)])).is_none());
        assert!(list(int(1), FilterExpr::Eq(Value::BigInteger(2))).is_none());
        assert!(list(FilterExpr::Eq(Value::Time(0)), FilterExpr::Eq(Value::Time(5))).is_none());
    }

    #[test]
    fn a_pattern_counts_beside_values_ranges_and_comparisons() {
        let like = || FilterExpr::Like("A*".into(), false);
        let eq = || FilterExpr::Eq(Value::Code("A3".into()));
        let list = |parts: Vec<FilterExpr>| list_with_pattern(&FilterExpr::Or(parts));
        assert!(list(vec![like(), eq()]));
        assert!(list(vec![
            FilterExpr::Lt(Value::Code("A3".into())),
            eq(),
            like(),
            like()
        ]));
        assert!(!list(vec![eq(), eq()]));
        assert!(!list(vec![like(), FilterExpr::Or(vec![eq(), eq()])]));
        assert!(!list(vec![like(), FilterExpr::And(vec![eq(), eq()])]));
        assert!(!list_with_pattern(&like()));
    }

    #[test]
    fn the_largest_whole_number_has_no_neighbor() {
        let e = FilterExpr::Or(vec![
            FilterExpr::Eq(Value::BigInteger(i64::MAX)),
            FilterExpr::Eq(Value::BigInteger(i64::MIN)),
        ]);
        assert!(matches!(join(&e), Some(Joined::Several(r)) if r.len() == 2));
    }
}
