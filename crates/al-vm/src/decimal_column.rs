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

/// The measured shapes of a Decimal field the column cuts: it is held by exactly one key, a secondary key of its own (the field alone)
/// that the table itself declares.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Shape {
    /// The key has no properties (corpus:table:"LT RcA Main" `key(ByAmt; Amt)`).
    Plain,
    /// The key's one property is `Unique = true` (corpus:table:"REC Decimal Unique" `key(UniqueAmount; Amount) { Unique = true; }`).
    Unique,
    /// The field is the whole primary key and no other key holds it (corpus:table:"LT RcA DecKey" `key(PK; Dc)`).
    PrimaryKey,
}

/// The shape of field `i` of database table `t` that the probes measure (corpus:table:"LT RcA Main" `Amt`, corpus:table:"REC Decimal Unique"
/// `Amount`, corpus:table:"LT RcA DecKey" `Dc`): a Normal Decimal field the table itself declares, held by exactly one key (the field
/// alone) that the table itself declares: the primary key, or a secondary key with no properties or with `Unique = true` alone.
fn shape_of(t: &TableDef, schema: &al_ir::Table, i: usize) -> Option<Shape> {
    let f = &t.fields[i];
    let holding: Vec<usize> = schema
        .keys
        .iter()
        .enumerate()
        .filter(|(_, key)| key.contains(&i))
        .map(|(k, _)| k)
        .collect();
    let on_one_secondary_key = f.ty == RtType::Decimal
        && f.stored
        && f.id < 2_000_000_000
        && schema.fields.get(i).is_some_and(|s| s.declared_in == Some(t.object))
        && holding.len() == 1
        && schema.keys[holding[0]].as_slice() == [i]
        && schema.key_declared_in.get(holding[0]) == Some(&Some(t.object));
    if !on_one_secondary_key {
        return None;
    }
    if holding[0] == 0 {
        // `key(PK; Dc) { Clustered = true; }` (corpus:table:"LT RcA DecKey"): the property of the declared primary key.
        return match schema.key_props.first()?.as_slice() {
            [] => Some(Shape::PrimaryKey),
            [(name, value)] if name.eq_ignore_ascii_case("Clustered") && value.trim().eq_ignore_ascii_case("true") => {
                Some(Shape::PrimaryKey)
            }
            _ => None,
        };
    }
    match schema.key_props.get(holding[0])?.as_slice() {
        [] => Some(Shape::Plain),
        [(name, value)] if name.eq_ignore_ascii_case("Unique") && value.trim().eq_ignore_ascii_case("true") => {
            Some(Shape::Unique)
        }
        _ => None,
    }
}

/// Whether field `i` of database table `t` is the plain secondary-key shape, the one shape whose filters the probe measures
/// (corpus:"LT RcA GetFind"/Record_SetFilter_HighScaleDecimal_UsesStoredPrecision; [`shape_of`]).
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

/// Cuts the Decimal values of `row` (a database table's) as the columns hold them, for the measured field shape only. The
/// probe measures an `Insert()` and a `Modify()` that AL code calls on a Record variable (`by_al`), without the trigger
/// (RcAGetFind.al:749-778, :780-799 in open corpus PR 1427); any other write of a value the column cuts into such a field is refused.
pub(crate) fn store(
    t: &TableDef,
    schema: &al_ir::Table,
    row: &mut [Value],
    write: Write,
    by_al: bool,
) -> Result<(), Signal> {
    for i in 0..t.fields.len().min(row.len()) {
        let Value::Decimal(d) = &row[i] else { continue };
        let Some(c) = cut(d) else { continue };
        let Some(shape) = shape_of(t, schema, i) else { continue };
        // Insert() of every shape, Modify() of the two secondary-key shapes, Rename() of the unique shape only
        // (corpus:"LT RcA GetFind"/Record_Insert_HighScaleDecimal_TruncatesStoredValue, Record_Modify_HighScaleDecimal_TruncatesStoredValue,
        // Record_Modify_UniqueHighScaleDecimal_StoresTruncatedValue, Record_Rename_UniqueHighScaleDecimal_StoresTruncatedValue,
        // Record_Get_HighScaleDecimalKey_UsesStoredPrecision).
        let measured = by_al
            && match write {
                Write::Insert { run: false } => true,
                Write::Modify { run: false } => shape != Shape::PrimaryKey,
                Write::Rename => shape == Shape::Unique,
                Write::Insert { run: true } | Write::Modify { run: true } => false,
            };
        if !measured {
            return Err(Signal::unsupported(format!(
                "a write other than the Record.Insert(), Record.Modify() or Record.Rename() of a shape the corpus measures, called by AL, of a Decimal value with more than 20 decimals into field {} of table {} (what the column holds is not measured for it)",
                t.fields[i].name, t.name
            )));
        }
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
        row[i] = Value::Decimal(c);
    }
    Ok(())
}

/// The primary key `pk` of a `Get` as the column holds it, for a table whose primary key is one Decimal field (the shape
/// [`Shape::PrimaryKey`]): a `Get(value)` AL code called on the Record variable (`by_al`) looks for the value cut after the 20th decimal
/// (corpus:"LT RcA GetFind"/Record_Get_HighScaleDecimalKey_UsesStoredPrecision: `Get(1000 / 3600000)` and `Get(0.00027777777777777777)` find the
/// row, `Get(0.000000000000000000019)` does not). A key value the column cuts looked up any other way, or in another shape, keeps its value.
pub(crate) fn get_key(t: &TableDef, schema: &al_ir::Table, pk: &[Value], by_al: bool) -> Vec<Value> {
    let mut key = pk.to_vec();
    if let [Value::Decimal(d)] = pk
        && by_al
        && let Some(c) = cut(d)
        && shape_of(t, schema, t.keys[0][0]) == Some(Shape::PrimaryKey)
    {
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
        key[0] = Value::Decimal(c);
    }
    key
}

/// A lookup of a row by the primary key `pk` other than `Get`: refused when the table's primary key is one Decimal field the column cuts
/// and the value has more than 20 decimals (only Insert() and Get() are measured for that shape; `what` names the lookup).
fn refuse_uncut_key_lookup(t: &TableDef, schema: &al_ir::Table, pk: &[Value], what: &str) -> Result<(), Signal> {
    if let [Value::Decimal(d)] = pk
        && cut(d).is_some()
        && shape_of(t, schema, t.keys[0][0]) == Some(Shape::PrimaryKey)
    {
        return Err(Signal::unsupported(format!(
            "{what} of a row by a Decimal primary key value of more than 20 decimals, which the column cuts (not measured; only Insert() and Get() are)"
        )));
    }
    Ok(())
}

/// `row` of a database table as the columns hold its Decimal values, for the unique-key check of a write: the same cut and the same
/// refusals as [`store`].
pub(crate) fn column_row(
    t: &TableDef,
    schema: &al_ir::Table,
    row: &[Value],
    write: Write,
    by_al: bool,
) -> Result<Vec<Value>, Signal> {
    let mut held = row.to_vec();
    store(t, schema, &mut held, write, by_al)?;
    Ok(held)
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

/// The filters a database table's read compares, for the measured field shape: a filter value the column cuts is compared
/// cut when the read is a `Count()`, `FindFirst()` or `FindLast()` AL code called on the Record variable (`read_by_al`,
/// [`Session::measured_decimal_read`]) and a measured setter set exactly this filter (`marks`, [`measured_setter`]); any other
/// read or setter of such a filter value is refused (corpus:"LT RcA GetFind"/Record_SetFilter_HighScaleDecimal_UsesStoredPrecision
/// measures only these three reads).
pub(crate) fn read_filters(
    t: &TableDef,
    schema: &al_ir::Table,
    filters: &mut [FieldFilter],
    marks: &[FieldFilter],
    read_by_al: bool,
) -> Result<(), Signal> {
    for f in filters {
        if !expr_cuts(&f.expr) {
            continue;
        }
        if matches!(shape_of(t, schema, f.field), Some(Shape::Unique | Shape::PrimaryKey)) {
            // The column of these shapes holds the cut value, and only the plain shape's filters are measured.
            return Err(Signal::unsupported(format!(
                "a filter on field {} of table {} with a Decimal value of more than 20 decimals, where the column cuts the stored value (how the column compares it is not measured for a unique or a primary-key field)",
                t.fields[f.field].name, t.name
            )));
        }
        if !measured_field(t, schema, f.field) {
            continue;
        }
        let marked = marks
            .iter()
            .any(|m| m.field == f.field && m.group == f.group && m.expr.identical(&f.expr));
        match cut_expr(&f.expr) {
            Some(cut) if read_by_al && marked => {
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
    Ok(())
}

impl crate::Session {
    /// The primary key of a `Get` of `rec` as the column holds it ([`get_key`]); `pk` stays when the Get is not a Get of values (`by_get` false) and for a temporary record.
    pub(crate) fn column_get_key(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pk: Vec<Value>,
        by_get: bool,
    ) -> Vec<Value> {
        use al_builtins::record_op::RecordOp;
        match self.engine.program.objects[t.object as usize].table.as_ref() {
            Some(schema) if by_get && !rec.borrow().temporary => {
                get_key(t, schema, &pk, self.is_al_record_call(RecordOp::Get, rec))
            }
            _ => pk,
        }
    }

    /// Refuses the lookup `what` of `rec`'s row by its primary key `pk` when the column cuts that key ([`refuse_uncut_key_lookup`]).
    pub(crate) fn refuse_cut_key_lookup(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pk: &[Value],
        what: &str,
    ) -> Result<(), Signal> {
        match self.engine.program.objects[t.object as usize].table.as_ref() {
            Some(schema) if !rec.borrow().temporary => refuse_uncut_key_lookup(t, schema, pk, what),
            _ => Ok(()),
        }
    }

    /// The row of the write `write` of `rec` as the columns hold it, for the unique-key check ([`column_row`]); `None` for a temporary record.
    pub(crate) fn column_row_of(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        row: &[Value],
        write: Write,
    ) -> Result<Option<Vec<Value>>, Signal> {
        use al_builtins::record_op::RecordOp;
        let Some(schema) = self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .filter(|_| !rec.borrow().temporary)
        else {
            return Ok(None);
        };
        let op = match write {
            Write::Insert { .. } => RecordOp::Insert,
            Write::Modify { .. } => RecordOp::Modify,
            Write::Rename => RecordOp::Rename,
        };
        column_row(t, schema, row, write, self.is_al_record_call(op, rec)).map(Some)
    }

    /// Whether the read that runs is a `Count()`, `FindFirst()` or `FindLast()` AL code called on the Record variable `rec`: the
    /// reads that compare a filter value a Decimal column cuts ([`read_filters`]).
    pub(crate) fn measured_decimal_read(&self, rec: &crate::records::Rec) -> bool {
        use al_builtins::record_op::RecordOp;
        [RecordOp::Count, RecordOp::FindFirst, RecordOp::FindLast]
            .into_iter()
            .any(|op| self.is_al_record_call(op, rec))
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
