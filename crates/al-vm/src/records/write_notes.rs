//! Notes of a record's writes for `stale_verdict`.

use super::*;
use crate::state::{TxWrite, TxWriteKind, WriteBy};

impl Session {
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

/// Whether the open transaction wrote the row of `pk` in `table` and `company` only by an Insert or a Modify of it, then
/// Modifies of it, as far as `writes` tell: the writes to that key or to the whole table (as in [`inserted_unwritten`]) are,
/// in order, one Insert or Modify of the key and then Modifies of the key only. Whether every store write is in `writes` is
/// the caller's question.
pub(crate) fn inserted_or_modified(writes: &[TxWrite], table: u32, company: &Option<String>, pk: &[Value]) -> bool {
    first_write_then_modifies(writes, table, company, pk, &[TxWriteKind::Insert, TxWriteKind::Modify])
}

/// [`inserted_or_modified`] with an Insert as the first write.
pub(crate) fn inserted_then_modified(writes: &[TxWrite], table: u32, company: &Option<String>, pk: &[Value]) -> bool {
    first_write_then_modifies(writes, table, company, pk, &[TxWriteKind::Insert])
}

/// The writes to the key `pk` or to the whole table are, in order, one write of a kind in `first` to the key, then Modifies
/// of the key only.
fn first_write_then_modifies(
    writes: &[TxWrite],
    table: u32,
    company: &Option<String>,
    pk: &[Value],
    first: &[TxWriteKind],
) -> bool {
    let mut row = writes.iter().filter(|w| {
        w.table == table
            && w.company == *company
            && (same_key(&w.pk, pk)
                || !matches!(w.kind, TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete))
    });
    row.next()
        .is_some_and(|w| first.contains(&w.kind) && same_key(&w.pk, pk))
        && row.all(|w| w.kind == TxWriteKind::Modify && same_key(&w.pk, pk))
}
