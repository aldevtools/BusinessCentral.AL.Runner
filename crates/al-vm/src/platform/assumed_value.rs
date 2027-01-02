//! The value of a platform table's row that rests on an assumption, and its mark. One column per table can hold one
//! ([`assumed_column_of`]): RelationFieldNo of the Field table (assumption `relation-field-no-without-field`,
//! `field_relation::relation_columns`, issue 10396), and Object Subtype of AllObjWithCaption (assumption
//! `cds-table-object-subtype`, `objects::object_subtype_assumption`). The mark goes with the value, not with a row's key (review of
//! al-runner PR 10861, round 3): a value AL wrote is AL's, also under the key of such a row, and a copy of the value keeps
//! it under any key. The cases: al-test-cli suite `field_relation_field_no_without_field`, neighbor app `bump-cds-subtype`.
//!
//! The values of a row of the Key table that rest on `key-table-declared-key-properties` go the same way, and there several
//! columns of one row can hold one. Which ones is decided where the row is built (`fields::key_row_mark`).
//!
//! - A buffer carries it in its values (`Fields::value_mark`). Set where the buffer takes a row of the database table, whose
//!   key tells it ([`Session::assumed_value_load`]); copied by every copy of the buffer (a clone, an assignment through
//!   [`copied`], TransferFields from a record of the same table through [`transferred`], the xRec of a Modify or a Rename);
//!   dropped by an AL write of the value ([`al_write`]).
//! - A stored row of a temporary table is values alone, so its mark is kept beside it ([`StoredMarks`]): copied with
//!   the rows into a background session's table, moved with the tables to the next session, dropped with a freed table.
//! - A page keeps its rows as values alone and puts them back into its records: a page control's read of such a value, and
//!   the page's record and xRec when a page routine starts, are told by the row's key
//!   ([`Session::assumed_value_page_row_mark`]).
//! - A read marks the assumption only where the read value carries the mark ([`assumed_value_read`]). A row
//!   the database holds is read by its key ([`assumed_value_database_read`]).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_fields::{Fields, ValueMark};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;

use super::objects::{ALL_OBJ_WITH_CAPTION, CDS_SUBTYPE, OBJECT_SUBTYPE, object_subtype_assumption};
use super::relation_field_no_readers::{FIELD_TABLE, RELATION_FIELD_NO, no_field_zero};
use crate::hostvalues::SYSTEM_ID;
use crate::{Session, Signal};

#[cfg(test)]
mod tests;

type Rec = Rc<RefCell<RecordState>>;

/// The position of the column of platform table `o` whose value may rest on an assumption (`TableFacts::assumed_column`).
/// The table is known by its object id: an app's own table of the same name has none. A table with TableType = CRM has one, the
/// SystemId (assumption `crm-open-and-record-reads`, `crm/record_reads.rs`).
pub(crate) fn assumed_column_of(o: &al_ir::ObjectHead) -> Option<usize> {
    if al_ir::ObjectFacts::of_properties(&o.properties).crm() {
        return o.table.as_ref()?.fields.iter().position(|f| f.id == SYSTEM_ID);
    }
    let column = match o.id? {
        FIELD_TABLE => RELATION_FIELD_NO,
        ALL_OBJ_WITH_CAPTION => OBJECT_SUBTYPE,
        _ => return None,
    };
    o.table.as_ref()?.fields.iter().position(|f| f.id == column)
}

/// Whether `v`, a value of the assumed column of its table, can be one that rests on an assumption: the RelationFieldNo 0
/// of a Field row, the Object Subtype `CRM` of an AllObjWithCaption row, every SystemId of a CRM table's row. Every other value skips the lookup by the row's key.
fn may_be_assumed(v: Option<&Value>) -> bool {
    match v {
        Some(Value::Integer(n)) => *n == 0,
        Some(Value::Text(s)) => &**s == CDS_SUBTYPE,
        Some(Value::Guid(_)) => true,
        _ => false,
    }
}

/// A read of the value at `at` of buffer `fields` marks the assumption that value rests on, and only such a read. Every read
/// of a record field asks this, so all but a read of a marked value end at the two comparisons here.
#[inline(always)]
pub(crate) fn assumed_value_read(fields: &Fields, at: usize) {
    if let Some(m) = fields.value_mark()
        && m.covers(at)
    {
        assume(m.assumption);
    }
}

/// An AL write of `v` at `at` of buffer `fields` (an assignment, `Validate`, `FieldRef.Value`, `Init`, a CalcSums result): the
/// value is no longer the platform's, so a mark there goes. A write at another position keeps it.
#[inline]
pub(crate) fn al_write(fields: &mut Fields, at: usize, v: Value) {
    fields[at] = v;
    if let Some(m) = fields.value_mark().filter(|m| m.covers(at)) {
        fields.set_value_mark(m.without(at));
    }
}

/// The xRec `xrec` of a Modify or a Rename of `rec` holds a copy of Rec's values (records/write_call_xrec.rs `modify_xrec`,
/// `rename_xrec`): it keeps Rec's mark.
pub(crate) fn xrec_copy(rec: &Rec, xrec: &Rec) {
    let mark = rec.borrow().fields.value_mark();
    xrec.borrow_mut().fields.set_value_mark(mark);
}

/// The buffer `values` that an assignment (`:=`) of buffer `from` gives buffer `to`: of the same table, the copied value
/// keeps its mark, whatever key the copy then gets; of another table (through a Variant) it has none.
pub(crate) fn copied(values: Vec<Value>, from: &RecordState, to: &RecordState) -> Fields {
    let mut fields = Fields::from(values);
    if from.table == to.table {
        fields.set_value_mark(from.fields.value_mark());
    }
    fields
}

/// Rename gives buffer `fields` the values `values`, its own with the new key: the buffer keeps its mark through the
/// triggers and events (RelationFieldNo is no key field of the Field table, whose key is TableNo, No.), and the xRec they
/// see, the buffer before, takes the same mark (records/op_inner.rs).
pub(crate) fn renamed(fields: &mut Fields, values: Vec<Value>) {
    let mark = fields.value_mark();
    *fields = Fields::from(values);
    fields.set_value_mark(mark);
}

/// TransferFields writes `written` into buffer `to` from buffer `from`, of the same table (`same_table`) or of another: a
/// written value takes the mark it has in `from`, a record of the same table, and none from another table. Into another
/// table the value leaves its table, so TransferFields reads it there (recmeta.rs).
pub(crate) fn transferred(to: &mut Fields, written: &[(usize, Value)], from: &Fields, same_table: bool) {
    let (given, kept) = (from.value_mark().filter(|_| same_table), to.value_mark());
    if given.is_none() && kept.is_none() {
        return;
    }
    let of = |at: usize| match written.iter().any(|(p, _)| *p == at) {
        true => given.filter(|m| m.covers(at)),
        false => kept.filter(|m| m.covers(at)),
    };
    let assumption = (0..to.len()).find_map(of).map(|m| m.assumption);
    let mark = assumption.and_then(|a| ValueMark::on((0..to.len()).filter(|&at| of(at).is_some()), a));
    to.set_value_mark(mark);
}

/// A read of the value at `at` of `row`, a row of program object `object`'s table as the database holds it (a FlowField's
/// CalcFormula over the Field table, flowfields.rs): a row of the database Field table is the field it describes, so its
/// key tells what its RelationFieldNo 0 rests on.
#[inline(always)]
pub(crate) fn assumed_value_database_read(engine: &crate::Engine, object: usize, row: &[Value], at: usize) {
    if may_be_assumed(row.get(at)) && engine.table_facts[object].assumed_column == Some(at) {
        mark_database_row(engine, object, row);
    }
}

#[cold]
#[inline(never)]
fn mark_database_row(engine: &crate::Engine, object: usize, row: &[Value]) {
    if let Some(a) = database_row_assumption(engine, object, row) {
        assume(a);
    }
}

/// The assumption the assumed column of `row`, a row of the database table of program object `object`, rests on: told by
/// its key.
fn database_row_assumption(engine: &crate::Engine, object: usize, row: &[Value]) -> Option<Assumption> {
    let t = engine.tables[object].as_ref()?;
    if engine.object_facts[object].crm() {
        return Some(Assumption::CrmOpenAndRecordReads);
    }
    match engine.program.objects[object].id? {
        FIELD_TABLE => crate::platform::fields::relation_field_no_assumption(engine, t, row),
        ALL_OBJ_WITH_CAPTION => object_subtype_assumption(engine, t, row),
        _ => None,
    }
}

fn same_key(a: &[Value], b: &[Value]) -> bool {
    al_builtins::filter::key_cmp(a, b) == std::cmp::Ordering::Equal
}

/// The marks of the stored rows of the temporary tables whose values may rest on an assumption, per table (`TempId::id`)
/// and primary key. Insert and Modify write the buffer's, Rename moves it, Delete, DeleteAll and a ModifyAll of the assumed
/// column drop it ([`Session::assumed_value_after_op`]); Get, the finds and Next load it with the row
/// ([`Session::assumed_value_load`]); CalcSums ([`StoredRows`]) and a filtered or ordered scan read it per row.
#[derive(Default)]
pub(crate) struct StoredMarks(HashMap<u64, Vec<(Vec<Value>, ValueMark)>>);

impl StoredMarks {
    /// No stored row has a mark: what a new session holds.
    pub(crate) fn is_empty(&self) -> bool {
        self.0.values().all(Vec::is_empty)
    }

    /// The marked rows of table `table`.
    pub(super) fn rows(&self, table: u64) -> &[(Vec<Value>, ValueMark)] {
        self.0.get(&table).map_or(&[][..], Vec::as_slice)
    }

    /// The mark of the row of table `table` under key `key`.
    pub(super) fn get(&self, table: u64, key: &[Value]) -> Option<ValueMark> {
        self.rows(table).iter().find(|(k, _)| same_key(k, key)).map(|(_, m)| *m)
    }

    /// Whether some row of table `table` has a mark at `at`.
    fn covers(&self, table: u64, at: usize) -> bool {
        self.rows(table).iter().any(|(_, m)| m.covers(at))
    }

    /// Table `to` was made a copy of the rows of table `from` (a temporary record handed to a background session,
    /// bgsession.rs): its rows take their marks along.
    pub(crate) fn copy_table(&mut self, from: u64, to: u64) {
        let rows = self.rows(from).to_vec();
        if !rows.is_empty() {
            self.0.insert(to, rows);
        }
    }

    /// The marks of the tables of the session before, which this one takes over under the same ids
    /// (`Session::adopt_single_instances`).
    pub(crate) fn adopt(&mut self, moved: StoredMarks) {
        self.0.extend(moved.0);
    }

    /// Frees temporary table `table` of `temps` (the session's), whose last record variable is gone: its marks go with its
    /// rows.
    pub(crate) fn free(&mut self, temps: &mut HashMap<u64, al_data::memory::MemStore>, table: u64) {
        temps.remove(&table);
        self.0.remove(&table);
    }

    /// The row of table `table` under key `key` now has mark `mark`.
    fn put(&mut self, table: u64, key: Vec<Value>, mark: Option<ValueMark>) {
        if let Some(rows) = self.0.get_mut(&table) {
            rows.retain(|(k, _)| !same_key(k, &key));
        }
        if let Some(m) = mark {
            self.0.entry(table).or_default().push((key, m));
        }
    }
}

/// The marks of the stored rows of one temporary table whose values may rest on an assumption, for CalcSums (flowfields.rs).
pub(crate) struct StoredRows(Vec<(Vec<Value>, ValueMark)>);

impl StoredRows {
    /// A read of the value at `at` of stored row `row` of table `t` marks what the row was stored with.
    pub(crate) fn read(&self, t: &TableDef, row: &[Value], at: usize) {
        if !self.0.iter().any(|(_, m)| m.covers(at)) {
            return;
        }
        let key = t.primary_key(row);
        if let Some((_, m)) = self.0.iter().find(|(k, m)| m.covers(at) && same_key(k, &key)) {
            assume(m.assumption);
        }
    }
}

/// What a record method does to the marks of the stored rows of such a temporary table, worked out before it runs.
pub(crate) enum StoredStep {
    /// Insert or Modify: the row takes the buffer's mark.
    Write,
    /// Delete of the row under this key.
    Delete(Vec<Value>),
    /// Rename of the row under this key, from a buffer with this mark: a Rename that fails gives the buffer its values back,
    /// and so its mark.
    Rename(Vec<Value>, Option<ValueMark>),
    /// DeleteAll: the rows that are gone lose theirs.
    DeleteAll,
    /// ModifyAll of the column at this position: there the rows under these keys, the ones the filters kept, lose theirs.
    Rewritten(usize, Vec<Vec<Value>>),
}

impl Session {
    /// The table id of `rec`, when it is a temporary record of a table with values that may rest on an assumption.
    pub(super) fn temporary_assumed_table(&self, rec: &Rec) -> Option<u64> {
        let r = rec.borrow();
        if !r.temporary {
            return None;
        }
        let facts = &self.engine.table_facts[r.table as usize];
        let marked = facts.row_marked || facts.assumed_column.is_some();
        r.temp_id.as_ref().filter(|_| marked).map(|t| t.id())
    }

    /// [`assumed_value_read`] of the field at `pos` of the buffer of `rec`, or of every field (`None`).
    pub(super) fn assumed_value_buffer_read(&self, rec: &Rec, pos: Option<usize>) {
        let r = rec.borrow();
        let at = |p| assumed_value_read(&r.fields, p);
        match pos {
            Some(p) => at(p),
            None => (0..r.fields.len()).for_each(at),
        }
    }

    /// Before Record `method` on `rec`: a read of such a temporary table that filters or orders on a column reads it in every
    /// row its other filters keep, and marks what a row was stored with there ([`StoredMarks`]): the value itself may be what
    /// leaves the row out, as a scan of the platform table decides it (`Mat::seen_filtered`).
    fn assumed_value_temporary_scan(&mut self, method: RecordOp, rec: &Rec) -> Result<(), Signal> {
        let scans = matches!(
            method,
            RecordOp::Find
                | RecordOp::FindFirst
                | RecordOp::FindLast
                | RecordOp::FindSet
                | RecordOp::Next
                | RecordOp::Count
                | RecordOp::CountApprox
                | RecordOp::IsEmpty
                | RecordOp::CalcSums
                | RecordOp::DeleteAll
                | RecordOp::ModifyAll
        );
        let Some(id) = self.temporary_assumed_table(rec).filter(|_| scans) else {
            return Ok(());
        };
        if self.assumed_values_stored.rows(id).is_empty() {
            return Ok(());
        }
        let t = self.table(rec)?;
        let reads = |r: &RecordState, m: &ValueMark| {
            r.filters.iter().any(|f| m.covers(f.field))
                || t.keys.get(r.key).is_some_and(|k| k.iter().any(|&p| m.covers(p)))
        };
        if !(self.assumed_values_stored.rows(id).iter()).any(|(_, m)| reads(&rec.borrow(), m)) {
            return Ok(());
        }
        let cx = self.cx_for(rec, &t)?;
        let rows = self.store_for(rec)?.stored_rows(&cx, &t);
        let r = rec.borrow();
        for row in &rows {
            let stored = self.assumed_values_stored.get(id, &t.primary_key(row));
            let Some(m) = stored.filter(|m| reads(&r, m)) else {
                continue;
            };
            let mut others =
                (r.filters.iter()).filter(|f| !m.covers(f.field) && f.group != al_builtins::filter::OR_GROUP);
            if others.all(|f| f.expr.matches_checked(&row[f.field])) {
                assume(m.assumption);
            }
        }
        Ok(())
    }

    /// The value of the field at `pos` of record `rec`, for native code that takes it out of the buffer: a link filter
    /// (report DataItemLink, SubPageLink, RunPageLink, XmlPort LinkFields) or a lookup's picked value. No interpreter read
    /// sees such a take, so it marks here: the buffer's mark, and for a row a page put back the row's key.
    pub(crate) fn assumed_value_field(&self, rec: &Rec, pos: usize) -> Value {
        self.assumed_value_page_row_read(rec, pos);
        let r = rec.borrow();
        super::value_read::column_read(&self.engine, r.table as usize, pos);
        assumed_value_read(&r.fields, pos);
        r.fields[pos].clone()
    }

    /// A page control's read of the field at `at` of page record `rec` marks what the row under the buffer's key rests on
    /// ([`Session::assumed_value_page_row_mark`]).
    pub(super) fn assumed_value_page_row_read(&self, rec: &Rec, at: usize) {
        if let Some(m) = self.assumed_value_page_row_mark(rec).filter(|m| m.covers(at)) {
            assume(m.assumption);
        }
    }

    /// Records `recs` hold values a page put back from its rows: the page's record and xRec when a page routine starts
    /// (pages.rs `page_call`), the image a page left for the xRec of a Modify (`modify_xrec`). Each takes the mark of the
    /// row under its key, as a load gives it ([`Session::assumed_value_load`]).
    pub(crate) fn assumed_value_put_back(&self, recs: &[Rec]) {
        for rec in recs {
            if let Some(m) = self.assumed_value_page_row_mark(rec) {
                rec.borrow_mut().fields.set_value_mark(Some(m));
            }
        }
    }

    /// The mark of the row under the key of record `rec` (a page's, or a link's parent that
    /// [`Session::assumed_value_field`] reads), when it holds an unmarked value that may be assumed
    /// ([`may_be_assumed`]) or is an unmarked row of the Key table. A page keeps its rows as values alone and puts them back into its records (pages/state
    /// `WindowRow`), so the mark of a row the page put back is told by its key, as a load tells it
    /// ([`Session::assumed_value_load`]). Without it a 0 read off a restored row would be a clean answer where main
    /// refuses the row (al-test-cli suite `field_relation_field_no_without_field`, `page_routine_reads_restored_row`).
    /// A value AL wrote into the record under such a key is marked too: a flag more, never a clean answer less.
    fn assumed_value_page_row_mark(&self, rec: &Rec) -> Option<ValueMark> {
        let r = rec.borrow();
        let facts = &self.engine.table_facts[r.table as usize];
        let assumable = facts.row_marked || facts.assumed_column.is_some_and(|at| may_be_assumed(r.fields.get(at)));
        if r.fields.value_mark().is_some() || !assumable {
            return None;
        }
        let t = self.table(rec).ok()?;
        self.assumed_value_row_mark(&r, &t, &r.fields[..])
    }

    /// Buffer `r` takes `row` of table `t` (records.rs `load`): with the mark of the row of the database Field table, told by
    /// its key since the row is the field, the one a stored row of a temporary table was stored with, or the one a row of the
    /// Key table tells itself; any other row has none.
    pub(crate) fn assumed_value_load(&self, r: &mut RecordState, t: &TableDef, row: Vec<Value>) {
        let mark = self.assumed_value_row_mark(r, t, &row);
        r.fields = row.into();
        r.fields.set_value_mark(mark);
    }

    fn assumed_value_row_mark(&self, r: &RecordState, t: &TableDef, row: &[Value]) -> Option<ValueMark> {
        let facts = &self.engine.table_facts[r.table as usize];
        if !facts.row_marked && facts.assumed_column.is_none() {
            return None;
        }
        if r.temporary {
            return self
                .assumed_values_stored
                .get(r.temp_id.as_ref()?.id(), &t.primary_key(row));
        }
        // A row with a mark of its own has none for the single assumed column: a cut name's row holds no `CRM` subtype.
        if facts.row_marked
            && let Some(m) = super::value_read::row_mark(&self.engine, r.table as usize, t, row)
        {
            return Some(m);
        }
        let at = facts.assumed_column?;
        // In the Field table only a relation that names a table and no field: the rest of the rows skip the lookup.
        if !may_be_assumed(row.get(at)) || matches!(row[at], Value::Integer(_)) && !no_field_zero(t, row) {
            return None;
        }
        if self.crm_system_id_kept(r, &row[at]) {
            return None;
        }
        let a = database_row_assumption(&self.engine, r.table as usize, row)?;
        ValueMark::on([at], a)
    }

    /// The marks of the stored rows of `rec`'s table, when it is temporary and its values may rest on an assumption.
    pub(crate) fn assumed_value_stored_rows(&self, rec: &Rec) -> StoredRows {
        match self.temporary_assumed_table(rec) {
            Some(id) => StoredRows(self.assumed_values_stored.rows(id).to_vec()),
            None => StoredRows(Vec::new()),
        }
    }

    /// Before record method `method` with `args` on `rec` (records.rs `record_op`): the scan of such a temporary table
    /// ([`Session::assumed_value_temporary_scan`]), and what the method will do to the marks of its stored rows.
    pub(crate) fn assumed_value_before_op(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
    ) -> Result<Option<StoredStep>, Signal> {
        self.assumed_value_temporary_scan(method, rec)?;
        let Some(id) = self.temporary_assumed_table(rec) else {
            return Ok(None);
        };
        if method == RecordOp::Insert || method == RecordOp::Modify {
            return Ok(Some(StoredStep::Write));
        }
        let t = self.table(rec)?;
        let key = t.primary_key(&rec.borrow().fields);
        if method == RecordOp::Rename {
            return Ok(Some(StoredStep::Rename(key, rec.borrow().fields.value_mark())));
        }
        // Without a marked row there is no mark to drop.
        if self.assumed_values_stored.rows(id).is_empty() {
            return Ok(None);
        }
        Ok(match method {
            RecordOp::Delete => Some(StoredStep::Delete(key)),
            RecordOp::DeleteAll => Some(StoredStep::DeleteAll),
            RecordOp::ModifyAll => match args.first() {
                Some(Value::Integer(p)) if self.assumed_values_stored.covers(id, *p as usize) => Some(
                    StoredStep::Rewritten(*p as usize, self.assumed_value_kept_keys(rec, &t)?),
                ),
                _ => None,
            },
            _ => None,
        })
    }

    /// The keys of the stored rows of `rec`'s table that its filters keep.
    fn assumed_value_kept_keys(&mut self, rec: &Rec, t: &TableDef) -> Result<Vec<Vec<Value>>, Signal> {
        let cx = self.cx_for(rec, t)?;
        let rows = self.store_for(rec)?.stored_rows(&cx, t);
        let mut keys = Vec::new();
        for row in &rows {
            if self.row_passes(rec, t, row)? {
                keys.push(t.primary_key(row));
            }
        }
        Ok(keys)
    }

    /// After the record method `step` was worked out for ran on `rec` with result `r`: a method that wrote no row (an error,
    /// or `false`) changes no mark.
    pub(crate) fn assumed_value_after_op(&mut self, step: Option<StoredStep>, rec: &Rec, r: &Result<Value, Signal>) {
        let Some(step) = step else {
            return;
        };
        if !matches!(r, Ok(v) if !matches!(v, Value::Boolean(false))) {
            if let StoredStep::Rename(_, mark) = step {
                rec.borrow_mut().fields.set_value_mark(mark);
            }
            return;
        }
        let (Some(id), Ok(t)) = (self.temporary_assumed_table(rec), self.table(rec)) else {
            return;
        };
        match step {
            StoredStep::Write => {
                let (key, mark) = {
                    let r = rec.borrow();
                    (t.primary_key(&r.fields), r.fields.value_mark())
                };
                self.assumed_values_stored.put(id, key, mark);
            }
            StoredStep::Delete(key) => self.assumed_values_stored.put(id, key, None),
            // The row keeps its values under the new key, the buffer holds that row.
            StoredStep::Rename(old, _) => {
                let mark = self.assumed_values_stored.get(id, &old);
                self.assumed_values_stored.put(id, old, None);
                let key = t.primary_key(&rec.borrow().fields);
                self.assumed_values_stored.put(id, key, mark);
                rec.borrow_mut().fields.set_value_mark(mark);
            }
            StoredStep::DeleteAll => {
                let Ok(cx) = self.cx_for(rec, &t) else {
                    return;
                };
                let Ok(store) = self.store_for(rec) else {
                    return;
                };
                let left: Vec<Vec<Value>> = store
                    .stored_rows(&cx, &t)
                    .iter()
                    .map(|row| t.primary_key(row))
                    .collect();
                if let Some(rows) = self.assumed_values_stored.0.get_mut(&id) {
                    rows.retain(|(k, _)| left.iter().any(|l| same_key(l, k)));
                }
            }
            StoredStep::Rewritten(at, keys) => {
                for key in keys {
                    let mark = self.assumed_values_stored.get(id, &key).and_then(|m| m.without(at));
                    self.assumed_values_stored.put(id, key, mark);
                }
            }
        }
    }
}
