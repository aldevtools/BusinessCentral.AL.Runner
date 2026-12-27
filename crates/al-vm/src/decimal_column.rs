//! What AL statements see of the Decimal columns of a database table. The database store cuts every stored value and every compared value to
//! 20 decimals (`al_data::decimal_column`, the one owner of that rule). This module owns the rest: the scan position and the primary key a
//! statement looks for ([`stored_position`], [`stored_key`]), the lookup by a secondary key ([`secondary_lookup_misses`]), the one-value filter
//! on the whole primary key that fetches nothing ([`fetch_filters`]) and the filter a page is handed (`Session::page_filters`). Not pinned by the
//! corpus submodule yet: the assumption entry `decimal-column-cuts-twenty-places` lists the measured shapes.

use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::filter_set::FilterSet;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use al_data::decimal_column::{column, column_value, cuts, each_value, long_filter};
use rust_decimal::RoundingStrategy;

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

/// The properties of the one key that holds the Decimal column `i` of table `t`, when that is a secondary key of `i` alone and the table
/// itself declares both the field and the key.
fn alone_in_one_key<'a>(t: &TableDef, schema: &'a al_ir::Table, i: usize) -> Option<&'a [(String, String)]> {
    let mut holding = schema.keys.iter().enumerate().filter(|(_, key)| key.contains(&i));
    let (Some((key, fields)), None) = (holding.next(), holding.next()) else {
        return None;
    };
    let declared = key != 0
        && column(t, i)
        && fields.as_slice() == [i]
        && schema.fields.get(i).is_some_and(|s| s.declared_in == Some(t.object))
        && schema.key_declared_in.get(key) == Some(&Some(t.object));
    schema.key_props.get(key).filter(|_| declared).map(Vec::as_slice)
}

/// Whether field `i` is alone in exactly one key, a secondary key the table declares whose one property is `Unique = true`
/// (corpus:table:"REC Decimal Unique" `key(UniqueAmount; Amount) { Unique = true; }`): the shape the temporary-table lookup is pinned for.
fn unique_alone(t: &TableDef, schema: &al_ir::Table, i: usize) -> bool {
    matches!(alone_in_one_key(t, schema, i),
        Some([(n, v)]) if n.eq_ignore_ascii_case("Unique") && v.trim().eq_ignore_ascii_case("true"))
}

/// The refusal of a DataTransfer source or destination filter that no corpus case measures: a value of more than 20 decimals on a field
/// alone in one key without properties. On every other field the filter is compared with the stored rows as any database filter.
pub(crate) fn transfer_filter_refused(t: &TableDef, schema: &al_ir::Table, filters: &FilterSet) -> Option<String> {
    let f = (filters.iter())
        .find(|f| long_filter(t, f) && alone_in_one_key(t, schema, f.field).is_some_and(<[_]>::is_empty))?;
    Some(format!(
        "DataTransfer with a filter on field {} of table {} by a Decimal value of more than 20 decimals (how the column compares it is not measured)",
        t.fields[f.field].name, t.name
    ))
}

/// The primary key `pk` of a stored table as the column holds it: `Get`, `Find('=')`, `Modify`, `Rename` and `Delete` look for the cut value
/// (corpus-pr2547:"Dec Key PK Tests"/AfterInsert_MarkPositionModifyDelete, corpus-pr2547:"Dec Key PK Tests"/AfterRename_NextAndFind).
pub(crate) fn stored_key(t: &TableDef, pk: Vec<Value>) -> Vec<Value> {
    stored_position(t, 0, pk)
}

/// Whether a key holds a Decimal value the column cuts (one compare per value).
pub(crate) fn key_cuts(pk: &[Value]) -> bool {
    pk.iter().any(cuts)
}

/// The scan position `pos` (the values of key `key` of a stored table, then the primary key) as the column compares it: `Next`, `Find('>')`,
/// `Find('<')` and the neighbour steps of a Find with several characters start from the cut value, so a variable that kept the long value after
/// a write never steps to its own row (corpus-pr2547:"Dec Key PK Tests"/AfterInsert_NextAndFind,
/// corpus-pr2547:"Dec Key Unique Tests"/AfterModify_NextAndFind).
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
/// so a lookup of more than 20 decimals finds nothing against the row stored cut, while the primary key finds the row by its cut value
/// (corpus-pr2547:"Dec Key Unique Tests"/AfterInsert_NextAndFind, corpus-pr2547:"Dec Key PK Tests"/AfterInsert_NextAndFind). A temporary
/// table, which holds every decimal: the unique key alone (corpus-pr2401:"DKC Ref Tests"/TmpUq_S28_L20,
/// corpus-pr2401:"DKC Ref Tests"/TmpUq_S28_L28). A Find with several characters does not ask this.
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
            (Some(a @ Value::Decimal(x)), Some(b @ Value::Decimal(y))) if x != y && (cuts(a) || cuts(b)))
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

/// Whether `e` is one value (SetRange of one value, SetFilter('%1')).
fn one_value(e: &FilterExpr) -> bool {
    use FilterExpr as F;
    match e {
        F::Range(Some(a), Some(b)) => a.identical(b),
        F::Eq(_) | F::RangeSame(_) => true,
        _ => false,
    }
}

/// Whether `f` is one value of more than 20 decimals on the Decimal column that is the whole primary key ([`fetch_filters`]).
fn whole_key_value(t: &TableDef, f: &FieldFilter) -> bool {
    t.keys[0].as_slice() == [f.field] && one_value(&f.expr) && long_filter(t, f)
}

/// The filters of a read that fetches rows of the database (the Find methods, `Next`, a report, an XmlPort, a Lookup FlowField): a one-value
/// filter with more than 20 decimals on the field that is the whole primary key finds no row (corpus-pr2547:"Dec Key PK Tests"/Read_SetRange_28Decimals,
/// corpus-pr2655:"DKR FlowField Tests"/FlowFieldLookup_WholePrimaryKeyFindsNothing). A read of the rows as a set finds the row by the cut value.
/// Report, request page and XmlPort fetches, and query, TableRelation, CalcFormula, CalcSum, CountApprox and Truncate set reads are in open
/// corpus PR 2981; the assumption entry names them. DataTransfer is not measured by a corpus case ([`transfer_filter_refused`]).
pub(crate) fn fetch_filters(t: &TableDef, filters: &mut [FieldFilter]) {
    for f in filters.iter_mut().filter(|f| whole_key_value(t, f)) {
        assume(Assumption::DecimalColumnCutsTwentyPlaces);
        // No value: no row passes.
        f.expr = FilterExpr::Or(Vec::new());
    }
}

/// The record methods that read the rows of a filter as a set, also when the runtime walks them one by one (MarkedOnly, a FlowField filter;
/// corpus-pr2547:"Dec Key PK Tests"/Read_SetRange_28Decimals for Count, IsEmpty, CalcSums, ModifyAll and DeleteAll; CountApprox and
/// Truncate: the assumption entry).
pub(crate) fn set_statement(op: RecordOp) -> bool {
    use RecordOp as Op;
    matches!(
        op,
        Op::Count | Op::CountApprox | Op::IsEmpty | Op::CalcSums | Op::ModifyAll | Op::DeleteAll | Op::Truncate
    )
}

impl crate::Session {
    /// Notes the record whose rows a statement reads as a set (`None`: no such statement), until the returned value is put back.
    pub(crate) fn begin_set_read(&mut self, rec: Option<&Rec>) -> Option<usize> {
        std::mem::replace(&mut self.decimal_set_read, rec.map(|r| std::rc::Rc::as_ptr(r) as usize))
    }

    /// [`Session::split_filters`] of `rec` on table `t` for a walk over its rows or the check of one row. Such a read of the database fetches
    /// ([`fetch_filters`]), but for the walk of a set statement on `rec`.
    pub(crate) fn row_read_filters(
        &self,
        rec: &Rec,
        t: &TableDef,
    ) -> Result<(Vec<FieldFilter>, Vec<FieldFilter>), Signal> {
        let (mut stored, flow_fields) = self.split_filters(rec)?;
        if !rec.borrow().temporary && self.decimal_set_read != Some(std::rc::Rc::as_ptr(rec) as usize) {
            fetch_filters(t, &mut stored);
        }
        Ok((stored, flow_fields))
    }

    /// The filters of `given` as a page with source record `own` takes them from the record it is handed: each value of a Decimal column
    /// rounded to 18 decimals (corpus-pr2981:"DKV Page Report Tests"/Page_FilteredRecord_FirstOfTwoKeyFields). No case measures an exact
    /// half at 18 decimals: such a value stays as given. The rows of a temporary record, handed or the page's own (SourceTableTemporary),
    /// keep every decimal, and so do the filters over them.
    pub(crate) fn page_filters(&self, given: &RecordState, own: &RecordState) -> FilterSet {
        let mut filters = given.filters.clone();
        let Some(t) = self.engine.tables[given.table as usize].as_ref() else {
            return filters;
        };
        if given.temporary || own.temporary || !filters.iter().any(|f| column(t, f.field)) {
            return filters;
        }
        for f in filters.iter_mut().filter(|f| column(t, f.field)) {
            each_value(&mut f.expr, &mut |d| {
                let rounded = d.round_dp_with_strategy(18, RoundingStrategy::MidpointAwayFromZero);
                let exact_half = rounded != d.round_dp_with_strategy(18, RoundingStrategy::MidpointTowardZero);
                if rounded != *d && !exact_half {
                    assume(Assumption::DecimalColumnCutsTwentyPlaces);
                    *d = rounded;
                }
            });
        }
        filters
    }

    /// Whether bulk write `method` on `rec` finds nothing: the exception of [`fetch_filters`] for a ModifyAll or DeleteAll that runs code
    /// for each row ([`Session::bulk_runs_row_code`]: a trigger of the table or of an extension with RunTrigger, a subscriber, a database
    /// trigger; corpus-pr2655:"DKR ModifyAll Tests", corpus-pr2655:"DKR DeleteAll Tests"). A DeleteAll that goes row by row for a Media
    /// field alone has no measurement: it finds the row, as before.
    pub(crate) fn decimal_fetch_finds_nothing(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        method: RecordOp,
        args: &[Value],
    ) -> Result<bool, Signal> {
        let whole = {
            let r = rec.borrow();
            !r.temporary && r.filters.iter().any(|f| whole_key_value(t, f))
        };
        let nothing = whole && self.bulk_runs_row_code(rec, method, args)?;
        if nothing {
            assume(Assumption::DecimalColumnCutsTwentyPlaces);
        }
        Ok(nothing)
    }
}
