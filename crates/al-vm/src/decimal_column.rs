//! What the SQL `decimal(38,20)` column behind a Decimal field of a database table does to its values: it holds 20
//! decimals and cuts the rest toward zero. Not pinned yet: every cut runs through the assumption entry
//! `decimal-column-cuts-twenty-places` (measured in open corpus pull request 1427, RcAGetFind.al:749-842 there), and only for the field
//! shape, writers and readers that probe measures. A temporary table, and every other field shape, keep the values as they are.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use rust_decimal::{Decimal, RoundingStrategy};

/// `d` as the column holds it, when that differs from `d`: cut toward zero after the 20th decimal (RcAGetFind.al:749-778 in open corpus PR 1427,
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

/// The shapes of a Decimal field the column cuts: a Normal Decimal field the table itself declares, held by exactly one key that holds that
/// field alone and that the table itself declares.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Shape {
    /// A secondary key with no properties (corpus:table:"LT RcA Main" `Amt`, `key(ByAmt; Amt)`).
    Plain,
    /// A secondary key whose one property is `Unique = true` (corpus:table:"REC Decimal Unique" `key(UniqueAmount; Amount) { Unique = true; }`).
    Unique,
    /// The primary key, with no properties or `Clustered = true` alone (corpus:table:"LT RcA DecKey" `key(PK; Dc)`).
    PrimaryKey,
}

fn shape_of(t: &TableDef, schema: &al_ir::Table, i: usize) -> Option<Shape> {
    let f = &t.fields[i];
    let holding: Vec<usize> = schema
        .keys
        .iter()
        .enumerate()
        .filter(|(_, key)| key.contains(&i))
        .map(|(k, _)| k)
        .collect();
    let held_alone = f.ty == RtType::Decimal
        && f.stored
        && f.id < 2_000_000_000
        && schema.fields.get(i).is_some_and(|s| s.declared_in == Some(t.object))
        && holding.len() == 1
        && schema.keys[holding[0]].as_slice() == [i]
        && schema.key_declared_in.get(holding[0]) == Some(&Some(t.object));
    if !held_alone {
        return None;
    }
    let key = holding[0];
    let prop = |name: &str, value: &str| {
        matches!(schema.key_props.get(key).map(Vec::as_slice),
            Some([(n, v)]) if n.eq_ignore_ascii_case(name) && v.trim().eq_ignore_ascii_case(value))
    };
    let no_props = schema.key_props.get(key).is_some_and(Vec::is_empty);
    match key {
        0 if no_props || prop("Clustered", "true") => Some(Shape::PrimaryKey),
        0 => None,
        _ if no_props => Some(Shape::Plain),
        _ if prop("Unique", "true") => Some(Shape::Unique),
        _ => None,
    }
}

/// Whether field `i` is the measured plain shape (main's: a secondary key with no properties).
pub(crate) fn measured_field(t: &TableDef, schema: &al_ir::Table, i: usize) -> bool {
    shape_of(t, schema, i) == Some(Shape::Plain)
}

/// Which write hands a row to the columns.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Write {
    /// An Insert, and whether it runs the trigger.
    Insert {
        run: bool,
    },
    /// A Modify, and whether it runs the trigger.
    Modify {
        run: bool,
    },
    Rename,
}

/// Cuts the Decimal values of `row` (a database table's) as the columns hold them. The primary key and the unique key shapes are cut for every
/// writer ([`cut_keys`]: DecimalKeyCutPk.al, DecimalKeyCutUq.al `insert_*`, `modify_*`, `rename_*`; RcAGetFind.al Record_*_UniqueHighScaleDecimal_StoresTruncatedValue). The plain shape is measured for an `Insert()` and a
/// `Modify()` that AL code calls on a Record variable (`by_al`), without the trigger (RcAGetFind.al:749-778, :780-799 in open corpus PR 1427);
/// any other write of a value the column cuts into a plain-shape field is refused.
pub(crate) fn store(
    t: &TableDef,
    schema: &al_ir::Table,
    row: &mut [Value],
    write: Write,
    by_al: bool,
) -> Result<(), Signal> {
    cut_keys(t, schema, row);
    for i in 0..t.fields.len().min(row.len()) {
        let Value::Decimal(d) = &row[i] else { continue };
        let Some(c) = cut(d) else { continue };
        if !measured_field(t, schema, i) {
            continue;
        }
        let measured = by_al && matches!(write, Write::Insert { run: false } | Write::Modify { run: false });
        if !measured {
            return Err(Signal::unsupported(format!(
                "a write other than Record.Insert() or Record.Modify() called by AL of a Decimal value with more than 20 decimals into field {} of table {} (what the column holds is not measured for it)",
                t.fields[i].name, t.name
            )));
        }
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
        row[i] = Value::Decimal(c);
    }
    Ok(())
}

/// The value the column holds for a value of a primary key or unique key field: the one value every writer and every lookup of a stored table
/// uses (the rule of issue 10979).
fn key_column(t: &TableDef, schema: &al_ir::Table, field: usize, v: &Value) -> Option<Value> {
    let Value::Decimal(d) = v else { return None };
    let c = cut(d)?;
    matches!(shape_of(t, schema, field), Some(Shape::PrimaryKey | Shape::Unique)).then(|| {
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
        Value::Decimal(c)
    })
}

/// `row` with the values of its primary key and unique key Decimal fields as the column holds them (a stored table's row: before it is written,
/// before the unique keys compare it).
pub(crate) fn cut_keys(t: &TableDef, schema: &al_ir::Table, row: &mut [Value]) {
    for i in 0..t.fields.len().min(row.len()) {
        if let Some(c) = key_column(t, schema, i, &row[i]) {
            row[i] = c;
        }
    }
}

/// The primary key `pk` of a stored table as the column holds it: `Get`, `Find('=')`, `Modify`, `Rename` and `Delete` look for the cut value
/// (DecimalKeyCutPk.al `get_*`, `find_eq`, `modify_blind`, `rename_*`, `delete_blind`; RcAGetFind.al Record_Get_HighScaleDecimalKey_UsesStoredPrecision).
pub(crate) fn stored_key(t: &TableDef, schema: &al_ir::Table, pk: Vec<Value>) -> Vec<Value> {
    pk.iter()
        .zip(&t.keys[0])
        .map(|(v, &field)| key_column(t, schema, field, v).unwrap_or_else(|| v.clone()))
        .collect()
}

/// The scan position `pos` (the values of key `key` of a stored table, then the primary key) as the column compares it: `Find('>')`, `Find('<')`
/// and the neighbour steps of `Find('>=')` start from the cut value (DecimalKeyCutPk.al, DecimalKeyCutUq.al `find_ge`, `find_le`).
pub(crate) fn stored_position(t: &TableDef, schema: &al_ir::Table, key: usize, mut pos: Vec<Value>) -> Vec<Value> {
    for (slot, &field) in t.keys[key].iter().enumerate() {
        if let Some(c) = pos.get(slot).and_then(|v| key_column(t, schema, field, v)) {
            pos[slot] = c;
        }
    }
    pos
}

/// Whether `Find('=')` of a record whose current key is the secondary key `key` finds no row because the key's Decimal value of the lookup
/// (`fields`) is not the value `row` holds: the unique key compares the value as given, so a lookup of 21 or 28 decimals finds nothing against the
/// row stored cut, and on a temporary table, which holds every decimal, a lookup of any other length finds nothing (DecimalKeyCutUq.al `find_eq`,
/// `find_eq_noid`; DecimalKeyCutRefTmp.al `TmpUq_S28_L20`, `TmpUq_S28_L21`, `TmpUq_S28_L28`). The primary key finds the row by its cut value.
pub(crate) fn unique_lookup_misses(
    t: &TableDef,
    schema: &al_ir::Table,
    key: usize,
    fields: &[Value],
    row: &[Value],
) -> bool {
    let Some(&field) = t.keys.get(key).and_then(|k| k.first()) else {
        return false;
    };
    // Measured: a value of more than 20 decimals on either side (the lookup, or the row of a temporary table).
    let differs = matches!((fields.get(field), row.get(field)),
        (Some(Value::Decimal(a)), Some(Value::Decimal(b))) if a != b && (cut(a).is_some() || cut(b).is_some()));
    let miss = differs && shape_of(t, schema, field) == Some(Shape::Unique);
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
        F::Like(..) | F::NotLike(..) | F::AtSignAlone(_) | F::AtSignAloneCode(_) | F::EmptyViewValue => false,
    }
}

/// The measured filter forms with their values cut: `Range` (SetRange with one or two values), `Lt` and `Gt`
/// (SetFilter('<%1') and SetFilter('>%1')); `None` for any other form.
fn cut_expr(e: &FilterExpr) -> Option<FilterExpr> {
    use FilterExpr as F;
    let one = |v: &Value| match v {
        Value::Decimal(d) => Value::Decimal(cut(d).unwrap_or(*d)),
        other => other.clone(),
    };
    match e {
        F::Range(a, b) => Some(F::Range(a.as_ref().map(one), b.as_ref().map(one))),
        F::Lt(v) => Some(F::Lt(one(v))),
        F::Gt(v) => Some(F::Gt(one(v))),
        _ => None,
    }
}

/// Whether a filter just set is one the probe measures (RcAGetFind.al:801-842 in open corpus PR 1427): a database table's measured field, set by
/// AL code on the Record variable (`by_al`) with `SetRange` (`text` is `None`) and one or two Decimal values, or with
/// `SetFilter` of the text `<%1` or `>%1` and one Decimal value, holding a value the column cuts. `values` are the arguments
/// after the field (SetRange) or after the text (SetFilter).
pub(crate) fn measured_setter(
    t: &TableDef,
    schema: &al_ir::Table,
    filter: &FieldFilter,
    by_al: bool,
    text: Option<&str>,
    values: &[Value],
) -> bool {
    let decimals = values.iter().all(|v| matches!(v, Value::Decimal(_)));
    let form = match text {
        None => matches!(values.len(), 1 | 2) && matches!(filter.expr, FilterExpr::Range(..)),
        Some("<%1") => values.len() == 1 && matches!(filter.expr, FilterExpr::Lt(_)),
        Some(">%1") => values.len() == 1 && matches!(filter.expr, FilterExpr::Gt(_)),
        Some(_) => false,
    };
    by_al && filter.group == 0 && form && decimals && measured_field(t, schema, filter.field) && expr_cuts(&filter.expr)
}

/// The reads of a database table that compare a filter value the column cuts ([`Session::decimal_read`]).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Read {
    Count,
    IsEmpty,
    FindFirst,
    FindLast,
    FindSet,
    DeleteAll,
}

impl Read {
    fn of(op: al_builtins::record_op::RecordOp) -> Option<Read> {
        use al_builtins::record_op::RecordOp as Op;
        Some(match op {
            Op::Count => Read::Count,
            Op::IsEmpty => Read::IsEmpty,
            Op::FindFirst => Read::FindFirst,
            Op::FindLast => Read::FindLast,
            Op::FindSet => Read::FindSet,
            Op::DeleteAll => Read::DeleteAll,
            _ => return None,
        })
    }
}

/// The form of a filter of a key shape that the cells measure, with its values cut: `Equal` (SetRange or SetFilter('%1') of one value) and
/// `Operator` (SetFilter with '<%1', '>%1', '<=%1', '>=%1' or '<>%1'); `None` for any other form.
fn key_form(e: &FilterExpr) -> Option<(bool, FilterExpr)> {
    use FilterExpr as F;
    let one = |v: &Value| match v {
        Value::Decimal(d) => Value::Decimal(cut(d).unwrap_or(*d)),
        other => other.clone(),
    };
    match e {
        F::Range(Some(a), Some(b)) if a.identical(b) => Some((true, F::Range(Some(one(a)), Some(one(b))))),
        F::Eq(v) => Some((true, F::Eq(one(v)))),
        F::Lt(v) => Some((false, F::Lt(one(v)))),
        F::Le(v) => Some((false, F::Le(one(v)))),
        F::Gt(v) => Some((false, F::Gt(one(v)))),
        F::Ge(v) => Some((false, F::Ge(one(v)))),
        F::Ne(v) => Some((false, F::Ne(one(v)))),
        _ => None,
    }
}

/// Whether the read compares a filter of a key shape cut (the cells, both signs, a value of 20, 21 and 28 decimals): a one-value filter is
/// cut for every read of the unique key, and for Count, IsEmpty and DeleteAll of the primary key, whose FindFirst, FindLast and FindSet compare the
/// uncut value (Count 1, and no row found, for a value of 21 and 28 decimals; DecimalKeyCutPk.al `range`, `range_findlast`, `range_findset`,
/// `range_isempty`, `filter_eq`, `deleteall_range`, DecimalKeyCutUq.al the same); '<', '>', '<=', '>=' and '<>' are cut for Count and FindFirst
/// (`filter_lt` to `filter_ne`). Any other filter form or read keeps the filter as it is. No shorter rule fits the cells (the primary key compares
/// an equal filter uncut for FindFirst but an operator filter cut for it), so each row of the match is one measured cell.
fn key_filter_cut(shape: Shape, equal: bool, read: Read) -> bool {
    match (shape, equal, read) {
        (Shape::Unique, true, _) => true,
        (Shape::PrimaryKey, true, Read::Count | Read::IsEmpty | Read::DeleteAll) => true,
        (Shape::PrimaryKey | Shape::Unique, false, Read::Count | Read::FindFirst) => true,
        _ => false,
    }
}

/// The filters a database table's read compares. The plain shape: a filter value the column cuts is compared cut when the read is a `Count()`,
/// `FindFirst()` or `FindLast()` AL code called on the Record variable (`read`) and a measured setter set exactly this filter (`marks`,
/// [`measured_setter`]); any other read or setter of such a filter value is refused (RcAGetFind.al:801-842 measures only these). The key
/// shapes: [`key_filter_cut`], for any caller; a read or form it does not name compares the filter as it is.
pub(crate) fn read_filters(
    t: &TableDef,
    schema: &al_ir::Table,
    filters: &mut [FieldFilter],
    marks: &[FieldFilter],
    read: Option<(Read, bool)>,
) -> Result<(), Signal> {
    for f in filters {
        if !expr_cuts(&f.expr) {
            continue;
        }
        match shape_of(t, schema, f.field) {
            Some(shape @ (Shape::PrimaryKey | Shape::Unique)) => {
                if let (0, Some((equal, cut)), Some((read, _))) = (f.group, key_form(&f.expr), read)
                    && key_filter_cut(shape, equal, read)
                {
                    assume(Assumption::DecimalColumnCutsTwentyPlaces);
                    f.expr = cut;
                }
            }
            Some(Shape::Plain) => {
                let marked = marks
                    .iter()
                    .any(|m| m.field == f.field && m.group == f.group && m.expr.identical(&f.expr));
                match cut_expr(&f.expr) {
                    Some(cut)
                        if marked && matches!(read, Some((Read::Count | Read::FindFirst | Read::FindLast, true))) =>
                    {
                        assume(Assumption::DecimalColumnCutsTwentyPlaces);
                        f.expr = cut;
                    }
                    _ => {
                        return Err(Signal::unsupported(format!(
                            "a read other than Record.Count(), Record.FindFirst() or Record.FindLast() through a filter on field {} of table {} with a Decimal value of more than 20 decimals, or such a filter set other than by Record.SetRange or Record.SetFilter('<%1' or '>%1') (how the column compares it is not measured)",
                            t.fields[f.field].name, t.name
                        )));
                    }
                }
            }
            None => {}
        }
    }
    Ok(())
}

impl crate::Session {
    /// Notes that `method` runs on `rec`, until the returned value is put back with [`Session::end_decimal_read`]: the read the filters of `rec`
    /// are compared for ([`Session::decimal_read`]).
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

    /// The read that runs on `rec` and whether AL code called it on the Record variable ([`read_filters`]).
    pub(crate) fn decimal_read(&self, rec: &crate::records::Rec) -> Option<(Read, bool)> {
        let (ptr, op) = self.decimal_read_op?;
        if ptr != std::rc::Rc::as_ptr(rec) as usize {
            return None;
        }
        Some((Read::of(op)?, self.is_al_record_call(op, rec)))
    }

    /// Marks the filter `set` (the record op that set it and the filter) on `r` when it is a measured setter
    /// ([`measured_setter`]; `args` are the arguments of the record op): the mark [`read_filters`] reads. A temporary table keeps no mark.
    pub(crate) fn mark_decimal_cut_filter(
        &self,
        rec: &crate::records::Rec,
        r: &mut al_builtins::value::RecordState,
        t: &TableDef,
        set: (al_builtins::record_op::RecordOp, &FieldFilter),
        text: Option<&str>,
        args: &[Value],
    ) {
        let (op, filter) = set;
        // The values after the field (SetRange) or after the text (SetFilter).
        let values = args.get(if text.is_none() { 1 } else { 2 }..).unwrap_or_default();
        let by_al = self.is_al_record_call(op, rec);
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        if !r.temporary && schema.is_some_and(|s| measured_setter(t, s, filter, by_al, text, values)) {
            r.decimal_cut_filters.push(filter.clone());
        }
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
