//! What the SQL `decimal(38,20)` column behind a Decimal field of a database table does to its values: it holds 20
//! decimals and cuts the rest toward zero. Not pinned by the corpus submodule yet: every cut runs through the assumption entry
//! `decimal-column-cuts-twenty-places` (corpus PR 2547 DecimalKeyCutShapeTables.al, corpus PR 2655 DecimalKeyCutStoredValue.al). One rule for every
//! stored Decimal field ([`column`]): what every writer stores and what every lookup, scan position and filter compares. A temporary table
//! keeps the values as they are.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use rust_decimal::{Decimal, RoundingStrategy};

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
fn cuts(v: &Value) -> bool {
    matches!(v, Value::Decimal(d) if cut(d).is_some())
}

/// Whether field `i` of database table `t` is a Decimal column: a stored Decimal field, whether a key holds it or not and whether the table
/// or a table extension declares it (corpus-pr2655:"DKR Stored Value Tests"/Insert_EveryColumnKeyOrNotHoldsTwentyDecimals,
/// corpus-pr2655:"DKR Stored Value Tests"/Insert_TableExtensionFieldHoldsTwentyDecimals).
fn column(t: &TableDef, i: usize) -> bool {
    let f = &t.fields[i];
    f.ty == RtType::Decimal && f.stored && f.id < 2_000_000_000
}

/// Whether key `k` of database table `t` is a [`plain_secondary_key`] that holds field `i` alone.
pub(crate) fn plain_secondary_key_on(t: &TableDef, schema: &al_ir::Table, k: usize, i: usize) -> bool {
    schema.keys[k].as_slice() == [i] && plain_secondary_key(t, schema, k)
}

/// Whether key `k` of database table `t` is a secondary key that the table itself declares (no table extension) with no
/// properties (`Enabled = false`, `Unique`, `SumIndexFields`, ...).
pub(crate) fn plain_secondary_key(t: &TableDef, schema: &al_ir::Table, k: usize) -> bool {
    k > 0
        && schema.key_declared_in.get(k) == Some(&Some(t.object))
        && schema.key_props.get(k).is_some_and(Vec::is_empty)
}

/// Whether field `i` is alone in exactly one key, a secondary key the table declares whose one property is `Unique = true`
/// (corpus:table:"REC Decimal Unique" `key(UniqueAmount; Amount) { Unique = true; }`): the shape the temporary-table lookup is pinned for.
fn unique_alone(t: &TableDef, schema: &al_ir::Table, i: usize) -> bool {
    let mut holding = schema.keys.iter().enumerate().filter(|(_, key)| key.contains(&i));
    let (Some((key, fields)), None) = (holding.next(), holding.next()) else {
        return false;
    };
    key != 0
        && column(t, i)
        && fields.as_slice() == [i]
        && schema.fields.get(i).is_some_and(|s| s.declared_in == Some(t.object))
        && schema.key_declared_in.get(key) == Some(&Some(t.object))
        && matches!(schema.key_props.get(key).map(Vec::as_slice),
            Some([(n, v)]) if n.eq_ignore_ascii_case("Unique") && v.trim().eq_ignore_ascii_case("true"))
}

/// The value the column holds for the value `v` of field `field`, when the column changes it: the one compare rule of a stored table. Every
/// writer stores it, and every lookup, scan position and filter compares it (the rule of issue 10979).
fn column_value(t: &TableDef, field: usize, v: &Value) -> Option<Value> {
    let Value::Decimal(d) = v else { return None };
    let c = cut(d)?;
    column(t, field).then(|| {
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
        Value::Decimal(c)
    })
}

/// `row` (a stored table's) with its Decimal fields as the columns hold them: before it is written and before the unique keys compare it
/// (DecimalKeyCutPk.al, DecimalKeyCutUq.al `insert_*`, `modify_*`, `rename_*`; cells `Dup_28`: a second Insert of the long value is refused on
/// Pk, Uq, Cuq and Pk2, and allowed on Cpk and Nk, where the other key field differs).
pub(crate) fn store(t: &TableDef, row: &mut [Value]) {
    for i in 0..t.fields.len().min(row.len()) {
        if let Some(c) = column_value(t, i, &row[i]) {
            row[i] = c;
        }
    }
}

/// The primary key `pk` of a stored table as the column holds it: `Get`, `Find('=')`, `Modify`, `Rename` and `Delete` look for the cut value
/// (DecimalKeyCutPk.al `get_*`, `find_eq`, `modify_blind`, `rename_*`, `delete_blind`; cells `FindEq_28` `get`, `Pos_*_Mark` `modify`, `delete`).
pub(crate) fn stored_key(t: &TableDef, pk: Vec<Value>) -> Vec<Value> {
    stored_position(t, 0, pk)
}

/// Whether a key holds a Decimal value the column cuts (one compare per value).
pub(crate) fn key_cuts(pk: &[Value]) -> bool {
    pk.iter().any(cuts)
}

/// The scan position `pos` (the values of key `key` of a stored table, then the primary key) as the column compares it: `Next`, `Find('>')`,
/// `Find('<')` and the neighbour steps of a Find with several characters start from the cut value, so a variable that kept the long value after
/// a write never steps to its own row (cells `Pos_*_Nav` `dc_next_back` -1:1, `dc_next` 1:3, `dc_find_gt` 3, `dc_find_lt` 1; DecimalKeyCutPk.al,
/// DecimalKeyCutUq.al `find_ge`, `find_le`).
pub(crate) fn stored_position(t: &TableDef, key: usize, mut pos: Vec<Value>) -> Vec<Value> {
    let fields = t.keys[key]
        .iter()
        .chain(t.keys[0].iter().filter(|f| !t.keys[key].contains(f)));
    for (slot, &field) in fields.enumerate() {
        if let Some(c) = pos.get(slot).and_then(|v| column_value(t, field, v)) {
            pos[slot] = c;
        }
    }
    pos
}

/// Whether `Find('=')` of a record whose current key is the secondary key `key` finds no row because a Decimal value of that key in the lookup
/// (`fields`) is not the value `row` holds. A stored table: any secondary key that holds the field, unique or not, compares the value as given,
/// so a lookup of more than 20 decimals finds nothing against the row stored cut, while the primary key finds the row by its cut value (cells
/// `FindEq_28`, `Pos_*_Nav` `dc_find_eq`: none on Uq, Cuq and Nk, row 2 on Pk, Pk2, Cpk and under the Id key; DecimalKeyCutUq.al `find_eq`,
/// `find_eq_noid`). A temporary table, which holds every decimal: the unique key alone (DecimalKeyCutRefTmp.al `TmpUq_S28_L20`, `TmpUq_S28_L21`,
/// `TmpUq_S28_L28`). A Find with several characters does not ask this (cells `find_eqlt`, `find_eqgt`, `find_eqltgt`: row 2 on every shape).
pub(crate) fn secondary_lookup_misses(
    t: &TableDef,
    schema: &al_ir::Table,
    key: usize,
    temporary: bool,
    fields: &[Value],
    row: &[Value],
) -> bool {
    let Some(held) = t.keys.get(key) else { return false };
    let miss = held.iter().any(|&field| {
        // Measured: a value of more than 20 decimals on either side (the lookup, or the row of a temporary table).
        matches!((fields.get(field), row.get(field)),
            (Some(Value::Decimal(a)), Some(Value::Decimal(b))) if a != b && (cut(a).is_some() || cut(b).is_some()))
            && if temporary {
                unique_alone(t, schema, field)
            } else {
                column(t, field)
            }
    });
    if miss {
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
    }
    miss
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

/// `e` with every Decimal value as the column holds it.
fn cut_expr(e: &mut FilterExpr) {
    use FilterExpr as F;
    let one = |v: &mut Value| {
        if let Value::Decimal(d) = v
            && let Some(c) = cut(d)
        {
            *d = c;
        }
    };
    match e {
        F::Range(a, b) => {
            a.iter_mut().for_each(one);
            b.iter_mut().for_each(one);
        }
        F::Eq(v) | F::RangeSame(v) | F::Ne(v) | F::Lt(v) | F::Le(v) | F::Gt(v) | F::Ge(v) => one(v),
        F::Or(es) | F::And(es) => es.iter_mut().for_each(cut_expr),
        F::UnpinnedText(inner) | F::NumCode(inner) | F::UnpinnedMatch(inner, _) => cut_expr(inner),
        F::Like(..)
        | F::NotLike(..)
        | F::AtSignAlone(_)
        | F::AtSignAloneCode(_)
        | F::EmptyViewValue
        | F::TrimmedIn(_) => {}
    }
}

/// Whether `e` is one value (SetRange of one value, SetFilter('%1')).
fn one_value(e: &FilterExpr) -> bool {
    use FilterExpr as F;
    match e {
        F::Range(Some(a), Some(b)) => a.identical(b),
        F::Eq(_) | F::RangeSame(_) => true,
        _ => false,
    }
}

/// The record methods that read the rows of a filter as a set ([`read_filters`]).
fn set_statement(op: al_builtins::record_op::RecordOp) -> bool {
    use al_builtins::record_op::RecordOp as Op;
    matches!(
        op,
        Op::Count | Op::IsEmpty | Op::CalcSums | Op::ModifyAll | Op::DeleteAll
    )
}

/// The filters a stored table's read compares: every value of a filter on a Decimal field is compared as the column holds it, for every
/// filter form and filter group and every read and write statement (cells `R_<form>_28` and `W_<form>_28` on the shapes Pk, Uq, Cpk, Cuq, Pk2
/// and Nk, forms eq, eqf, fg2, lt, gt, le, ge, ne, rngto, rngfrom and or; `Flow`; DecimalKeyCutPk.al, DecimalKeyCutUq.al `range`, `filter_*`).
/// The one exception: a one-value filter with more than 20 decimals on the field that is the whole primary key. A set statement (`set`: Count,
/// IsEmpty, CalcSums, ModifyAll, DeleteAll) compares it cut and sees the row; every statement that fetches rows compares the value as given and
/// finds nothing (cells `R_eq_28`, `R_eqf_28`, `R_fg2_28` on Pk and Pk2: `count` 1, `isempty` No, `calcsums` 10, `walk_first`, `walk_last`,
/// `walk_set` none; DecimalKeyCutPk.al `range_findlast`, `range_findset`), and so do the row-by-row passes of ModifyAll and DeleteAll, which
/// read through a cursor (cells `W_eq_28` on PkT and PkS: log 0). `statement` is whether a record statement of AL code runs, and then whether
/// it is a set statement on the record ([`crate::Session::decimal_statement`]); without one the read is the runtime's own ([`own_read`]).
pub(crate) fn read_filters(
    t: &TableDef,
    schema: &al_ir::Table,
    filters: &mut [FieldFilter],
    statement: Option<bool>,
) -> Result<(), Signal> {
    for f in filters {
        if !expr_cuts(&f.expr) || !column(t, f.field) {
            continue;
        }
        let Some(set) = statement else {
            own_read(t, schema, f)?;
            continue;
        };
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
        if set || !whole_key_value(t, f) {
            cut_expr(&mut f.expr);
        }
    }
    Ok(())
}

/// A read the runtime makes itself, outside a record statement of AL code (`statement` of [`read_filters`] is `None`), such as a page's read
/// of its rows: it keeps main's result, because BC's page compares the filter value in a third way that no cell explains (cells `ListPage`
/// `page_ge` none and `page_lt` 123 on every shape, where the rows hold a value below, at and above the cut value: issue 11218). Main compared
/// the value as given, and refused the field that is alone in its one key, a plain secondary key the table declares.
fn own_read(t: &TableDef, schema: &al_ir::Table, f: &FieldFilter) -> Result<(), Signal> {
    let mut holding = schema.keys.iter().enumerate().filter(|(_, key)| key.contains(&f.field));
    let (Some((key, fields)), None) = (holding.next(), holding.next()) else {
        return Ok(());
    };
    let plain_alone = key > 0
        && fields.as_slice() == [f.field]
        && schema
            .fields
            .get(f.field)
            .is_some_and(|s| s.declared_in == Some(t.object))
        && schema.key_declared_in.get(key) == Some(&Some(t.object))
        && schema.key_props.get(key).is_some_and(Vec::is_empty);
    if plain_alone {
        return Err(Signal::unsupported(format!(
            "a read of a page, a report or the runtime itself through a filter on field {} of table {} with a Decimal value of more than 20 decimals (how it compares the value is not measured)",
            t.fields[f.field].name, t.name
        )));
    }
    Ok(())
}

/// Whether `f` is one value on the field that is the whole primary key (the exception of [`read_filters`]).
fn whole_key_value(t: &TableDef, f: &FieldFilter) -> bool {
    t.keys[0].as_slice() == [f.field] && one_value(&f.expr)
}

impl crate::Session {
    /// Notes that AL code runs `method` on `rec` (a Record or a RecordRef), until the returned value is put back with
    /// [`Session::end_decimal_read`]: the statement the filters of `rec` are compared for ([`Session::decimal_statement`]).
    pub(crate) fn begin_decimal_read(
        &mut self,
        method: al_builtins::record_op::RecordOp,
        rec: &crate::records::Rec,
    ) -> Option<(usize, al_builtins::record_op::RecordOp)> {
        self.decimal_read_op
            .replace((std::rc::Rc::as_ptr(rec) as usize, method))
    }

    /// Ends the read [`Session::begin_decimal_read`] noted, back to what it replaced.
    pub(crate) fn end_decimal_read(&mut self, before: Option<(usize, al_builtins::record_op::RecordOp)>) {
        self.decimal_read_op = before;
    }

    /// Whether a record statement of AL code runs, and then whether it is a set statement on `rec` ([`read_filters`]). `None` is a read no
    /// record statement started, such as a page's own read of its rows ([`own_read`]).
    pub(crate) fn decimal_statement(&self, rec: &crate::records::Rec) -> Option<bool> {
        let (ptr, op) = self.decimal_read_op?;
        Some(ptr == std::rc::Rc::as_ptr(rec) as usize && set_statement(op))
    }

    /// Whether bulk write `method` on `rec` finds nothing: the exception of [`read_filters`] for a ModifyAll or DeleteAll that must go row
    /// by row ([`Session::bulk_goes_by_row`]: a trigger of the table or of an extension with RunTrigger, a subscriber, a database trigger;
    /// corpus-pr2655:"DKR ModifyAll Tests", corpus-pr2655:"DKR DeleteAll Tests").
    pub(crate) fn decimal_fetch_finds_nothing(
        &mut self,
        rec: &crate::records::Rec,
        t: &TableDef,
        method: al_builtins::record_op::RecordOp,
        args: &[Value],
    ) -> Result<bool, Signal> {
        let whole = {
            let r = rec.borrow();
            !r.temporary
                && r.filters
                    .iter()
                    .any(|f| expr_cuts(&f.expr) && column(t, f.field) && whole_key_value(t, f))
        };
        let found = whole && self.bulk_goes_by_row(rec, method, args)?;
        if found {
            assume(Assumption::DecimalColumnCutsTwentyPlaces);
        }
        Ok(found)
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
