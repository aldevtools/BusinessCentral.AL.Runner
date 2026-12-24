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
use std::cell::RefCell;
use std::rc::Rc;

/// The refusal of a filter on a part of a host without a source table that no probe measured.
pub(super) fn refuse_sourceless_host_filter() -> Result<(), Signal> {
    unsupported("TestFilter on a part of a page without a source table, on a shape no probe measured")
}

impl Session {
    /// The test's filter read the rows of part `st` of `host`, which has no source table, again after the part's own Update.
    /// Measured (corpus PR 2587, NoSrcHostPartFilter.al, "LT NSPF Test"/EditHost_FilterTwiceAroundSecondAction_PartShowsFilteredRow):
    /// a top-level Card the test opened with OpenEdit (not switched there from OpenView), its one part an unlinked ListPart over a temporary table, the Update
    /// asked from a host action (never one that saves), the test's filter one value on a stored Code field, or
    /// cleared, no test write on the part and no call on it but First, Next, a value read and the filter's,
    /// the test having looked with First at an earlier filter, the host never asking an Update, neither page with a page trigger, a control trigger but an action's, an extension, a subscriber, a property
    /// but `SourceTableTemporary` or a control property but `ApplicationArea` (an action's `Caption` too), and the part's
    /// table with no trigger, extension or subscriber. Not
    /// OpenView: there BC's Next on the one filtered row moves
    /// (ViewHost_KeyWithoutActionBefore_RefillShowsPrimaryKeyOrder), the runner's does not (al-runner issue 11310).
    pub(super) fn sourceless_host_filter(&mut self, host: &St, st: &St) -> Result<(), Signal> {
        if self.sourceless_host_filter_measured(host, st)? {
            assume(Assumption::SourcelessHostPartFilter);
            let mut s = st.borrow_mut();
            s.sourceless_filter_served = true;
            // The cells look at the new rows from a fresh Next.
            s.next_answered_no = false;
            return Ok(());
        }
        refuse_sourceless_host_filter()
    }

    /// Call `call` of the test on part `st` after the gate served its filter. Measured (the cells' `Look` and `TryStep`):
    /// First, then a value read and Next until it answers No, and a key or order once the filter is cleared.
    pub(super) fn refuse_after_sourceless_host_filter(&self, st: &St, call: TestCall) -> Result<(), Signal> {
        let measured = match call {
            TestCall::Read => first_since_filter(st),
            TestCall::Page(m) | TestCall::Other(m) => match m {
                PageMethod::First | PageMethod::Filter => true,
                PageMethod::Next => first_since_filter(st) && !st.borrow().next_answered_no,
                PageMethod::SetCurrentKey | PageMethod::Ascending => self.page_rec(st).borrow().filters.is_empty(),
                m => Session::filter_read(m) || (Session::call_reads_row(call) && first_since_filter(st)),
            },
            TestCall::Write(_) => false,
        };
        if measured {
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
        // Any number of rows, in the part and passing the filter: every count the probes measured (0, 1, 2 and 5 matches, a
        // cleared filter over 0, 1, 2 and 5 rows) gives the same rule (corpus PR 2656, NoSrcHostPartFilterRows.al).
        if !filtered || !self.table_runs_no_trigger(table.object as usize) {
            return Ok(false);
        }
        // A value filter over a part without a row is measured by no cell.
        if rec.borrow().filters.is_empty() {
            return Ok(true);
        }
        let all = Rc::new(RefCell::new(rec.borrow().clone()));
        all.borrow_mut().filters.clear();
        let used = self.ret_used;
        let rows = self.view_rows(&all, 1);
        self.ret_used = used;
        Ok(!rows?.is_empty())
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
        host.borrow().test_open_edit()
            && !host.borrow().mode_switched_since_open
            && page_type(host) == Some(ir::PageType::Card)
            && parts == 1
            && !self.part_linked(st)
            && page_type(st) == Some(ir::PageType::Other("listpart".into()))
            && st.borrow().left_view_asked_by == HostStep::Action
            && !st.borrow().saving_update_asked
            // No cell's host asks an Update of its own.
            && host.borrow().updates_asked == 0
            && self.page_declares_within(host, &[], &[])
            && self.page_declares_within(st, &[], &["sourcetabletemporary"])
            && quiet(host)
            && quiet(st)
    }
}

/// Whether the test called First on part `st` after its last SetFilter there.
fn first_since_filter(st: &St) -> bool {
    st.borrow()
        .test_calls
        .iter()
        .rev()
        .take_while(|call| !matches!(call, TestCall::Page(PageMethod::SetFilter)))
        .any(|call| *call == TestCall::Page(PageMethod::First))
}

/// What the test did on part `st` before the running SetFilter: an earlier filter it looked at with First, no write, and
/// no call but First, Next, a read of a value and the filter's.
fn sourceless_host_test_measured(st: &St) -> bool {
    let s = st.borrow();
    let looked = {
        let mut calls = s.test_calls.iter();
        calls.next_back();
        calls
            .rev()
            .take_while(|call| !matches!(call, TestCall::Page(PageMethod::SetFilter)))
            .any(|call| *call == TestCall::Page(PageMethod::First))
    };
    looked
        && !s.test_calls_overflow
        && s.test_calls.iter().all(|call| {
            Session::call_reads_row(*call)
                || matches!(*call, TestCall::Page(m) | TestCall::Other(m) if Session::filter_read(m)
                    || matches!(m, PageMethod::First | PageMethod::Next | PageMethod::Filter | PageMethod::SetFilter))
        })
}
