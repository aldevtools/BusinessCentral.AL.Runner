//! A TestPage filter on a part whose host page has no source table (al-runner issue 11239). The gates that compare a filtered
//! part against measured shapes read the host's Rec, which such a host has none of. The one shape corpus PR 2587 measures
//! and the runner gives BC's values on runs the ordinary path, under an assumption; every other one is refused. Entry
//! points: `Session::sourceless_host_filter` (by `measured_reread`) and `refuse_sourceless_host_filter` (by `served`).

use super::part_update_left_view::HostStep;
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;

/// The refusal of a filter on a part of a host without a source table that no probe measured.
pub(super) fn refuse_sourceless_host_filter() -> Result<(), Signal> {
    unsupported("TestFilter on a part of a page without a source table, on a shape no probe measured")
}

impl Session {
    /// The test's filter read the rows of part `st` of `host`, which has no source table, again after the part's own Update.
    /// Measured (corpus PR 2587, NoSrcHostPartFilter.al, "LT NSPF Test"/EditHost_FilterTwiceAroundSecondAction_PartShowsFilteredRow):
    /// a top-level Card the test opened with OpenEdit (not switched there from OpenView), its one part an unlinked ListPart over a temporary table, the Update
    /// asked from a host action with `false`, the test's filter one value on a stored Code field finding one row, or
    /// cleared leaving two, no test write on the part and no call on it but First, Next, a value read and the filter's,
    /// neither page with a page trigger, a control trigger but the host's actions, an extension, a subscriber, a property
    /// but `SourceTableTemporary` or a control property but `ApplicationArea` (an action's `Caption` too), and the part's
    /// table with no trigger, extension or subscriber. Not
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
        if !self.sourceless_host_pages_measured(host, st) || !sourceless_host_test_measured(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let filtered = {
            let r = rec.borrow();
            r.temporary
                && r.key == 0
                && r.ascending
                && r.adhoc.is_none()
                && r.field_descending == 0
                && !r.marked_only
                && r.filters.len() <= 1
                // The filter is the one the test typed, on a stored Code field, not one the part's code wrote.
                && r.filters.iter().all(|f| {
                    f.group == 0
                        && matches!(f.expr, FilterExpr::Eq(_))
                        && st.borrow().test_typed_filter(&r, f.field).is_some()
                        && table.fields[f.field].stored
                        && matches!(table.fields[f.field].ty, RtType::Code(_))
                })
        };
        if !filtered || !self.table_runs_no_trigger(table.object as usize) {
            return Ok(false);
        }
        let value_filter = !rec.borrow().filters.is_empty();
        let used = self.ret_used;
        let rows = self.view_rows(&rec, 3);
        self.ret_used = used;
        // Every measured value filter finds exactly one row; the cleared one leaves two.
        Ok(rows?.len() == if value_filter { 1 } else { 2 })
    }

    /// The two pages of the measured shape, and the part's Update that left its view: asked from a host action, with
    /// `false`.
    fn sourceless_host_pages_measured(&mut self, host: &St, st: &St) -> bool {
        let engine = self.engine();
        let page_type = |page: &St| engine.object_facts[page.borrow().object as usize].page_type.clone();
        // No trigger but the actions', and no control property but the ones the probe's controls declare.
        let quiet = |page: &St| {
            page_of(&engine, page).controls.iter().all(|c| {
                let action = c.kind == ir::ControlKind::Action;
                (action || c.triggers.is_empty())
                    && !c.factbox
                    && c.props
                        .iter()
                        .all(|(name, _)| name == "applicationarea" || (action && name == "caption"))
                    && c.part_link
                        .as_ref()
                        .is_none_or(|l| l.entries.is_empty() && l.view.is_none() && l.provider.is_none())
            })
        };
        let parts = page_of(&engine, host)
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Part)
            .count();
        (host.borrow().test_open_edit())
            && !host.borrow().mode_switched_since_open
            && page_type(host) == Some(ir::PageType::Card)
            && parts == 1
            && !self.part_linked(st)
            && page_type(st) == Some(ir::PageType::Other("listpart".into()))
            && st.borrow().left_view_asked_by == HostStep::Action
            && st.borrow().left_view_update_false
            && self.page_declares_within(host, &[], &[])
            && self.page_declares_within(st, &[], &["sourcetabletemporary"])
            && quiet(host)
            && quiet(st)
    }
}

/// What the test did on part `st` before: no write, and no call but the probe's (`Look` and `TryStep` of "LT NSPF Test").
fn sourceless_host_test_measured(st: &St) -> bool {
    let s = st.borrow();
    !s.test_calls_overflow
        && s.test_calls.iter().all(|call| match call {
            TestCall::Read => true,
            TestCall::Page(m) | TestCall::Other(m) => matches!(
                m,
                PageMethod::First
                    | PageMethod::Next
                    | PageMethod::Filter
                    | PageMethod::SetFilter
                    | PageMethod::SetCurrentKey
                    | PageMethod::Ascending
            ),
            TestCall::Write(_) => false,
        })
}
