//! The mark of a RelationFieldNo 0 of the Field table that rests on the assumption `relation-field-no-without-field`
//! (`field_relation::relation_columns`, issue 10396). The mark goes with the value, not with a row's key (review of
//! al-runner PR 10861, round 3): a 0 AL wrote is AL's, also under the key of such a field, and a copy of the value keeps it
//! under any key. The cases: al-test-cli suite `field_relation_field_no_without_field`.
//!
//! The values of a row of the Key table that rest on `key-table-declared-key-properties` go the same way. What tells them is
//! the row alone (`fields::key_row_mark`), so a stored row of a temporary Key table needs no mark beside it.
//!
//! - A buffer carries it in its values (`Fields::value_mark`). Set where the buffer takes a row of the database Field table,
//!   whose key is the field it describes ([`Session::relation_field_no_load`]); copied by every copy of the buffer (a clone,
//!   an assignment through [`copied`], TransferFields from a Field record through [`transferred`], the xRec of a
//!   Modify or a Rename); dropped by an AL
//!   write of the value ([`al_write`]).
//! - A stored row of a temporary Field table is values alone, so its mark is kept beside it ([`StoredMarks`]): copied with
//!   the rows into a background session's table, moved with the tables to the next session, dropped with a freed table.
//! - A page keeps its rows as values alone and puts them back into its records: a page control's read of such a 0, and the
//!   page's record and xRec when a page routine starts, are told by the row's key ([`Session::relation_field_no_page_row_mark`]).
//! - A read marks the assumption only where the read value carries the mark ([`relation_field_no_value_read`]). A row
//!   the database holds is read by its key ([`relation_field_no_database_row_read`]).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_fields::{Fields, ValueMark};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::collections::HashMap;

use super::Rec;
use crate::{Session, Signal};

#[cfg(test)]
mod tests;

/// A read of the value at `at` of buffer `fields` marks the assumption that value rests on, and only such a read. Every read
/// of a record field asks this, so all but a read of a marked value end at the two comparisons here.
#[inline(always)]
pub(crate) fn relation_field_no_value_read(fields: &Fields, at: usize) {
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
pub(crate) fn relation_field_no_database_row_read(engine: &crate::Engine, object: usize, row: &[Value], at: usize) {
    if matches!(row.get(at), Some(Value::Integer(0))) && engine.table_facts[object].relation_field_no == Some(at) {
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

/// The assumption RelationFieldNo of `row`, a row of the database Field table, rests on: told by its key.
fn database_row_assumption(engine: &crate::Engine, object: usize, row: &[Value]) -> Option<Assumption> {
    let t = engine.tables[object].as_ref()?;
    crate::platform::fields::relation_field_no_assumption(engine, t, row)
}

fn same_key(a: &[Value], b: &[Value]) -> bool {
    al_builtins::filter::key_cmp(a, b) == std::cmp::Ordering::Equal
}

/// The marks of the stored rows of the temporary Field tables, per table (`TempId::id`) and primary key. Insert and Modify
/// write the buffer's, Rename moves it, Delete, DeleteAll and a ModifyAll of RelationFieldNo drop it
/// ([`Session::relation_field_no_after_op`]); Get, the finds and Next load it with the row
/// ([`Session::relation_field_no_load`]); CalcSums ([`StoredRows`]) and a filtered or ordered scan read it per row.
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

/// The marks of the stored rows of one temporary Field table, for a read of many rows (CalcSums, flowfields.rs).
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

/// What a record method does to the marks of the stored rows of a temporary Field table, worked out before it runs.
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
    /// ModifyAll of RelationFieldNo: the rows under these keys, the ones the filters kept, lose theirs.
    Rewritten(Vec<Vec<Value>>),
}

impl Session {
    /// The table id and the position of RelationFieldNo of `rec`, when it is a record of a temporary Field table.
    pub(super) fn temporary_field_table(&self, rec: &Rec) -> Option<(u64, usize)> {
        let r = rec.borrow();
        if !r.temporary {
            return None;
        }
        let at = self.engine.table_facts[r.table as usize].relation_field_no?;
        Some((r.temp_id.as_ref()?.id(), at))
    }

    /// A page control's read of the field at `at` of page record `rec` marks what the row under the buffer's key rests on
    /// ([`Session::relation_field_no_page_row_mark`]).
    pub(super) fn relation_field_no_page_row_read(&self, rec: &Rec, at: usize) {
        if let Some(m) = self.relation_field_no_page_row_mark(rec).filter(|m| m.covers(at)) {
            assume(m.assumption);
        }
    }

    /// Records `recs` hold values a page put back from its rows: the page's record and xRec when a page routine starts
    /// (pages.rs `page_call`), the image a page left for the xRec of a Modify (`modify_xrec`). Each takes the mark of the
    /// row under its key, as a load gives it ([`Session::relation_field_no_load`]).
    pub(crate) fn relation_field_no_put_back(&self, recs: &[Rec]) {
        for rec in recs {
            if let Some(m) = self.relation_field_no_page_row_mark(rec) {
                rec.borrow_mut().fields.set_value_mark(Some(m));
            }
        }
    }

    /// The mark of the row under the key of page record `rec`, when it holds an unmarked RelationFieldNo 0 of a Field table or
    /// an unmarked row of a Key table:
    /// the page keeps its rows as values alone and puts them back into its records (pages/state `WindowRow`), so the mark
    /// of a row the page put back is told by its key, as a load tells it ([`Session::relation_field_no_load`]). Without it
    /// a 0 read off a restored row would be a clean answer where main refuses the row (al-test-cli suite
    /// `field_relation_field_no_without_field`, `page_routine_reads_restored_row`). A 0 AL wrote into the page's record
    /// under such a key is marked too: a flag more, never a clean answer less.
    fn relation_field_no_page_row_mark(&self, rec: &Rec) -> Option<ValueMark> {
        let r = rec.borrow();
        let facts = &self.engine.table_facts[r.table as usize];
        let no_field = |at: usize| matches!(r.fields.get(at), Some(Value::Integer(0)));
        if r.fields.value_mark().is_some() || !(facts.key_table || facts.relation_field_no.is_some_and(no_field)) {
            return None;
        }
        let t = self.table(rec).ok()?;
        self.relation_field_no_row_mark(&r, &t, &r.fields[..])
    }

    /// Buffer `r` takes `row` of table `t` (records.rs `load`): with the mark of the row of the database Field table, told by
    /// its key since the row is the field, the one a stored row of a temporary Field table was stored with, or the one a row
    /// of the Key table tells itself; any other row has none.
    pub(crate) fn relation_field_no_load(&self, r: &mut RecordState, t: &TableDef, row: Vec<Value>) {
        let mark = self.relation_field_no_row_mark(r, t, &row);
        r.fields = row.into();
        r.fields.set_value_mark(mark);
    }

    fn relation_field_no_row_mark(&self, r: &RecordState, t: &TableDef, row: &[Value]) -> Option<ValueMark> {
        let facts = &self.engine.table_facts[r.table as usize];
        if facts.key_table {
            return crate::platform::fields::key_row_mark(&self.engine, t, row);
        }
        let at = facts.relation_field_no?;
        if r.temporary {
            return self
                .relation_field_no_stored
                .get(r.temp_id.as_ref()?.id(), &t.primary_key(row));
        }
        // Only a relation that names a table and no field can rest on the entry: the rest of the rows skip the lookup.
        if !super::no_field_zero(t, row) {
            return None;
        }
        let a = database_row_assumption(&self.engine, r.table as usize, row)?;
        ValueMark::on([at], a)
    }

    /// The marks of the stored rows of `rec`'s table, when it is a temporary Field table (CalcSums, flowfields.rs).
    pub(crate) fn relation_field_no_stored_rows(&self, rec: &Rec) -> StoredRows {
        match self.temporary_field_table(rec) {
            Some((id, _)) => StoredRows(self.relation_field_no_stored.rows(id).to_vec()),
            None => StoredRows(Vec::new()),
        }
    }

    /// Before record method `method` with `args` on `rec` (records.rs `record_op`): the scan of a temporary Field table
    /// ([`Session::relation_field_no_temporary_scan`]), and what the method will do to the marks of its stored rows.
    pub(crate) fn relation_field_no_before_op(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
    ) -> Result<Option<StoredStep>, Signal> {
        self.relation_field_no_temporary_scan(method, rec)?;
        let Some((id, at)) = self.temporary_field_table(rec) else {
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
        if self.relation_field_no_stored.rows(id).is_empty() {
            return Ok(None);
        }
        Ok(match method {
            RecordOp::Delete => Some(StoredStep::Delete(key)),
            RecordOp::DeleteAll => Some(StoredStep::DeleteAll),
            RecordOp::ModifyAll if matches!(args.first(), Some(Value::Integer(p)) if *p as usize == at) => {
                Some(StoredStep::Rewritten(self.relation_field_no_kept_keys(rec, &t)?))
            }
            _ => None,
        })
    }

    /// The keys of the stored rows of `rec`'s table that its filters keep.
    fn relation_field_no_kept_keys(&mut self, rec: &Rec, t: &TableDef) -> Result<Vec<Vec<Value>>, Signal> {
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
    pub(crate) fn relation_field_no_after_op(
        &mut self,
        step: Option<StoredStep>,
        rec: &Rec,
        r: &Result<Value, Signal>,
    ) {
        let Some(step) = step else {
            return;
        };
        if !matches!(r, Ok(v) if !matches!(v, Value::Boolean(false))) {
            if let StoredStep::Rename(_, mark) = step {
                rec.borrow_mut().fields.set_value_mark(mark);
            }
            return;
        }
        let (Some((id, _)), Ok(t)) = (self.temporary_field_table(rec), self.table(rec)) else {
            return;
        };
        match step {
            StoredStep::Write => {
                let (key, mark) = {
                    let r = rec.borrow();
                    (t.primary_key(&r.fields), r.fields.value_mark())
                };
                self.relation_field_no_stored.put(id, key, mark);
            }
            StoredStep::Delete(key) => self.relation_field_no_stored.put(id, key, None),
            // The row keeps its values under the new key, the buffer holds that row.
            StoredStep::Rename(old, _) => {
                let mark = self.relation_field_no_stored.get(id, &old);
                self.relation_field_no_stored.put(id, old, None);
                let key = t.primary_key(&rec.borrow().fields);
                self.relation_field_no_stored.put(id, key, mark);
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
                if let Some(rows) = self.relation_field_no_stored.0.get_mut(&id) {
                    rows.retain(|(k, _)| left.iter().any(|l| same_key(l, k)));
                }
            }
            StoredStep::Rewritten(keys) => {
                for key in keys {
                    self.relation_field_no_stored.put(id, key, None);
                }
            }
        }
    }
}
