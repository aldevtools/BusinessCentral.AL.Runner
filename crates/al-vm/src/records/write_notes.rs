//! Notes of a record's writes for `stale_verdict`.

use super::*;
use crate::state::{TxWrite, TxWriteKind, WriteBy};
use al_builtins::value::{TemporaryWrite, TemporaryWrites};

impl Session {
    /// What `record_op_inner` notes of a record method before it runs: the table, the row-code read and the write log.
    pub(super) fn note_record_op(&mut self, table: u32, method: RecordOp, rec: &Rec) {
        self.note_table(table, method.writes());
        self.note_record_write(method, rec);
        self.note_row_code_record_op(method, rec);
    }

    /// The write choke point of `record_op_inner`: a method that writes rows of a temporary `rec` is appended to the log of
    /// its table (`TempId::writes`), which no row version tells, as a temporary record has none. The log is the table's, so a
    /// write of any record that shares the table (`Copy(x, true)`, a var parameter, SetTable) is in it. A DeleteAll of a
    /// temporary table nothing has written to yet changes no row and is left out: the cells of corpus PR 1870 begin with it
    /// (`H.Fresh`); a table that holds rows has a log that is not `Empty`.
    pub(super) fn note_record_write(&mut self, method: RecordOp, rec: &Rec) {
        let Some(write) = TemporaryWrite::of(method) else {
            return;
        };
        let table = rec.borrow().temp_id.clone();
        if let Some(table) = table.filter(|t| !(method == RecordOp::DeleteAll && t.writes() == TemporaryWrites::Empty))
        {
            self.note_temporary_write(&table, write);
        }
    }

    /// The write `method` of `rec` ended with `result`. An Insert, Modify or Rename of a temporary record that did not answer
    /// true wrote no row, and no cell holds a failed write (review of PR 10433, 2026-12-10): its table's log is `Other`.
    /// Called by `record_op`, the one place every record method returns through.
    pub(super) fn note_record_write_result(&self, method: RecordOp, rec: &Rec, result: &Result<Value, Signal>) {
        let single_row = matches!(method, RecordOp::Insert | RecordOp::Modify | RecordOp::Rename);
        let failed = single_row && !matches!(result, Ok(Value::Boolean(true)));
        if let Some(table) = rec.borrow().temp_id.as_ref().filter(|_| failed) {
            table.note_write(TemporaryWrite::Other);
        }
    }

    /// A Rename of a temporary record to the key it has is no measured write (`TemporaryWrite::Other`).
    pub(super) fn note_temporary_same_key_rename(&self, rec: &Rec, same_key: bool) {
        if let Some(table) = rec.borrow().temp_id.clone().filter(|_| same_key) {
            self.note_temporary_write(&table, TemporaryWrite::Other);
        }
    }

    /// The write `write` to the temporary table `table` is about to run: appended to its log. A write through a RecordRef is no
    /// cell's (`Other`).
    pub(super) fn note_temporary_write(&self, table: &al_builtins::value::TempId, write: TemporaryWrite) {
        table.note_write(if self.through_recordref {
            TemporaryWrite::Other
        } else {
            write
        });
    }

    /// Records an Insert of `rec` for `stale_verdict`, keyed as the SQL row is (`sql_key`), with its writer and RunTrigger
    /// argument `run` (`TxWrite::by`); a temporary table's is not recorded, so its key is not worked out.
    pub(super) fn note_insert(&mut self, rec: &Rec, t: &TableDef, before: u64, run: bool) {
        if !rec.borrow().temporary {
            let pk = crate::sqltime::rounded_key(&t.primary_key(&rec.borrow().fields));
            self.note_write(
                rec,
                t,
                TxWriteKind::Insert,
                &pk,
                before,
                (Some(WriteBy::of(rec, run)), Vec::new()),
            );
        }
    }

    /// Records a single-row Modify of `rec` (the row of `pk`) for `stale_verdict`, with its writer and RunTrigger argument
    /// `run` (`TxWrite::by`) and the fields it changed (`TxWrite::changed`, `modified_fields`).
    pub(super) fn note_modify(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        pk: &[Value],
        before: u64,
        (run, changed): (bool, Vec<u32>),
    ) {
        self.note_write(
            rec,
            t,
            TxWriteKind::Modify,
            pk,
            before,
            (Some(WriteBy::of(rec, run)), changed),
        );
    }

    /// The ids of the stored fields below the system range (2000000000) whose value differs between the stored row `old` and
    /// the row `new` a Modify writes (`TxWrite::changed`; none without a stored row). A pair of values that does not compare
    /// counts as changed.
    pub(super) fn modified_fields(t: &TableDef, old: Option<&[Value]>, new: &[Value]) -> Vec<u32> {
        let Some(old) = old else { return Vec::new() };
        t.fields
            .iter()
            .zip(old.iter().zip(new))
            .filter(|(f, (a, b))| {
                f.stored && f.id < 2_000_000_000 && !al_builtins::ops::compare(a, b).is_ok_and(|o| o.is_eq())
            })
            .map(|(f, _)| f.id)
            .collect()
    }
}

impl WriteBy {
    /// A write of the record variable `rec` with RunTrigger `run`.
    pub(crate) fn of(rec: &Rec, run: bool) -> WriteBy {
        WriteBy {
            writer: Rc::as_ptr(rec) as usize,
            run_trigger: run,
        }
    }
}

/// Whether the open transaction inserted the row of `pk` in `table` and `company` and wrote nothing to it since, as far as
/// `writes` tell: the last of them that is to that key or to the whole table (a Rename, ModifyAll, DeleteAll, Truncate or other
/// write whose rows are not told apart) is an Insert of the row. Whether every store write is in `writes` is the caller's
/// question (`Session::writes_all_noted`).
pub(crate) fn inserted_unwritten(writes: &[TxWrite], table: u32, company: &Option<String>, pk: &[Value]) -> bool {
    let last = writes.iter().rev().find(|w| {
        w.table == table
            && w.company == *company
            && (same_key(&w.pk, pk)
                || !matches!(w.kind, TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete))
    });
    last.is_some_and(|w| w.kind == TxWriteKind::Insert && same_key(&w.pk, pk))
}

/// The log of the open transaction's `writes` to `table` in `company`, as the database cells of corpus PR 1870 hold them
/// (`record/validate/XRecRouteMatrixFieldKindsCallersStates.al`: `H.Stored` :193 clears the table and inserts, `Rename_*` :675,
/// :714 rename once or twice, :757 once with a related row, `Caller_*_AfterModifySubscriber` :490 modifies once): the same log
/// type as a temporary table's (`TemporaryWrites`). The Insert and the Modify are those of the record variable `writer` (any
/// variable when `None`: the record a RecordRef hands the event is a copy of the variable that wrote), a Rename is none through
/// a RecordRef and none from the key `pk` the buffer holds now (another variable's Rename of the row). Only Deletes and
/// DeleteAlls come before the Insert. Every other write to the table gives `Other`. Whether every store write is in `writes` is the caller's question
/// (`Session::writes_noted_past_related_rows`).
pub(crate) fn own_write_log(
    writes: &[TxWrite],
    table: u32,
    company: &Option<String>,
    pk: &[Value],
    writer: Option<usize>,
) -> TemporaryWrites {
    let mut log = TemporaryWrites::Empty;
    for w in writes.iter().filter(|w| w.table == table && w.company == *company) {
        let own = !w.through_recordref && w.by.as_ref().is_some_and(|b| writer.is_none_or(|h| b.writer == h));
        log = match (log, w.kind) {
            (TemporaryWrites::Empty, TxWriteKind::DeleteAll | TxWriteKind::Delete) => TemporaryWrites::Empty,
            (_, TxWriteKind::Insert) if own => log.then(TemporaryWrite::Insert),
            (_, TxWriteKind::Modify) if own => log.then(TemporaryWrite::Modify),
            (_, TxWriteKind::Rename) if !w.through_recordref && !same_key(&w.pk, pk) => {
                log.then(TemporaryWrite::Rename)
            }
            _ => TemporaryWrites::Other,
        };
    }
    log
}
