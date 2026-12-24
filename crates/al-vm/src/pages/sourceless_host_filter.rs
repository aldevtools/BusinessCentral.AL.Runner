//! A TestPage filter on a part whose host page has no source table (al-runner issue 11239). The gates that compare a filtered
//! part against measured shapes read the host's Rec, which such a host has none of. The one shape corpus PR 2587 measures
//! and the runner gives BC's values on runs the ordinary path, under an assumption; every other one is refused. Entry
//! points: `Session::sourceless_host_filter` (by `measured_reread`) and `refuse_sourceless_host_filter` (by `served`).

use super::part_update_left_view::HostStep;
use super::pinned_shape::{PartStep, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::Rc;

/// The refusal of a filter on a part of a host without a source table that no probe measured.
pub(super) fn refuse_sourceless_host_filter() -> Result<(), Signal> {
    unsupported("TestFilter on a part of a page without a source table, on a shape no probe measured")
}

impl Session {
    /// The test's filter read the rows of part `st` of `host`, which has no source table, again after the part's own Update.
    /// Measured (corpus PR 2587, NoSrcHostPartFilter.al:166 "LT NSPF Test"/EditHost_FilterTwiceAroundSecondAction_PartShowsFilteredRow,
    /// :218 the key, :272 the order; corpus PR 2656, NoSrcHostPartFilterRows.al, the row counts):
    /// a top-level Card the test opened with OpenEdit (not switched there from OpenView), its one part an unlinked ListPart over a temporary table, the Update
    /// asked from a host action (never one that saves), the test's filter one value on a stored Code field, or
    /// cleared, the calls on the host and the part those of the cells (`measured_calls`), the host never asking an Update,
    /// neither page with a page trigger, a control trigger but an action's, an extension, a subscriber, a property
    /// but `SourceTableTemporary`, a control of the part bound to anything but a field, or a control property but
    /// `ApplicationArea` (an action's `Caption` too), and the part's
    /// table with no trigger, extension or subscriber. Not
    /// OpenView: there BC's Next on the one filtered row moves
    /// (ViewHost_KeyWithoutActionBefore_RefillShowsPrimaryKeyOrder), the runner's does not (al-runner issue 11310).
    pub(super) fn sourceless_host_filter(&mut self, host: &St, st: &St) -> Result<(), Signal> {
        if self.sourceless_host_filter_measured(host, st)? {
            assume(Assumption::SourcelessHostPartFilter);
            // The key and order cells run on the cleared filter over the two rows of the first refill.
            let rec = self.page_rec(st);
            let cleared = rec
                .borrow()
                .filters
                .is_empty()
                .then(|| Rc::new(RefCell::new(rec.borrow().clone())));
            let two_rows = match cleared {
                None => false,
                Some(all) => {
                    let used = self.ret_used;
                    let rows = self.view_rows(&all, 3);
                    self.ret_used = used;
                    rows?.len() == 2
                }
            };
            host.borrow_mut().sourceless_filter_served = Some(two_rows);
            // The cells look at the new rows from a fresh Next.
            st.borrow_mut().next_answered_no = false;
            return Ok(());
        }
        refuse_sourceless_host_filter()
    }

    /// Call `call` of the test after the gate served a filter, on the host (`st` is the root) or on its part. The cells
    /// only Close the host then; on the part they look (`measured_calls`) and read a value once First ran.
    pub(super) fn refuse_after_sourceless_host_filter(
        &self,
        st: &St,
        call: TestCall,
        control: Option<&ControlTarget>,
        two_rows: bool,
    ) -> Result<(), Signal> {
        let measured = if Self::tree_root(st).1.is_none() {
            call == TestCall::Page(PageMethod::Close)
        } else {
            let read = Session::call_reads_row(call);
            match unfailed_steps(st) {
                // The cells read one column: a Code field outside the primary key, shown after a move.
                Some(steps) if read => {
                    matches!(steps.last(), Some(PartStep::Own(TestCall::Page(m)) | PartStep::OwnNo(TestCall::Page(m))) if matches!(m, PageMethod::First | PageMethod::Next))
                        && self.reads_measured_column(st, control)?
                }
                // No cell reads the filter back.
                _ if matches!(call, TestCall::Other(PageMethod::GetFilter | PageMethod::CurrentKey)) => false,
                _ if call == TestCall::Page(PageMethod::Filter) => true,
                Some(steps) => match measured_calls(&steps) {
                    Some(None) => true,
                    Some(Some(Ordered::Running)) => two_rows,
                    // The cells' key is one Code field outside the primary key; their order is the primary key descending.
                    Some(Some(Ordered::By(by))) => {
                        let rec = self.page_rec(st);
                        let table = self.table(&rec)?;
                        let r = rec.borrow();
                        two_rows
                            && match by {
                                PageMethod::SetCurrentKey => {
                                    r.ascending && matches!(table.keys[r.key][..], [f] if measured_column(&table, f))
                                }
                                _ => r.key == 0 && !r.ascending,
                            }
                    }
                    None => false,
                },
                None => false,
            }
        };
        if measured {
            return Ok(());
        }
        refuse_sourceless_host_filter()
    }

    /// Whether `control` of part `st` shows the column the cells read: the part's only control of a `measured_column`.
    fn reads_measured_column(&self, st: &St, control: Option<&ControlTarget>) -> Result<bool, Signal> {
        let Some(ControlTarget::Control(read)) = control else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let engine = self.engine();
        let mut columns = page_of(&engine, st)
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| matches!(c.binding, ir::Binding::Field(f) if measured_column(&table, f)));
        Ok(columns.next().is_some_and(|(i, _)| i == *read) && columns.next().is_none())
    }

    fn sourceless_host_filter_measured(&mut self, host: &St, st: &St) -> Result<bool, Signal> {
        // The running SetFilter ends the measured calls before it.
        let calls_measured = unfailed_steps(st).is_some_and(|steps| {
            matches!(measured_calls(&steps), Some(None))
                && steps.iter().filter(|c| **c == SET_FILTER).count() == 2
                && steps.last() == Some(&SET_FILTER)
        });
        if !self.sourceless_host_pages_measured(host, st) || !calls_measured {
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
                        && measured_column(&table, f.field)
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
            && page_of(&engine, st).controls.iter().all(|c| {
                c.kind != ir::ControlKind::Field || matches!(c.binding, ir::Binding::Field(_))
            })
    }
}

const ACTION: PartStep = PartStep::Host(TestCall::Other(PageMethod::Invoke));
const SET_FILTER: PartStep = PartStep::Own(TestCall::Other(PageMethod::SetFilter));

/// The call of a key or order in the cells' second look: it is the running call, or it ran.
#[derive(Clone, Copy)]
enum Ordered {
    Running,
    By(PageMethod),
}

/// A column as the cells filter, sort and read it: a stored Code field outside the primary key.
fn measured_column(table: &TableDef, f: usize) -> bool {
    table.fields[f].stored && matches!(table.fields[f].ty, RtType::Code(_)) && !table.keys[0].contains(&f)
}

/// The part's steps (`part_steps`), `None` too once a call raised an error: no cell makes one.
fn unfailed_steps(st: &St) -> Option<Vec<PartStep>> {
    let failed = Session::tree_root(st).0.borrow().tree_calls.iter().any(|c| c.failed);
    let mut steps = (!failed).then(|| Session::part_steps(st)).flatten()?;
    // `AssertEquals` reads the value as `Value()` does, which `part_steps` leaves out.
    steps.retain(|s| *s != PartStep::Own(TestCall::Other(PageMethod::AssertEquals)));
    Some(steps)
}

/// Whether `steps` (the test's calls since the open, the running one last, value reads left out) are a start of the cells'
/// calls: an action, a filter, First (which found a row) and Next until No, the second action, a filter, then an optional
/// SetCurrentKey or Ascending, then First and at most one Next. Without one, First, then any Next up to the No. `Some(key)` names that key or order call when there is one.
fn measured_calls(steps: &[PartStep]) -> Option<Option<Ordered>> {
    use PageMethod as M;
    use PartStep::{Own, OwnNo};
    let mut rest = steps.iter().copied().peekable();
    let mut order = None;
    for round in 0..2 {
        for want in [ACTION, SET_FILTER] {
            match rest.next() {
                None => return Some(order),
                Some(c) if c == want => {}
                Some(_) => return None,
            }
        }
        if round == 1 {
            if let Some(Own(TestCall::Other(m @ (M::SetCurrentKey | M::Ascending)))) = rest.peek().copied() {
                rest.next();
                order = Some(if rest.peek().is_none() {
                    Ordered::Running
                } else {
                    Ordered::By(m)
                });
            }
        }
        match rest.next() {
            None => return Some(order),
            Some(Own(TestCall::Page(M::First))) => {}
            // Only the second filter is measured to leave no row.
            Some(OwnNo(TestCall::Page(M::First))) if round == 1 => {}
            Some(_) => return None,
        }
        let next = Own(TestCall::Page(M::Next));
        if order.is_some() {
            rest.next_if_eq(&next);
        } else {
            while rest.next_if_eq(&next).is_some() {}
            rest.next_if_eq(&OwnNo(TestCall::Page(M::Next)));
        }
    }
    rest.next().is_none().then_some(order)
}
