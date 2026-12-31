//! A Modify or Delete through a buffer whose row a later ModifyAll of the open transaction wrote (al-runner issue 12659).
//! What it raises depends on the route of that ModifyAll (`Session::bulk_route_known`). Every other shape keeps
//! `stale_verdict`'s answer.
//!
//! corpus PR 3137 (open), "Test Bulk Write By Row".
//!
//! Entry points: `Session::bulk_written_refusal`, asked by `stale_verdict`, and `Session::no_row_bulk_by_row`, asked by
//! `table_writes_known` for one that matched no row.

use super::*;
use crate::records::delete_all_media::media_fields;
use crate::state::{TxWrite, TxWriteKind};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{ReadBy, RowOrigin};

/// The buffer and the stored row a write meets: `mine` is the buffer's row version, `theirs` the stored one, `committed` the
/// one the last Commit left (`None`: the open transaction inserted the row).
pub(super) struct StaleRow<'a> {
    pub(super) company: &'a Option<String>,
    pub(super) pk: &'a [Value],
    pub(super) mine: i64,
    pub(super) theirs: i64,
    pub(super) committed: Option<i64>,
    pub(super) origin: Option<RowOrigin>,
}

impl Session {
    /// The error of `write` through the buffer of `row`, where a ModifyAll wrote that row after the buffer read it:
    ///
    /// | ModifyAll | row | Modify() | Delete() |
    /// |---|---|---|---|
    /// | one statement | committed | row just updated | row just updated |
    /// | one statement | inserted, not committed | row just updated | writes |
    /// | row by row | committed | record changed | record changed |
    /// | row by row | inserted, not committed | writes | writes |
    ///
    /// Measured for a buffer a Get gave, also one that modified the row after it, with no other write of the row in the
    /// open transaction but its Insert. `Ok`: nothing here decides.
    pub(super) fn bulk_written_refusal(
        &self,
        t: &TableDef,
        rec: &Rec,
        row: StaleRow<'_>,
        write: StaleWrite,
    ) -> Result<(), Signal> {
        if !matches!(
            write,
            StaleWrite::Modify { run_trigger: false } | StaleWrite::Delete { run_trigger: false }
        ) {
            return Ok(());
        }
        // A buffer whose Insert failed runs its events before it raises (`refuse_stale_modify`,
        // corpus:"LT Y71 Failed Insert Modify"): not measured here.
        if (rec.borrow().failed_insert.as_ref()).is_some_and(|f| f.version == row.mine) {
            return Ok(());
        }
        let inserted = match row.committed {
            None => true,
            Some(c) if c == row.mine => false,
            Some(_) => return Ok(()),
        };
        let read_by_get = row
            .origin
            .is_some_and(|o| o.read_by == ReadBy::Get && !o.from_find && !o.lock_only);
        if row.mine >= row.theirs || !read_by_get || self.tx.rolled_back || !self.stale_writes_noted() {
            return Ok(());
        }
        let Some(run_trigger) = self.only_modify_all_of(t, rec, row.company, row.pk) else {
            return Ok(());
        };
        let by_row = self.bulk_route_known(t, RecordOp::ModifyAll, run_trigger);
        let error = match by_row {
            Some(false) if !inserted || matches!(write, StaleWrite::Modify { .. }) => Self::row_just_updated(),
            Some(true) if !inserted => self.record_changed(t, rec)?,
            _ => return Ok(()),
        };
        assume(Assumption::BulkWriteRouteStaleBuffer);
        Err(error)
    }

    /// Whether the ModifyAll or DeleteAll `bulk`, which matched no row, went row by row, for a stale buffer's `write` after it:
    /// one statement is table contact (the buffer writes), row by row is none (the write raises). `None`, the caller's refusal:
    /// any other write, a route not known, a DeleteAll of a table with media fields.
    pub(super) fn no_row_bulk_by_row(&self, t: &TableDef, bulk: &TxWrite, write: StaleWrite) -> Option<bool> {
        let method = match bulk.kind {
            TxWriteKind::ModifyAll => RecordOp::ModifyAll,
            TxWriteKind::DeleteAll if media_fields(t) == (vec![], vec![]) => RecordOp::DeleteAll,
            _ => return None,
        };
        if !matches!(
            write,
            StaleWrite::Modify { run_trigger: false } | StaleWrite::Delete { run_trigger: false }
        ) {
            return None;
        }
        let by_row = self.bulk_route_known(t, method, bulk.by?.run_trigger)?;
        assume(Assumption::BulkWriteRouteStaleBuffer);
        Some(by_row)
    }

    /// The RunTrigger argument of the one ModifyAll that wrote the row `pk` of `t`, where the open transaction wrote that row
    /// in no other way than by its Insert and by Modifies through `rec` before it.
    fn only_modify_all_of(&self, t: &TableDef, rec: &Rec, company: &Option<String>, pk: &[Value]) -> Option<bool> {
        let writes = &self.tx.open.writes;
        let of_row =
            |w: &TxWrite| w.table == t.object && w.company == *company && super::stale_rule::same_key(&w.pk, pk);
        let holder = std::rc::Rc::as_ptr(rec) as usize;
        let mut found = None;
        // The index after the rows of the ModifyAll that wrote the row.
        let mut after_bulk = 0;
        for (i, w) in writes.iter().enumerate() {
            if w.kind == TxWriteKind::ModifyAll && w.table == t.object && w.company == *company {
                let end = w.bulk?;
                if writes[i + 1..i + 1 + end.entries].iter().any(of_row) {
                    if found.is_some() {
                        return None;
                    }
                    found = Some(w.by?.run_trigger);
                    after_bulk = i + 1 + end.entries;
                }
                continue;
            }
            if i < after_bulk || !of_row(w) {
                continue;
            }
            let own_modify = w.kind == TxWriteKind::Modify && w.by.is_some_and(|b| b.writer == holder);
            if found.is_some() || !(w.kind == TxWriteKind::Insert || own_modify) {
                return None;
            }
        }
        found
    }
}
