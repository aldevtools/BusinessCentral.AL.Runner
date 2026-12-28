//! What the SQL `decimal(38,20)` column behind a Decimal field of a database table does to its values: it holds 20 decimals and cuts the
//! rest toward zero. A database store ([`crate::memory::MemStore::as_database`]) applies it at two places, so no writer and no reader can
//! miss it: [`store`] on every row it keeps (`MemStore::kept`) and [`compared`] on the filters of every read and every row check
//! (`MemStore::compared_filters`). A temporary table keeps and compares the values as they are. Not pinned by the corpus submodule yet: every cut
//! runs through the assumption entry `decimal-column-cuts-twenty-places`, which lists the measured writers and readers.

use crate::TableDef;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::value::{RtType, Value};
use rust_decimal::{Decimal, RoundingStrategy};
use std::borrow::Cow;

/// `d` as the column holds it, when that differs from `d`: cut toward zero after the 20th decimal (corpus PR 1427 RcAGetFind.al:749-778,
/// 1000 / 3600000 reads back as 0.00027777777777777777, 0.000000000000000000019 as 0.00000000000000000001). A value with at
/// most 20 decimals costs one compare.
fn cut(d: &Decimal) -> Option<Decimal> {
    if d.scale() <= 20 {
        return None;
    }
    let c = d.round_dp_with_strategy(20, RoundingStrategy::ToZero);
    (c != *d).then_some(c)
}

/// Whether the column changes `v`.
pub fn cuts(v: &Value) -> bool {
    matches!(v, Value::Decimal(d) if cut(d).is_some())
}

/// Whether field `i` of database table `t` is a Decimal column: a stored Decimal field, whether a key holds it or not and whether the table
/// or a table extension declares it (corpus-pr2655:"DKR Stored Value Tests"/Insert_EveryColumnKeyOrNotHoldsTwentyDecimals,
/// corpus-pr2655:"DKR Stored Value Tests"/Insert_TableExtensionFieldHoldsTwentyDecimals).
pub fn column(t: &TableDef, i: usize) -> bool {
    let f = &t.fields[i];
    f.ty == RtType::Decimal && f.stored && f.id < 2_000_000_000
}

/// The value the column holds for the value `v` of field `field`, when the column changes it.
fn held(t: &TableDef, field: usize, v: &Value) -> Option<Value> {
    let Value::Decimal(d) = v else { return None };
    let c = cut(d)?;
    column(t, field).then_some(Value::Decimal(c))
}

/// [`held`] for a value a statement compares or looks for.
pub fn column_value(t: &TableDef, field: usize, v: &Value) -> Option<Value> {
    held(t, field, v).inspect(|_| assume(Assumption::DecimalColumnCutsTwentyPlaces))
}

/// `row` (a database table's) with its Decimal fields as the columns hold them.
pub fn store(t: &TableDef, row: &mut [Value]) {
    for i in 0..t.fields.len().min(row.len()) {
        if let Some(c) = held(t, i, &row[i]) {
            if write_assumed(t, i) {
                assume(Assumption::DecimalColumnCutsTwentyPlaces);
            }
            row[i] = c;
        }
    }
}

/// Whether the cut of a value written into field `i` rests on the assumption: a field a key holds, and until the pinned corpus has
/// corpus-pr2655:"DKR Stored Value Tests"/Insert_EveryColumnKeyOrNotHoldsTwentyDecimals (`NoKey`) also a field in no key.
fn write_assumed(t: &TableDef, i: usize) -> bool {
    NO_KEY_WRITE_ASSUMED || t.keys.iter().any(|k| k.contains(&i))
}

/// The one switch for the write into a field in no key: the corpus update that pins the test above deletes this constant and its use.
const NO_KEY_WRITE_ASSUMED: bool = true;

/// `filters` as the columns of database table `t` compare them: every value of a filter on a Decimal field cut, for every filter form and
/// filter group.
pub(crate) fn compared<'a>(t: &TableDef, filters: Cow<'a, [FieldFilter]>) -> Cow<'a, [FieldFilter]> {
    if !filters.iter().any(|f| long_filter(t, f)) {
        return filters;
    }
    assume(Assumption::DecimalColumnCutsTwentyPlaces);
    let mut filters = filters.into_owned();
    for f in &mut filters {
        if column(t, f.field) {
            each_value(&mut f.expr, &mut |d| *d = cut(d).unwrap_or(*d));
        }
    }
    Cow::Owned(filters)
}

/// Whether `f` filters a Decimal column by a value the column cuts.
pub fn long_filter(t: &TableDef, f: &FieldFilter) -> bool {
    column(t, f.field) && expr_cuts(&f.expr)
}

/// Whether a filter expression holds a value the column cuts.
fn expr_cuts(e: &FilterExpr) -> bool {
    use FilterExpr as F;
    match e {
        F::Range(a, b) => a.as_ref().is_some_and(cuts) || b.as_ref().is_some_and(cuts),
        F::Eq(v) | F::RangeSame(v) | F::Ne(v) | F::Lt(v) | F::Le(v) | F::Gt(v) | F::Ge(v) => cuts(v),
        F::Or(es) | F::And(es) => es.iter().any(expr_cuts),
        F::UnpinnedText(inner) | F::NumCode(inner) | F::UnpinnedMatch(inner, _) => expr_cuts(inner),
        F::Like(..)
        | F::NotLike(..)
        | F::AtSignAlone(_)
        | F::AtSignAloneCode(_)
        | F::EmptyViewValue
        | F::TrimmedIn(_) => false,
    }
}

/// Runs `change` on every Decimal value of `e`.
pub fn each_value(e: &mut FilterExpr, change: &mut dyn FnMut(&mut Decimal)) {
    use FilterExpr as F;
    let mut one = |v: &mut Value| {
        if let Value::Decimal(d) = v {
            change(d);
        }
    };
    match e {
        F::Range(a, b) => {
            a.iter_mut().for_each(&mut one);
            b.iter_mut().for_each(one);
        }
        F::Eq(v) | F::RangeSame(v) | F::Ne(v) | F::Lt(v) | F::Le(v) | F::Gt(v) | F::Ge(v) => one(v),
        F::Or(es) | F::And(es) => es.iter_mut().for_each(|e| each_value(e, change)),
        F::UnpinnedText(inner) | F::NumCode(inner) | F::UnpinnedMatch(inner, _) => each_value(inner, change),
        F::Like(..)
        | F::NotLike(..)
        | F::AtSignAlone(_)
        | F::AtSignAloneCode(_)
        | F::EmptyViewValue
        | F::TrimmedIn(_) => {}
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::str::FromStr;

    #[test]
    fn cuts_toward_zero_after_twenty_decimals() {
        let d = |s: &str| Decimal::from_str(s).unwrap();
        assert_eq!(cut(&(d("1000") / d("3600000"))), Some(d("0.00027777777777777777")));
        assert_eq!(cut(&d("-0.000000000000000000019")), Some(d("-0.00000000000000000001")));
        assert_eq!(cut(&d("0.1")), None);
        assert_eq!(cut(&d("0.00000000000000000001")), None);
    }
}
