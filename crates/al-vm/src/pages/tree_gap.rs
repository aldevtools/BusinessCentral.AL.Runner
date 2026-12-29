//! What the test wrote to the store between two calls on a page, when it is one measured write.
//!
//! One `Modify(false)` of a row of the page's table (`TreeGap::OneModify`) has one reader, the changed row of
//! corpus-pr3020:"PTA Trigger Answer Tests"/CondStoredRowChangedEdit (`record_trigger_answer.rs`).
//!
//! One Insert is read by the list line of `Session::trapped_static_list_line` (assumption `by-value-hand-on-view`).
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
    log: WriteLogMark,
    counter: u64,
    noted: u64,
    unmeasured: u64,
}

/// The one write of a gap (`Session::one_write_since`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum OneWrite {
    Insert,
    Modify,
}

/// The writes the test made between the calls of a page tree (`PageState::tree_gap`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum TreeGap {
    /// No write between two calls.
    #[default]
    None,
    /// One gap, after the `after`-th call, and it was one single-row Insert of a Record.
    OneInsert { after: usize },
    /// One gap, after the `after`-th call, and it was one `Modify(false)` of a row of the page's table (corpus PR 3020,
    /// `CondStoredRowChangedEdit`; read by `record_trigger_answer.rs`).
    OneModify { after: usize },
    /// One or more gaps, each a DeleteAll of a Record of another table than the page's (`Session::deletes_other_table_since`):
    /// the log clearing between the calls of the pinned cells of `validate_left_row.rs`; no, one and two of them give the same
    /// result (corpus pull request 2568, SqoTests.al:544 "LT SQO Order Tests": SQ_A_GX_*, SQ_A_XGX_*, SQ_A_XGWX_*).
    DeletedOtherTable,
    /// Any other write, or a second gap of another kind.
    Other,
}

impl TreeGap {
    /// A gap after `calls` calls, of the one measured write `one` or of a DeleteAll, joins the gaps so far.
    pub(super) fn then(self, calls: usize, one: Option<OneWrite>, deleted_other_table: bool) -> TreeGap {
        match (self, one, deleted_other_table) {
            (TreeGap::None, Some(OneWrite::Insert), _) => TreeGap::OneInsert { after: calls },
            (TreeGap::None, Some(OneWrite::Modify), _) => TreeGap::OneModify { after: calls },
            (TreeGap::None | TreeGap::DeletedOtherTable, None, true) => TreeGap::DeletedOtherTable,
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

    /// The source table and the Rec filters of the open page `root`, for [`Session::one_write_since`].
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

    /// The one measured write the store took since `end`: a single-row Insert or Modify of a Record, noted in the write
    /// log, in one unbroken run of the store's change counter, no write that is not a Record write. An Insert writes a row
    /// of the cells ([`Session::gap_row_measured`]); a Modify is `Modify(false)` of the page's table.
    pub(super) fn one_write_since(&self, end: CallEnd, page: Option<&PageView>) -> Option<OneWrite> {
        let writes = self.tx.writes_since(end.log)?;
        let counts = &self.tx.write_counts;
        let page = page?;
        let w = writes.first()?;
        let alone = writes.len() == 1
            && self.only_single_writes(writes, end.counter)
            && counts.all - end.noted == 1
            && counts.unmeasured == end.unmeasured;
        match w.kind {
            TxWriteKind::Insert if alone && self.gap_row_measured(w, page) => Some(OneWrite::Insert),
            TxWriteKind::Modify if alone && self.plain_gap_write(w) && w.table as usize == page.0 => {
                Some(OneWrite::Modify)
            }
            _ => None,
        }
    }

    /// Whether the store changed since change counter `from` only by `writes`, each a single-row Insert of a Record, in one
    /// unbroken run of the counter. No writes: the counter is still `from`.
    pub(super) fn only_single_inserts(&self, writes: &[TxWrite], from: u64) -> bool {
        writes.iter().all(|w| w.kind == TxWriteKind::Insert) && self.only_single_writes(writes, from)
    }

    /// The same for single-row writes of a Record of any kind.
    fn only_single_writes(&self, writes: &[TxWrite], from: u64) -> bool {
        let mut at = from;
        writes.iter().all(|w| {
            let ok = !w.through_recordref && w.bulk.is_none() && w.before == at;
            at = w.after;
            ok
        }) && at == self.store.change_counter()
    }

    /// RunTrigger false, the session's company, no subscriber to an event of the written table.
    fn plain_gap_write(&self, w: &TxWrite) -> bool {
        matches!(w.by, Some(WriteBy { run_trigger: false, .. }))
            && w.company.is_none()
            && !self.engine.events.any_subscriber_of(w.table as usize)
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
        self.plain_gap_write(w) && (table != *page_table || self.row_outside(table, &w.pk, filters))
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
