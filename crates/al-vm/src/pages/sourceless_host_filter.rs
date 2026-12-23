//! A TestPage filter on a part whose host page has no source table (al-runner issue 11239). The gates that compare a filtered
//! part against measured shapes read the host's Rec, which such a host has none of. The one shape corpus PR 2587 measures
//! and the runner gives BC's values on runs the ordinary path, under an assumption; every other one is refused. Entry
//! points: `Session::sourceless_host_filter` (by `measured_reread`) and `refuse_sourceless_host_filter` (by `served`).

use super::part_update_left_view::HostStep;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;

/// The refusal of a filter on a part of a host without a source table that no probe measured.
pub(super) fn refuse_sourceless_host_filter() -> Result<(), Signal> {
    unsupported("TestFilter on a part of a page without a source table, on a shape no probe measured")
}

impl Session {
    /// The test's filter read the rows of part `st` of `host`, which has no source table, again after the part's own Update.
    /// Measured (corpus PR 2587, NoSrcHostPartFilter.al, "LT NSPF Test"/EditHost_FilterTwiceAroundSecondAction_PartShowsFilteredRow):
    /// a top-level Card the test opened with OpenEdit (not switched there from OpenView), its one part an unlinked ListPart over a temporary table, the Update
    /// asked from a host action, the test's filter one value finding one row or cleared leaving rows, neither page with a page trigger, a
    /// control trigger but the host's actions, an extension, a subscriber or a property but `SourceTableTemporary`. Not
    /// OpenView: there BC's Next on the one filtered row moves
    /// (ViewHost_KeyWithoutActionBefore_RefillShowsPrimaryKeyOrder), the runner's does not (al-runner issue 11310).
    pub(super) fn sourceless_host_filter(&mut self, host: &St, st: &St) -> Result<(), Signal> {
        if self.sourceless_host_filter_measured(host, st)? {
            assume(Assumption::SourcelessHostPartFilter);
            return Ok(());
        }
        refuse_sourceless_host_filter()
    }

    fn sourceless_host_filter_measured(&mut self, host: &St, st: &St) -> Result<bool, Signal> {
        let shape = {
            let engine = self.engine();
            let page_type = |page: &St| engine.object_facts[page.borrow().object as usize].page_type.clone();
            let quiet = |page: &St| {
                page_of(&engine, page)
                    .controls
                    .iter()
                    .all(|c| c.kind == ir::ControlKind::Action || c.triggers.is_empty())
            };
            let parts = page_of(&engine, host)
                .controls
                .iter()
                .filter(|c| c.kind == ir::ControlKind::Part)
                .count();
            host.borrow().test_open_edit()
                && !host.borrow().mode_switched_since_open
                && page_type(host) == Some(ir::PageType::Card)
                && parts == 1
                && !self.part_linked(st)
                && page_type(st) == Some(ir::PageType::Other("listpart".into()))
                && st.borrow().left_view_asked_by == HostStep::Action
                && self.page_declares_within(host, &[], &[])
                && self.page_declares_within(st, &[], &["sourcetabletemporary"])
                && quiet(host)
                && quiet(st)
        };
        if !shape {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let filtered = {
            let r = rec.borrow();
            r.temporary
                && r.key == 0
                && r.ascending
                && !r.marked_only
                && r.filters.len() <= 1
                // The filter is the one the test typed, not one the part's code wrote.
                && r.filters.iter().all(|f| {
                    f.group == 0 && matches!(f.expr, FilterExpr::Eq(_)) && st.borrow().test_typed_filter(&r, f.field).is_some()
                })
        };
        if !filtered {
            return Ok(false);
        }
        let value_filter = !rec.borrow().filters.is_empty();
        let used = self.ret_used;
        let rows = self.view_rows(&rec, 2);
        self.ret_used = used;
        // Every measured value filter finds exactly one row; the cleared one leaves two.
        let rows = rows?.len();
        Ok(if value_filter { rows == 1 } else { rows > 0 })
    }
}
