//! A TestPage filter on a part whose host page has no source table (al-runner issue 11239). The gates that compare a filtered
//! part against measured shapes read the host's Rec, which such a host has none of. The one shape corpus PRs 2587, 2656, 2726 and 2851 measure
//! and the runner gives BC's values on runs the ordinary path, under an assumption; every other one is refused. Entry
//! points: `sourceless_filter_on_empty_part` (by `served`), `refilled_after_empty_look` (the SetFilter after it),
//! `sourceless_key_right_after_action`, `Session::sourceless_host_filter` (by `measured_reread`) and `refuse_sourceless_host_filter` (by `served`); `refuse_after_sourceless_host_filter` (by `refuse_after_pinned_end`); `sourceless_view_blank_line`
//! (by a part's Next; al-runner issue 11310).

use super::part_update_left_view::HostStep;
use super::pinned_shape::TestCall;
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
    /// :218 the key, :272 the order; corpus PRs 2656 and 2726, NoSrcHostPartFilterRows.al, the row counts):
    /// a top-level Card the test opened with OpenEdit or OpenView (the mode not switched since), its one part an unlinked ListPart over a temporary table, the Update
    /// asked from a host action (never one that saves), the test's filter one value on a stored Code field, or
    /// cleared, the calls on the host and the part those of the cells (`ProbeCalls`), the host never asking an Update,
    /// neither page with a page trigger, a control trigger but an action's, an extension, a subscriber, a property
    /// but `SourceTableTemporary`, a control of the part bound to anything but a field, or a control property but
    /// `ApplicationArea` (an action's `Caption` too), and the part's
    /// table with no trigger, extension or subscriber. On
    /// OpenView the walk past the rows also shows a blank line (`sourceless_view_blank_line`).
    pub(super) fn sourceless_host_filter(&mut self, host: &St, st: &St) -> Result<(), Signal> {
        if self.sourceless_host_filter_measured(host, st)? {
            assume(Assumption::SourcelessHostPartFilter);
            host.borrow_mut().sourceless_filter_served = true;
            // The cells look at the new rows from a fresh Next.
            st.borrow_mut().next_answered_no = false;
            return Ok(());
        }
        refuse_sourceless_host_filter()
    }

    /// Call `call` of the test after the gate served a filter, on the host (`st` is the root) or on its part. The cells
    /// only Close the host then, or run the refill after a filter on the empty part; on the part they go on as `ProbeCalls` says and read a value once First ran.
    pub(super) fn refuse_after_sourceless_host_filter(
        &self,
        st: &St,
        call: TestCall,
        control: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        let (root, part) = Self::tree_root(st);
        let calls = root.borrow().probe_calls;
        let measured = if part.is_none() {
            call == TestCall::Page(PageMethod::Close)
                || (calls == ProbeCalls::UnfilledLooked && call == TestCall::Other(PageMethod::Invoke))
        } else if Session::call_reads_row(call) {
            // The cells read one column: a Code field outside the primary key, shown after a move.
            matches!(
                calls,
                ProbeCalls::UnfilledFirst
                    | ProbeCalls::UnfilledLooked
                    | ProbeCalls::Found(Round::Second)
                    | ProbeCalls::Looking(Round::Second)
                    | ProbeCalls::Empty
                    | ProbeCalls::Looked(Round::Second)
            ) && matches!(control, Some(ControlTarget::Control(read))
                if matches!(page_of(&self.engine(), st).controls[*read].binding,
                    ir::Binding::Field(f) if Some(f) == self.shown_column(st)))
        } else if matches!(call, TestCall::Other(PageMethod::GetFilter | PageMethod::CurrentKey)) {
            // No cell reads the filter back.
            false
        } else {
            // The running call has no answer yet: it goes on if either answer does.
            let next = match calls.after(true, call, false) {
                ProbeCalls::Broken => calls.after(true, call, true),
                next => next,
            };
            match (calls, next) {
                (_, ProbeCalls::Broken) => false,
                // A key or order: the cells set it on the cleared filter.
                (_, ProbeCalls::Ordered(_)) => self.page_rec(st).borrow().filters.is_empty(),
                // The cells' key is one Code field outside the primary key; their order is the primary key descending.
                (ProbeCalls::Ordered(by), _) if call != TestCall::Page(PageMethod::Filter) => {
                    let shown = self.shown_column(st);
                    let rec = self.page_rec(st);
                    let table = self.table(&rec)?;
                    let r = rec.borrow();
                    match by {
                        PageMethod::SetCurrentKey => {
                            r.ascending && matches!(table.keys[r.key][..], [f] if Some(f) == shown)
                        }
                        _ => r.key == 0 && !r.ascending,
                    }
                }
                _ => true,
            }
        };
        if measured {
            return Ok(());
        }
        refuse_sourceless_host_filter()
    }

    /// Next found no row past the one part `st` stands on. A part of an OpenView host without a source table carries the
    /// blank line past its rows, filtered or not (corpus PR 2776, NoSrcHostPartViewBlankLine.al "PAG VBL Tests"/
    /// NoFilter_Walk_BlankLineAfterBothRows, ValueFilter_NextWithoutFirst_BlankLineThenNo, StoredPart_ValueFilter_BlankLineAfterRow, StoredPart_NoFilter_PreviousFromBlankLine_ShowsLastRow,
    /// RangedRefill_NoTestFilter_BlankLineAfterFilteredRow;
    /// corpus PRs 2587, 2656 and 2726, the View
    /// cells). Previous, First, Last and GoToKey from the line are BC's too (the FromBlankLine cells).
    /// Answers whether it is that shape; no trigger on the part's table and a repeater, which no cell varies.
    pub(super) fn sourceless_view_blank_line(&mut self, st: &St) -> bool {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return false;
        };
        if !host.borrow().test_open_view()
            || self.has_source(&host)
            || !self.sourceless_host_pages_measured(&host, st)
            || self.shown_column(st).is_none()
            || !self.typed_filters_still_on_rec(st)
        {
            return false;
        }
        let repeater = self.has_repeater(st);
        let rec = self.page_rec(st);
        let Ok(table) = self.table(&rec) else {
            return false;
        };
        if !repeater || !self.table_runs_no_trigger(table.object as usize) {
            return false;
        }
        assume(Assumption::SourcelessHostPartFilter);
        true
    }

    /// Whether every filter the test typed on part `st` is still on its Rec. After the part's code reset it, BC still
    /// walks the filtered rows and the runner walks all of them (PR 2776 ValueFilter_BuildQuiet_FilterStillApplies; al-runner issue 11805).
    fn typed_filters_still_on_rec(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let s = st.borrow();
        s.test_filters
            .iter()
            .all(|t| s.test_typed_filter(&rec, t.field).is_some())
    }

    /// Whether the test writes on the blank line of part `st` on an OpenView host without a source table. BC inserts the
    /// row and shows it under the filter; the runner does not (PR 2776 ValueFilter_SetValueOnBlankLine_RowShowsUnderFilter; al-runner issue 11830).
    pub(super) fn writes_sourceless_view_blank_line(&self, st: &St, call: Option<TestCall>) -> bool {
        matches!(call, Some(TestCall::Write(_)))
            && st.borrow().cursor == Cursor::NewLine
            && st
                .borrow()
                .host
                .as_ref()
                .and_then(|(h, _)| h.upgrade())
                .is_some_and(|host| {
                    host.borrow().test_open_view() && !host.borrow().mode_switched_since_open && !self.has_source(&host)
                })
    }

    /// The quiet temporary part with one shown column the cells filter and sort.
    fn sourceless_part_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let temporary = rec.borrow().temporary;
        Ok(temporary && self.shown_column(st).is_some() && self.table_runs_no_trigger(table.object as usize))
    }

    /// The test's filter on a part that has no row yet, its first call on an OpenView host without a source table: BC
    /// finds no row, and the filter after the refill finds its row (corpus PR 2587, NoSrcHostPartFilter.al
    /// "LT NSPF Test"/ViewHost_FilterWithoutActionBefore_PartEmptyUntilRefill, NoSrcHostPartFilter.al:383). Answers whether it is that shape.
    pub(super) fn sourceless_filter_on_empty_part(&mut self, host: &St, st: &St) -> Result<bool, Signal> {
        let shown = self.shown_column(st);
        let typed = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            matches!(r.filters.as_slice(), [f] if f.group == 0 && Some(f.field) == shown && one_value(&f.expr))
        };
        // At `Start` no action ran, so the temporary part of these quiet pages has no row.
        if !typed
            || host.borrow().probe_calls != ProbeCalls::Start
            || !self.sourceless_host_pages_shape(host, st)
            || !self.has_repeater(st)
            || !self.sourceless_part_measured(st)?
        {
            return Ok(false);
        }
        assume(Assumption::SourcelessHostPartFilter);
        let mut h = host.borrow_mut();
        h.probe_calls = ProbeCalls::Unfilling;
        h.sourceless_filter_served = true;
        Ok(true)
    }

    /// The host of part `st` when the running SetFilter follows the refill after the look at the empty part. The view it
    /// left held no row, so no refresh waits and `measured_reread` is not reached (NoSrcHostPartFilter.al:383).
    pub(super) fn refilled_after_empty_look(st: &St) -> Option<St> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade())?;
        let refilled = host.borrow().probe_calls == ProbeCalls::Refilled;
        refilled.then_some(host)
    }

    /// SetCurrentKey as the first part call after the second action, on a part whose view its refill left: BC sorts the
    /// refilled rows (corpus PR 2587, NoSrcHostPartFilter.al:438 "LT NSPF Test"/EditHost_KeyRightAfterSecondAction_PartSortsByComponent).
    /// The calls after it go on as after a served filter. Answers whether it is that shape.
    pub(super) fn sourceless_key_right_after_action(
        &mut self,
        st: &St,
        m: PageMethod,
        args: &[Value],
    ) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        if m != PageMethod::SetCurrentKey
            || host.borrow().host.is_some()
            || self.has_source(&host)
            || !host.borrow().test_open_edit()
            || host.borrow().probe_calls != ProbeCalls::Acted(Round::Second)
            || !self.sourceless_host_pages_measured(&host, st)
            || !self.has_repeater(st)
            || !self.sourceless_part_measured(st)?
        {
            return Ok(false);
        }
        // The cells name the shown column alone, and its key has no other field.
        let shown = self.shown_column(st);
        if !matches!(args, [Value::Integer(p)] if Some(*p as usize) == shown) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let reset = {
            let r = rec.borrow();
            r.filters.is_empty()
                && r.key == 0
                && r.ascending
                && r.adhoc.is_none()
                && r.field_descending == 0
                && !r.marked_only
        };
        // Both cells of the key have rows: a refill that left none is not measured.
        let table = self.table(&rec)?;
        let wanted: Vec<usize> = shown.into_iter().collect();
        let own_key = self
            .first_key_starting_with(table.object, &table.keys, &wanted)
            .is_some_and(|k| table.keys[k][..] == wanted[..]);
        let reset = reset && own_key;
        let used = self.ret_used;
        let rows = self.view_rows(&rec, 1);
        self.ret_used = used;
        let reset = reset && !rows?.is_empty();
        if reset {
            assume(Assumption::SourcelessHostPartFilter);
            host.borrow_mut().sourceless_filter_served = true;
        }
        Ok(reset)
    }

    /// The column the cells filter, sort and read: the part's one field control, on a stored Code field outside the
    /// primary key (NoSrcHostPartFilter.al:166).
    fn shown_column(&self, st: &St) -> Option<usize> {
        let rec = self.page_rec(st);
        let table = self.table(&rec).ok()?;
        let engine = self.engine();
        let mut fields = page_of(&engine, st)
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Field);
        match (fields.next().map(|c| &c.binding), fields.next()) {
            (Some(&ir::Binding::Field(f)), None) if measured_column(&table, f) => Some(f),
            _ => None,
        }
    }

    /// The first round of the cells: the action refilled part `st` and asked its Update, and the test filtered the shown
    /// column to one value (NoSrcHostPartFilter.al:166).
    pub(super) fn filtered_the_shown_column(&self, st: &St) -> bool {
        let shown = self.shown_column(st);
        let s = st.borrow();
        s.updates_asked > 0
            && matches!(s.test_filters.as_slice(),
                [t] if Some(t.field) == shown && one_value(&t.expr))
    }

    fn sourceless_host_filter_measured(&mut self, host: &St, st: &St) -> Result<bool, Signal> {
        // The probes' calls up to the running SetFilter: an action, a filter and a look, a second action.
        let calls_measured = matches!(
            host.borrow().probe_calls,
            ProbeCalls::Acted(Round::Second) | ProbeCalls::Refilled
        );
        if !self.sourceless_host_pages_measured(host, st) || !calls_measured {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let shown = self.shown_column(st);
        // The running call names that column, to set or to clear it.
        if shown.is_none() || st.borrow().test_filter_named != shown {
            return Ok(false);
        }
        let filtered = {
            let r = rec.borrow();
            r.temporary
                && r.key == 0
                && r.ascending
                && r.adhoc.is_none()
                && r.field_descending == 0
                && !r.marked_only
                && r.filters.len() <= 1
                // A clear takes the test's filter off: one that cleared another column leaves it.
                && st.borrow().test_filters.len() == r.filters.len()
                // The filter is the one the test typed, on a stored Code field, not one the part's code wrote.
                && r.filters.iter().all(|f| {
                    f.group == 0
                        && one_value(&f.expr)
                        && st.borrow().test_typed_filter(&r, f.field).is_some()
                        && Some(f.field) == shown
                })
        };
        // Any number of rows, in the part and passing the filter: every count the probes measured (0, 1, 2 and 5 matches, a
        // cleared filter over 0, 1, 2 and 5 rows) gives the same rule (corpus PR 2656, NoSrcHostPartFilterRows.al), a key or order on it too (corpus PR 2726, the same file).
        if !filtered || !self.table_runs_no_trigger(table.object as usize) {
            return Ok(false);
        }
        // A value filter over a part without a row is measured by no cell.
        if rec.borrow().filters.is_empty() {
            // The cell with the empty part filters to a value there, it clears none.
            return Ok(host.borrow().probe_calls != ProbeCalls::Refilled);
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
        st.borrow().left_view_asked_by == HostStep::Action
            && !st.borrow().saving_update_asked
            // No cell's host asks an Update of its own.
            && host.borrow().updates_asked == 0
            && self.sourceless_host_pages_shape(host, st)
    }

    /// The two pages of the measured shape, whatever the calls since the open.
    fn sourceless_host_pages_shape(&mut self, host: &St, st: &St) -> bool {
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
        (host.borrow().test_open_edit() || host.borrow().test_open_view())
            && !host.borrow().mode_switched_since_open
            && page_type(host) == Some(ir::PageType::Card)
            && parts == 1
            && !self.part_linked(st)
            && page_type(st) == Some(ir::PageType::Other("listpart".into()))
            && self.page_declares_within(host, &[], &[])
            && self.page_declares_within(st, &[], &["sourcetabletemporary"])
            && quiet(host)
            && page_of(&engine, host)
                .controls
                .iter()
                .all(|c| c.kind != ir::ControlKind::Field)
            && quiet(st)
            && page_of(&engine, st)
                .controls
                .iter()
                .all(|c| c.kind != ir::ControlKind::Field || matches!(c.binding, ir::Binding::Field(_)))
    }
}

/// A column as the cells filter, sort and read it: a stored Code field outside the primary key.
fn measured_column(table: &TableDef, f: usize) -> bool {
    table.fields[f].stored && matches!(table.fields[f].ty, RtType::Code(_)) && !table.keys[0].contains(&f)
}

/// One value the cells filter to: not blank, which no cell filters on.
fn one_value(expr: &FilterExpr) -> bool {
    matches!(expr, FilterExpr::Eq(v) if !matches!(v, Value::Code(t) | Value::Text(t) if t.is_empty()))
}

/// Which of the probes' two looks at the part the calls are in.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Round {
    First,
    Second,
}

/// How far the test's calls since the host opened follow the probes' (`PageState::probe_calls` of the top page): an
/// action, a filter, First and Next until No, a second action, a filter, an optional SetCurrentKey or Ascending, then First
/// and Next until No. Its own record, not `tree_calls`, which stops at a fixed number of calls.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum ProbeCalls {
    #[default]
    Start,
    /// The running call filters a part that has no row yet (`sourceless_filter_on_empty_part`). The cell then makes one
    /// First and one Next, which answer No, one action and a SetFilter, and goes on as the second look does.
    Unfilling,
    Unfilled,
    UnfilledFirst,
    UnfilledLooked,
    /// The action after that look: the running SetFilter is gated as the second one of the other cells.
    Refilled,
    Acted(Round),
    Filtered(Round),
    Ordered(PageMethod),
    /// First found a row.
    Found(Round),
    /// A Next since found one, and every one after it did.
    Looking(Round),
    /// The second look's First answered No: one Next, which answers No, ends it.
    Empty,
    /// The look ended: Next answered No.
    Looked(Round),
    Broken,
}

impl ProbeCalls {
    /// The state after the test's `call`, on a part or on the host, which answered No when `no`.
    pub(super) fn after(self, on_part: bool, call: TestCall, no: bool) -> Self {
        use PageMethod as M;
        use ProbeCalls::*;
        // A value read and `P.Part.Filter`, which only hands the filter out, are no step.
        if on_part && (Session::call_reads_row(call) || call == TestCall::Page(M::Filter)) {
            return self;
        }
        match (self, on_part, call) {
            // The open itself.
            (Start, false, TestCall::Page(M::OpenEdit | M::OpenView)) => Start,
            (Start, false, TestCall::Other(M::Invoke)) => Acted(Round::First),
            (Unfilling, true, TestCall::Other(M::SetFilter)) => Unfilled,
            (Unfilled, true, TestCall::Page(M::First)) if no => UnfilledFirst,
            (UnfilledFirst, true, TestCall::Page(M::Next)) if no => UnfilledLooked,
            (UnfilledLooked, false, TestCall::Other(M::Invoke)) => Refilled,
            (Refilled, true, TestCall::Other(M::SetFilter)) => Filtered(Round::Second),
            // Wherever the first look ended, First alone too (NoSrcHostPartRefillGaps.al:191, :219, :249).
            (Found(Round::First) | Looking(Round::First) | Looked(Round::First), false, TestCall::Other(M::Invoke)) => {
                Acted(Round::Second)
            }
            (Acted(round), true, TestCall::Other(M::SetFilter)) => Filtered(round),
            (Filtered(Round::Second), true, TestCall::Other(by @ (M::SetCurrentKey | M::Ascending))) => Ordered(by),
            (Acted(Round::Second), true, TestCall::Other(M::SetCurrentKey)) => Ordered(M::SetCurrentKey),
            (Filtered(Round::Second) | Ordered(_), true, TestCall::Page(M::First)) if no => Empty,
            (Empty, true, TestCall::Page(M::Next)) if no => Looked(Round::Second),
            (Filtered(round), true, TestCall::Page(M::First)) if !no => Found(round),
            (Ordered(_), true, TestCall::Page(M::First)) => Found(Round::Second),
            (Found(round), true, TestCall::Page(M::Next)) if no => Looked(round),
            (Found(round), true, TestCall::Page(M::Next)) => Looking(round),
            (Looking(round), true, TestCall::Page(M::Next)) if no => Looked(round),
            (Looking(round), true, TestCall::Page(M::Next)) => Looking(round),
            _ => Broken,
        }
    }
}
