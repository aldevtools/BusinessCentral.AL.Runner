//! What the test wrote to the store between two calls on a page, when it is one Insert (assumption `by-value-hand-on-view`,
//! the list line of `Session::trapped_static_list_line`).
//!
//! Pinned by the cells of corpus PR 1790 (open), record/filters/ByValueTriggerHandlerScopePage.al, the same on 27.5, 28.5 and
//! 29.0: between `New()` of a list page opened by `Page.Run(Id, Rec)` and the `SetValue` of its line, an Insert into an
//! unrelated table (`Page_List_DrillDown_Full_UnrelatedWrite` :720, `Page_List_DrillDown_Plain_UnrelatedWrite` :752) gives the
//! result of no write (:672), and an Insert into the page's own table (`Page_List_DrillDown_Full_SameTableWrite` :736) gives a
//! fresh view that counts the new row (each cell writes one row). Any other write kind (Modify, Delete, ModifyAll, DeleteAll, Rename, a write through a
//! RecordRef, a write that is not a Record write) is not measured: the gap is [`TreeGap::Other`] and
//! `PageState::tree_calls_unknown` keeps every reader refusing, as it did before this module.

use super::*;
use crate::state::{TxWriteKind, WriteCounts};
use al_builtins::value::WriteLogMark;

/// The store when the last call on a page tree ended (`PageState::tree_call_end`).
#[derive(Debug, Clone, Copy)]
pub struct CallEnd {
    log: WriteLogMark,
    counter: u64,
    noted: u64,
    unmeasured: u64,
}

/// The writes the test made between the calls of a page tree (`PageState::tree_gap`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum TreeGap {
    /// No write between two calls.
    #[default]
    None,
    /// One gap, after the `after`-th call, and it was one single-row Insert of a Record.
    OneInsert { after: usize },
    /// Any other write, or a second gap.
    Other,
}

impl TreeGap {
    /// A gap after `calls` calls, of `inserts_only` (one Insert) writes, joins the gaps so far.
    pub(super) fn then(self, calls: usize, inserts_only: bool) -> TreeGap {
        match (self, inserts_only) {
            (TreeGap::None, true) => TreeGap::OneInsert { after: calls },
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

    /// Whether the store took exactly one write since `end`: a single-row Insert of a Record, noted in the write log, in one
    /// unbroken run of the store's change counter, and no write that is not a Record write.
    pub(super) fn inserts_only_since(&self, end: CallEnd) -> bool {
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
            && at == self.store.change_counter()
            && counts.all - end.noted == writes.len() as u64
            && counts.unmeasured == end.unmeasured
    }
}
