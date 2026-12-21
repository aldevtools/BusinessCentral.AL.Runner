//! What the test wrote to the store between two calls on a page, when it is one Insert (assumption `by-value-hand-on-view`,
//! the list line of `Session::trapped_static_list_line`).
//!
//! Measured by the cells of corpus PR 1790 (merged, not pinned yet), record/filters/ByValueTriggerHandlerScopePage.al, the
//! same on 27.5, 28.5 and 29.0: between `New()` of a list page opened by `Page.Run(Id, Rec)` and the `SetValue` of its line,
//! an `Insert()` into an unrelated table with no code (`Page_List_DrillDown_Full_UnrelatedWrite` :720,
//! `Page_List_DrillDown_Plain_UnrelatedWrite` :752) gives the result of no write (:672), and an `Insert(false)` into the
//! page's own table of a row outside the page's filters (`Page_List_DrillDown_Full_SameTableWrite` :736, `Attribute ID` 2
//! under the page's `Attribute ID` 1) gives a fresh view that counts the new row (each cell writes one row; no subscriber
//! listens to either table). Any other write (Modify, Delete, ModifyAll, DeleteAll, Rename, a write through a RecordRef, a
//! write that is not a Record write, an Insert that runs its trigger, a table with a subscriber, a row inside the page's
//! filters) is not measured: the gap is [`TreeGap::Other`] and `PageState::tree_calls_unknown` keeps every reader refusing,
//! as it did before this module.

use super::*;
use crate::state::{TxWrite, TxWriteKind, WriteBy, WriteCounts};
use al_builtins::filter::FieldFilter;
use al_builtins::value::WriteLogMark;

/// The page's source table (object index) and the filters of its Rec, in every group, when a gap is read
/// (`Session::gap_page_view`).
pub(super) type PageView = (usize, Vec<FieldFilter>);

/// The store when the last call on a page tree ended (`PageState::tree_call_end`).
#[derive(Debug, Clone, Copy)]
pub struct CallEnd {
    /// The write log then (`TxState::writes_since`).
    pub(super) log: WriteLogMark,
    /// The store's change counter then.
    pub(super) counter: u64,
    /// The writes the session had counted then (`WriteCounts::all`).
    pub(super) noted: u64,
    unmeasured: u64,
}

impl CallEnd {
    /// Whether a write was noted in the write log or counted between this end and `now`, also one that stamped no row (a
    /// ModifyAll or DeleteAll of no row, one that failed). A rollback that took back no write (an `asserterror` around a
    /// call that failed) is none.
    pub(super) fn wrote_before(&self, now: &CallEnd) -> bool {
        let same_tx = self.log.parts().0 == now.log.parts().0;
        self.noted != now.noted || self.unmeasured != now.unmeasured || (same_tx && self.log != now.log)
    }
}

/// The writes the test made between the calls of a page tree (`PageState::tree_gap`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum TreeGap {
    /// No write between two calls.
    #[default]
    None,
    /// One gap, after the `after`-th call, and it was one single-row Insert of a Record.
    OneInsert { after: usize },
    /// One gap, and it was a DeleteAll of a Record of another table than the page's (`Session::deletes_other_table_since`):
    /// the log clearing between the calls of the pinned cells of `validate_left_row.rs`.
    DeletedOtherTable,
    /// Any other write, or a second gap.
    Other,
}

impl TreeGap {
    /// A gap after `calls` calls, of `inserts_only` (one Insert) writes, joins the gaps so far.
    pub(super) fn then(self, calls: usize, inserts_only: bool, deleted_other_table: bool) -> TreeGap {
        match (self, inserts_only, deleted_other_table) {
            (TreeGap::None, true, _) => TreeGap::OneInsert { after: calls },
            (TreeGap::None, false, true) => TreeGap::DeletedOtherTable,
            _ => TreeGap::Other,
        }
    }
}

impl Session {
    /// The store now, for `PageState::tree_call_end`.
    pub(super) fn call_end(&self) -> CallEnd {
        let WriteCounts { all, unmeasured, .. } = self.tx.write_counts;
        CallEnd {
            log: self.tx.write_log_mark(),
            counter: self.store.change_counter(),
            noted: all,
            unmeasured,
        }
    }

    /// The source table and the Rec filters of the open page `root`, for [`Session::inserts_only_since`].
    pub(super) fn gap_page_view(&self, root: &St) -> Option<PageView> {
        let r = root.borrow();
        let slot = self.engine.program.objects.get(r.object as usize)?.rec_slot?;
        let inst = r.instance.as_ref()?.borrow();
        match inst.globals.get(slot)? {
            Value::Record(rec) => {
                let rec = rec.borrow();
                Some((rec.table as usize, rec.filters.to_vec()))
            }
            _ => None,
        }
    }

    /// Whether the store took exactly one write since `end`: a single-row Insert of a Record, noted in the write log, in one
    /// unbroken run of the store's change counter, no write that is not a Record write, and the row one of the cells
    /// writes ([`Session::gap_row_measured`]).
    pub(super) fn inserts_only_since(&self, end: CallEnd, page: Option<&PageView>) -> bool {
        let Some(writes) = self.tx.writes_since(end.log) else {
            return false;
        };
        let counts = &self.tx.write_counts;
        let mut at = end.counter;
        let chained = writes.iter().all(|w| {
            let ok = w.kind == TxWriteKind::Insert && !w.through_recordref && w.bulk.is_none() && w.before == at;
            at = w.after;
            ok
        });
        writes.len() == 1
            && chained
            && page.is_some_and(|page| self.gap_row_measured(&writes[0], page))
            && at == self.store.change_counter()
            && counts.all - end.noted == writes.len() as u64
            && counts.unmeasured == end.unmeasured
    }

    /// Whether the store took, since `end`, only the Record writes of one DeleteAll of a table other than the page's, in the
    /// session's company, a table no event subscriber listens to, RunTrigger false (the cells call `DeleteAll()`), noted in the write log and in one unbroken run of the store's
    /// change counter (corpus testpage/RzUpdateFromValidate.al: `Log.Clear()` between `GoToKey` and the `SetValue` of every RZG
    /// cell: a `DeleteAll` of the log table, a table of another object than the page's).
    pub(super) fn deletes_other_table_since(&self, end: CallEnd, page: Option<&PageView>) -> bool {
        let Some((page_table, _)) = page else {
            return false;
        };
        let Some(writes) = self.tx.writes_since(end.log) else {
            return false;
        };
        let counts = &self.tx.write_counts;
        let table_ok = |w: &TxWrite| {
            w.table as usize != *page_table
                && matches!(w.by, Some(WriteBy { run_trigger: false, .. }))
                && w.company.is_none()
                && !w.through_recordref
                && !self.engine.events.any_subscriber_of(w.table as usize)
        };
        let Some((first, rest)) = writes.split_first() else {
            return false;
        };
        first.kind == TxWriteKind::DeleteAll
            && first.before == end.counter
            && first
                .bulk
                .is_some_and(|b| b.entries == rest.len() && b.counter == self.store.change_counter())
            && writes.iter().all(|w| table_ok(w) && w.table == first.table)
            && rest.iter().all(|w| w.kind == TxWriteKind::Delete)
            && counts.all - end.noted == writes.len() as u64
            && counts.unmeasured - end.unmeasured == 1
    }

    /// Whether the Insert `w` has the facts of the cells' writes, each by equality: RunTrigger false (`Insert()` :576,
    /// `Insert(false)` :581), the session's company, no subscriber to an event of the written table, and either a table other
    /// than the page's source table, or the page's table with the stored row outside the page's filters (every filter on a
    /// Normal field).
    fn gap_row_measured(&self, w: &TxWrite, (page_table, filters): &PageView) -> bool {
        let table = w.table as usize;
        let plain = matches!(w.by, Some(WriteBy { run_trigger: false, .. }))
            && w.company.is_none()
            && !self.engine.events.any_subscriber_of(table);
        plain && (table != *page_table || self.row_outside(table, &w.pk, filters))
    }

    /// Whether the stored row of `table` with primary key `pk` fails `filters`, each a filter on a Normal field whose
    /// matching is pinned.
    fn row_outside(&self, table: usize, pk: &[Value], filters: &[FieldFilter]) -> bool {
        let Some(t) = self.engine.tables.get(table).and_then(|t| t.clone()) else {
            return false;
        };
        let fields = self.engine.program.objects[table].table.as_ref();
        let checked = filters.iter().all(|f| {
            f.expr.unpinned_match().is_none() && fields.and_then(|x| x.fields.get(f.field)).is_some_and(|x| x.stored)
        });
        let row = self.store.get(&self.cx, &t, pk).ok().flatten();
        checked && row.is_some_and(|row| !al_builtins::filter::row_passes_checked(&row, filters))
    }
}
