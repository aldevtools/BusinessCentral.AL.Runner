//! Notes of a record's writes for `stale_verdict`.

use super::*;
use crate::state::{TxWrite, TxWriteKind};

impl Session {
    /// Records an Insert of `rec` for `stale_verdict`, keyed as the SQL row is (`sql_key`); a temporary table's is not
    /// recorded, so its key is not worked out.
    pub(super) fn note_insert(&mut self, rec: &Rec, t: &TableDef, before: u64) {
        if !rec.borrow().temporary {
            let pk = crate::sqltime::rounded_key(&t.primary_key(&rec.borrow().fields));
            self.note_write(rec, t, crate::state::TxWriteKind::Insert, &pk, before, None);
        }
    }

    /// Records a single-row Modify of `rec` (the row of `pk`) for `stale_verdict`, with its writer and whether it ran the
    /// trigger (`run`; `TxWrite::modify_by`, read by `modified_once_by_other`).
    pub(super) fn note_modify(&mut self, rec: &Rec, t: &TableDef, pk: &[Value], before: u64, run: bool) {
        let by = crate::state::ModifyBy {
            writer: Rc::as_ptr(rec) as usize,
            run_trigger: run,
        };
        self.note_write(rec, t, TxWriteKind::Modify, pk, before, Some(by));
    }
}

/// Whether the open transaction inserted the row of `pk` in `table` and `company` and wrote nothing to it since, as far as
/// `writes` tell: the last of them that is to that key or to the whole table (a Rename, ModifyAll, DeleteAll, Truncate or other
/// write whose rows are not told apart) is an Insert of the row. Whether every store write is in `writes` is the caller's
/// question (`Session::writes_all_noted`).
pub(crate) fn inserted_unwritten(writes: &[TxWrite], table: u32, company: &Option<String>, pk: &[Value]) -> bool {
    let mut last = writes_to_row(writes, table, company, pk);
    last.next()
        .is_some_and(|w| w.kind == TxWriteKind::Insert && same_key(&w.pk, pk))
}

/// Whether the writes to the row of `pk` (as `inserted_unwritten` counts them) since the last Commit are one DeleteAll of the
/// table, then the open transaction's Insert of the row, and nothing else: the sequence `AfterInsert` writes
/// (record/validate/XRecTableProcThroughCodeunit.al:337-345) before `Way3_FindFirst` (:759-771).
pub(crate) fn inserted_after_delete_all(
    writes: &[TxWrite],
    table: u32,
    company: &Option<String>,
    pk: &[Value],
) -> bool {
    let rest: Vec<&TxWrite> = writes_to_row(writes, table, company, pk).collect();
    matches!(rest.as_slice(), [insert, delete_all]
        if insert.kind == TxWriteKind::Insert && same_key(&insert.pk, pk) && delete_all.kind == TxWriteKind::DeleteAll)
}

/// Whether the writes to the row of `pk` (as `inserted_unwritten` counts them) since the last Commit are one single-row
/// `Modify(false)`, not through a RecordRef, by another record variable than `reader`, either alone (a committed row) or right
/// after the open transaction's Insert of the row: the two sequences record/validate/XRecTableProcThroughCodeunit.al measured
/// before a Get (`Way3_GetOfCommittedRowModifiedByOther` :790-807, `Way3_GetOfInsertedRowModifiedByOther` :810-826).
pub(crate) fn modified_once_by_other(
    writes: &[TxWrite],
    (table, company): (u32, &Option<String>),
    pk: &[Value],
    reader: usize,
) -> bool {
    let mut last = writes_to_row(writes, table, company, pk);
    let one_modify = last.next().is_some_and(|w| {
        w.kind == TxWriteKind::Modify
            && same_key(&w.pk, pk)
            && !w.through_recordref
            && w.modify_by.is_some_and(|m| !m.run_trigger && m.writer != reader)
    });
    one_modify
        && last
            .next()
            .is_none_or(|w| w.kind == TxWriteKind::Insert && same_key(&w.pk, pk))
}

/// The writes of `writes` to the row of `pk` in `table` and `company`, or to the whole table, newest first.
fn writes_to_row<'a>(
    writes: &'a [TxWrite],
    table: u32,
    company: &'a Option<String>,
    pk: &'a [Value],
) -> impl Iterator<Item = &'a TxWrite> {
    writes.iter().rev().filter(move |w| {
        w.table == table
            && w.company == *company
            && (same_key(&w.pk, pk)
                || !matches!(w.kind, TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete))
    })
}
