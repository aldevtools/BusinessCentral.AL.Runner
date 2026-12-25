//! A part whose own `CurrPage.Update` was asked while its view no longer started with the rows the client holds (al-runner
//! issue 8328: a host control's OnValidate calls a part procedure that copies filters onto the part's Rec and runs
//! `CurrPage.Update(false)`; on a host opened for edit no host step carries the refresh out, so the part kept answering from
//! the held rows). Which rows the part shows then is not pinned, so every test call that reads or writes a row of the part is
//! refused until the refresh runs.
//!
//! The answer is decided once, when the Update is asked (`note_part_update_left_view`, by `ask_update_refresh`), and kept in
//! `RefreshRequest::update_left_view` (`state/refresh.rs`) with the keys of the held rows; rows the test stores after that keep
//! the answer from the held rows, as before, and so does a step that read rows other than the held ones again (a host action,
//! the test's own `Filter.SetFilter`). A step that read rows with the held keys again is refused like the held rows, except
//! after the test's own filter in the measured cells (below). It cannot tell who changed the rows before the Update was asked:
//! rows the test stored then refuse too.
//!
//! A pending refresh whose view still starts with the held rows keeps the answer from the held rows, as before: the corpus cases
//! that reach it pass with it (corpus:"PG R6889 RS Probe"/PG6889RS_Step1_HostCallsPartSetEditable and the Step2* and
//! Step3 cases: the host's OnAfterGetCurrRecord calls `CurrPage.Lines.Page.SetEditable(true)`, whose `CurrPage.Update(false)`
//! still waits when the test calls `First()` on the part; corpus:"LT SC Lookup Global Rec Tests"/TW_LookupOnValidateUpdatesThePart
//! TW_LookupOnValidateUpdatesThePart). A part that serves its rows through OnFindRecord or OnNextRecord is not compared: its
//! rows are not the view of its Rec.
//!
//! A step that read the rows again keeps main's answer only when the rows it read differ from the held ones. The test's own
//! `Filter.SetFilter` can read rows with the keys of the held rows (al-runner issue 8537: the host's OnAfterGetCurrRecord makes a
//! ListPart on a temporary table delete and insert its rows, each step ending with the part's `CurrPage.Update(false)`, and the
//! test filters the part to one day before and after). In the cells the probe measured (`part_refill_pins.rs`), the calls a cell
//! made after that filter answer from the rows it read, as main does
//! (pages/parts/PartRefillTestFilter.al, corpus PR 1474, pinned; its two-field key cell
//! PartRefill_TypedKeyTriggerPartActionThenFilterFirst_FindsRefilledRow is in corpus PR 1475, merged; the styled part of al-runner
//! issue 8704 in corpus PR 1534, pinned): `TestFilterReread` admits
//! each in turn (`measured_step_after_test_filter`), until a test call on another page. Every other call keeps the refusal.
//!
//! A part whose own `CurrPage.Update` was asked while its view no longer started with the rows the
//! client holds (al-runner issue 8328): decided once at the ask and kept in
//! `RefreshRequest::update_left_view` (`state/refresh.rs`); while that refresh waits every test call
//! that reads or writes a row of the part (field reads, SetValue, actions, New, the moves, GoToKey,
//! GoToRecord, Find*Field, TestPart Editable, and a control's Caption, Visible, Editable or Enabled
//! when the property it reads is an expression: `reads_no_row`) is refused, which rows BC shows is
//! not pinned; a part with OnFindRecord or OnNextRecord is not compared. After the test's own
//! `Filter.SetFilter` read the part's rows again (al-runner issue 8537), the calls a probe cell made
//! take main's answer, one `TestFilterReread` step at a
//! time (`PageState::left_view_test_filter`, set by `filter.rs` `filter_changed` in the cells of
//! `part_refill_pins.rs`, ended by a test call on another page through `Session::test_filter_steps`
//! in `dirty_step.rs`). Entry points: `note_part_update_left_view` (by `ask_update_refresh`),
//! `refuse_row_access_on_part_left_by_its_view` (by `first_part_access`, which every test call on a
//! part passes), `note_part_rows_read_by_test_filter`, `end_test_filter_steps_elsewhere`.

use super::part_kept_view_pins::PartCells;
use super::part_refill_pins::{Cell, MeasuredWrite};
use super::pinned_shape::{PartStep, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// The host step that ran when the part's own `CurrPage.Update` left its view (`PageState::left_view_asked_by`): what the
/// Card cells read (`part_refill_pins.rs` `AskedBy`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum HostStep {
    /// An action of the host ran (`PageState::in_action`).
    Action,
    /// The test's `GoToRecord` on the host.
    GoToRecord,
    /// The test's `SetValue` on the host control at this index of the host's control list.
    SetValue(usize),
    /// Any other step, or none the calls tell.
    #[default]
    Other,
}

/// The calls the test made on a part since its own `Filter.SetFilter` read the part's rows again while the refresh of
/// `update_left_view` waits (`PageState::left_view_test_filter`). Each step admits only the calls its cell made after it.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum TestFilterReread {
    /// No such filter, or a call ended the steps.
    #[default]
    Off,
    /// The steps on the part of `cell`, matched once, when the test's filter read the rows again (`measured_reread`).
    On { cell: &'static Cell, step: Step },
}

/// The test calls made since the test's filter read the part's rows again.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Step {
    /// The test's filter read the rows again.
    Filtered,
    /// Then `First()`.
    First,
    /// Then `Next()` after that `First()`.
    Next,
    /// Then `Previous()` after that `Next()`.
    Previous,
    /// Then `Last()`.
    Last,
}

/// Whether part's Rec stands on the row it held when its own `CurrPage.Update` left its view (`PageState::left_view_row_held`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum HeldRow {
    /// Since the step the test made a call on the part that was no served read.
    #[default]
    Left,
    /// Since the step the test only read values of the part.
    Held,
    /// And one of those reads was a served `AsInteger()` or `AssertEquals()`: a later `Value()` is measured on OpenView too.
    TypedRead,
}

/// A test `SetValue` on a control of a part (`note_test_write_on_part`), kept until the part closes or opens again: the cells
/// measured the writes the test made before the action (`writes_measured`).
#[derive(Debug, Clone)]
pub(crate) struct TestWrite {
    control: usize,
    value: Value,
    /// The primary key of the part's row the write went to.
    key: Vec<Value>,
}

impl Session {
    /// Notes the test's `SetValue(args)` on control `target` of part `st` (`first_part_access`), for `writes_measured`.
    pub(super) fn note_test_write_on_part(
        &mut self,
        st: &St,
        target: &ControlTarget,
        args: &[Value],
    ) -> Result<(), Signal> {
        let ControlTarget::Control(control) = *target else {
            return Ok(());
        };
        // A part without a source table never reaches the gate (`note_part_update_left_view`).
        if st.borrow().host.is_none() || !self.has_source(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let key = self.table(&rec)?.primary_key(&rec.borrow().fields);
        let value = args.first().cloned().unwrap_or(Value::Null);
        st.borrow_mut().test_writes.push(TestWrite { control, value, key });
        Ok(())
    }

    /// Whether the save of part `st`'s row, which the test renamed by typing into "Line No.", is one the logging cells measure:
    /// it runs at the host's field, whose OnValidate refills the part and deletes every row, so whether BC writes the renamed
    /// row shows nowhere (corpus:"PG PRC Tests"/SetTwice_LogPlainCard_PartWriteFirst_LogsSecondRefill,
    /// corpus:"PG PRC Tests"/SetTwice_LogCard_PartWriteFirst_LogsSecondRefill,
    /// corpus:"PG PRC Tests"/GoToRecord_LogCard_PartWriteFirst_RefillOnI1_LogsKeptView).
    pub(super) fn refill_drops_renamed_row(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let typed_line_no = matches!(st.borrow().test_writes.as_slice(), [w]
            if page_of(&engine, st).controls[w.control].name.eq_ignore_ascii_case("Line No."));
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let Some(host) = host.filter(|_| typed_line_no) else {
            return Ok(false);
        };
        let Some(TestCall::Write(control)) = Self::running_host_call(st) else {
            return Ok(false);
        };
        let at_field = page_of(&engine, &host)
            .controls
            .get(control)
            .is_some_and(|c| c.name.eq_ignore_ascii_case("RequiredQty"));
        let fresh = {
            let kept = &st.borrow().part_kept_view;
            kept.untouched_since_open_but_early_writes() && kept.host_unmoved()
        };
        if !(at_field && fresh && Self::trapped_route(&host)) {
            return Ok(false);
        }
        let idx = host
            .borrow()
            .parts
            .iter()
            .find(|(_, c)| Rc::ptr_eq(c, st))
            .map(|(i, _)| *i);
        Ok(idx.is_some_and(|idx| {
            [PartCells::LogCard, PartCells::LogPlainCard]
                .into_iter()
                .any(|cells| self.part_cell_pages(&host, idx, st, cells))
        }))
    }

    /// The test's writes on part `st` since it opened are those of one test of `cell` (`Cell::writes`): none, or the one
    /// `SetValue` the cell measured, on the single row held when the part's own `CurrPage.Update` was asked. Any other write, on
    /// another row, of another control or value, or a second one, keeps the refusal.
    fn writes_measured(&self, st: &St, cell: &Cell) -> bool {
        let engine = self.engine();
        let s = st.borrow();
        let fits = |m: MeasuredWrite, w: &TestWrite| {
            let held = s
                .refresh
                .update_left_view()
                .is_some_and(|held| matches!(held.as_slice(), [k] if Self::same_key(k, &w.key)));
            let name = &page_of(&engine, st).controls[w.control].name;
            held && match m {
                MeasuredWrite::OutOfTestFilter(control) => {
                    control.eq_ignore_ascii_case(name)
                        && matches!(&w.value, Value::Text(t) | Value::Code(t) if {
                            let t = t.as_str();
                            !t.is_empty()
                                && t.bytes().all(|b| b.is_ascii_uppercase() || b.is_ascii_digit())
                                && matches!(s.test_filters.as_slice(), [f] if f.field == cell.filter_field
                                    && !f.text.eq_ignore_ascii_case(t))
                        })
                }
                MeasuredWrite::True(control) => {
                    control.eq_ignore_ascii_case(name) && matches!(w.value, Value::Boolean(true))
                }
            }
        };
        cell.writes
            .iter()
            .any(|measured| match (measured, s.test_writes.as_slice()) {
                (None, []) => true,
                (Some(m), [w]) => fits(*m, w),
                _ => false,
            })
    }

    /// Sets the refresh request's `update_left_view` of part `st` to the keys of the held rows as its own `CurrPage.Update` is asked: the client holds
    /// rows read from the start of the view, the part reads its rows from that view, and the view now starts with other rows (or
    /// with more rows, when the held rows were the whole view). Notes too the host step that runs then
    /// (`PageState::left_view_asked_by`), which the Card cells read (`part_refill_pins.rs` `AskedBy`).
    pub(super) fn note_part_update_left_view(&mut self, st: &St) -> Result<(), Signal> {
        let in_host_action = {
            let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
            host.is_some_and(|h| h.borrow().running_action.is_some())
        };
        let asked_by = match Self::running_host_call(st) {
            _ if in_host_action => HostStep::Action,
            Some(TestCall::Page(PageMethod::GoToRecord)) => HostStep::GoToRecord,
            Some(TestCall::Write(control)) => HostStep::SetValue(control),
            _ => HostStep::Other,
        };
        let mut s = st.borrow_mut();
        s.refresh.set_update_left_view(None);
        s.left_view_test_filter = TestFilterReread::Off;
        s.left_view_asked_by = asked_by;
        s.left_view_row_held = HeldRow::Left;
        drop(s);
        let (held, short) = {
            let s = st.borrow();
            if s.host.is_none() || !s.open || !s.window.from_start || s.window.is_empty() {
                return Ok(());
            }
            let keys: Vec<Vec<Value>> = s.window.iter().map(|w| w.key.clone()).collect();
            (keys, !s.window.holds_a_load())
        };
        if !self.has_source(st) || self.declares(st, "onfindrecord") || self.declares(st, "onnextrecord") {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let used = self.ret_used;
        let view = self.view_rows(&rec, held.len() + usize::from(short));
        self.ret_used = used;
        let view = view?;
        let same = view.len() == held.len()
            && view
                .iter()
                .zip(&held)
                .all(|(row, key)| Self::same_key(&table.primary_key(row), key));
        if !same {
            st.borrow_mut().left_view_row_held = HeldRow::Held;
            st.borrow_mut().refresh.set_update_left_view(Some(held));
        }
        Ok(())
    }

    /// Refuses test call `m` on part `st` (on its control `target`, `None` for a TestPart call; `field_read`: a Value read)
    /// while the refresh its `update_left_view` Update asked for waits and the client still holds, from the start of the view,
    /// the rows it held then. A step that read other rows again or left them as not read from the start (a host action, the
    /// test's own `Filter.SetFilter`) keeps main's answer. Kept too: the calls `reads_no_row` lists, and after the test's own
    /// filter the calls `measured_step_after_test_filter` admits.
    pub(super) fn refuse_row_access_on_part_left_by_its_view(
        &mut self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
    ) -> Result<(), Signal> {
        if (field_read || matches!(m, PageMethod::AsInteger | PageMethod::AssertEquals))
            && self.read_right_after_host_step(st, m, target)?
        {
            assume(Assumption::PartLeftViewTestFilter);
            return Ok(());
        }
        if !field_read {
            st.borrow_mut().left_view_row_held = HeldRow::Left;
        }
        let waits = {
            let s = st.borrow();
            s.refresh.asked_by_update()
                && s.open
                && s.window.from_start
                && s.refresh.update_left_view().is_some_and(|held| {
                    held.len() == s.window.len()
                        && held.iter().zip(s.window.iter()).all(|(k, w)| Self::same_key(k, &w.key))
                })
        };
        if !waits || self.reads_no_row(st, m, target)? {
            return Ok(());
        }
        let next = self.measured_step_after_test_filter(st, m, target, field_read);
        // The read right after the second filter: the cells typed the same value again, so it found the held row.
        let value_after_filter = m == PageMethod::Value
            && matches!(
                next,
                Some(TestFilterReread::On {
                    step: Step::Filtered,
                    ..
                })
            );
        let measured = !value_after_filter || self.held_row_refiltered(st)?;
        if let Some(next) = next.filter(|_| measured) {
            assume(Assumption::PartLeftViewTestFilter);
            st.borrow_mut().left_view_test_filter = next;
            return Ok(());
        }
        unsupported(format!(
            "{m}() on a part whose view no longer started with the rows it holds when its own CurrPage.Update was asked (which rows it shows then is not pinned)"
        ))
    }

    /// The test's own `Filter.SetFilter` on part `st` read its rows again (`filter.rs` `filter_changed`, `set_filter`) while the
    /// refresh of `update_left_view` waits: the steps of `TestFilterReread` start when `measured_reread` holds, and the session
    /// notes the part (`Session::test_filter_steps`). Any other re-read (`Ascending`, `SetCurrentKey`, a filter outside the
    /// measured shape) ends them.
    pub(super) fn note_part_rows_read_by_test_filter(&mut self, st: &St, set_filter: bool) -> Result<(), Signal> {
        let waits = {
            let s = st.borrow();
            s.open && s.refresh.asked_by_update() && s.refresh.update_left_view().is_some()
        };
        let cell = if set_filter && waits {
            self.measured_reread(st)?
        } else {
            None
        };
        st.borrow_mut().left_view_test_filter = match cell {
            Some(cell) => TestFilterReread::On {
                cell,
                step: Step::Filtered,
            },
            None => TestFilterReread::Off,
        };
        if cell.is_some() {
            self.test_filter_steps = Some(Rc::downgrade(st));
        }
        Ok(())
    }

    /// A test call (`method`, not page code's) on page `st`: when another page holds steps after the test's filter, they end.
    /// No cell made a call on the host or on another page between the filter and the part's calls (a host action could change
    /// the part's rows without `CurrPage.Update`).
    pub(super) fn end_test_filter_steps_elsewhere(&mut self, st: &St, method: PageOp) {
        if method.recv() == PageRecv::Page {
            return;
        }
        let Some(part) = self.test_filter_steps.as_ref().and_then(std::rc::Weak::upgrade) else {
            self.test_filter_steps = None;
            return;
        };
        if !Rc::ptr_eq(&part, st) {
            part.borrow_mut().left_view_test_filter = TestFilterReread::Off;
            self.test_filter_steps = None;
        }
    }

    /// The shape every cell of the probe shared (pages/parts/PartRefillTestFilter.al, merged in corpus PR 1474, the two-field key
    /// part in corpus PR 1475), and the reporter's repro of al-runner issue 8537:
    /// - the host, the part, their tables and every procedure their code calls read as one measured cell (`refill_cell`,
    ///   `part_refill_pins.rs`); the host is a top-level page;
    /// - the part's Rec in the primary key, ascending, not MarkedOnly, with one filter in group 0: the test's (`test_typed_filter`),
    ///   a single value (`Eq`) on the field `refill_cell` names (the part's own `Rec.Reset()` took any other);
    /// - exactly one row in that view: every cell had one there.
    ///
    /// The Card cells of al-runner issue 10256 (pages/parts/PartRefillCardAction.al, corpus PR 1918, pinned) differ in one fact: the
    /// part's own `Refill` ends with `Rec.SetRange` on one value of the host's item after its `Rec.Reset()`, so their view holds
    /// that filter too (`Cell::code_filters`), a single value (`A..A`) in group 0 on another field than the test's, and no other.
    /// Their tests also wrote the held row before the action (`writes_measured`): a code outside the test's filter into Component
    /// No. on the Card (:784, :809), `true` into Selected on the Select Card (:713, :738); every other cell made no write. The
    /// header card of al-runner issue 10407 (pages/parts/PartRefillTrappedRun.al, corpus PR 2008, pinned)
    /// measured both states of that filter: its Propose action leaves `ShowData`'s `SetRange` (:514, :535), its Propose Host Update action none (:646,
    /// :689); and `true` into Selected (:556, :581, :624, :667). Each Card cell names, per route, the host steps measured to ask
    /// the Update that left the view (`Cell::routes`, `AskedBy`, read by `refill_cell`).
    ///
    /// The cell, which the steps keep (`TestFilterReread::On`), when all of them hold.
    fn measured_reread(&mut self, st: &St) -> Result<Option<&'static Cell>, Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let Some(host) = host else {
            return Ok(None);
        };
        if host.borrow().host.is_some() {
            return Ok(None);
        }
        if !self.has_source(&host) {
            return self.sourceless_host_filter(&host, st).map(|()| None);
        }
        let Some(cell) = self.refill_cell(&host, st) else {
            return Ok(None);
        };
        if !self.writes_measured(st, cell) {
            return Ok(None);
        }
        let field = cell.filter_field;
        let rec = self.page_rec(st);
        let filtered = {
            let s = st.borrow();
            let r = rec.borrow();
            let eq = matches!(s.test_filters.as_slice(), [t] if t.field == field
                && matches!(t.expr, FilterExpr::Eq(_)));
            // The part's own code filter in one of the states the cell measured: none, or its `SetRange` on one value (`A..A`)
            // in group 0 as the one other filter.
            let code_filtered = |code: &Option<usize>| match *code {
                None => r.filters.len() == 1,
                Some(code) => {
                    code != field
                        && r.filters.len() == 2
                        && r.filters.iter().any(|f| {
                            f.field == code
                                && f.group == 0
                                && matches!(&f.expr, FilterExpr::Range(Some(a), Some(b))
                                    if Self::same_key(std::slice::from_ref(a), std::slice::from_ref(b)))
                        })
                }
            };
            eq && s.test_typed_filter(&r, field).is_some()
                && r.key == 0
                && r.ascending
                && !r.marked_only
                && cell.code_filters.iter().any(code_filtered)
        };
        if !filtered {
            return Ok(None);
        }
        let used = self.ret_used;
        let rows = self.view_rows(&rec, 2);
        self.ret_used = used;
        Ok((rows?.len() == 1).then_some(cell))
    }

    /// The step call `m` on part `st` (on its control `target`) makes after the test's filter, when the cell the steps keep
    /// made it there (PartRefillTestFilter.al of corpus PR 1474, the two-field key cell of corpus PR 1475, the repro of issue
    /// 8537): `First()` after the filter (every cell); `Last()` after the filter (:590
    /// PartRefill_WorksheetActionThenFilterLast_FindsRefilledRow), and `Next()` after that `First()` and `Previous()` after that
    /// `Next()` (:561 PartRefill_WorksheetActionThenFilterFirstNextPrevious_StayOnRefilledRow), on the cell of the Worksheet host
    /// and the plain part only; the AsDate and AsDecimal reads of the controls the cell read (`fact_reads`) after a move, and
    /// right after the filter only where the cell read there (`read_without_move`, :537
    /// PartRefill_WorksheetActionThenFilterRead_ShowsRefilledRow); a Value read after `First()` of the controls the cell read
    /// (`value_reads`: :723 PartRefill_TriggerPartActionThenFilterFirst_FindsRefilledRow and PR 1475's cell, QtyText and Scope).
    /// `None` for any other call, a Value with an argument included.
    fn measured_step_after_test_filter(
        &self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
        field_read: bool,
    ) -> Option<TestFilterReread> {
        let TestFilterReread::On { cell, step } = st.borrow().left_view_test_filter else {
            return None;
        };
        let engine = self.engine();
        let control = match target {
            Some(ControlTarget::Control(idx)) => {
                Some(&page_of(&engine, st).controls[*idx]).filter(|c| c.kind == ir::ControlKind::Field)
            }
            _ => None,
        };
        let named = |names: &[&str], c: &ir::Control| names.iter().any(|n| n.eq_ignore_ascii_case(&c.name));
        let read = control.is_some_and(|c| match m {
            PageMethod::AsDate | PageMethod::AsDecimal => {
                cell.fact_reads
                    .iter()
                    .any(|(n, how)| *how == m && n.eq_ignore_ascii_case(&c.name))
                    && (step != Step::Filtered || cell.read_without_move)
            }
            _ => {
                field_read
                    && (step == Step::First || (step == Step::Filtered && self.reads_at_each_step(st, cell, false)))
                    && named(cell.value_reads, c)
            }
        });
        let on = |step| Some(TestFilterReread::On { cell, step });
        match (step, m, target) {
            _ if read => on(step),
            (Step::Filtered, PageMethod::First, None) => on(Step::First),
            (Step::Filtered, PageMethod::Last, None) if cell.last => on(Step::Last),
            (Step::First, PageMethod::Next, None) if cell.next_previous => on(Step::Next),
            (Step::Next, PageMethod::Previous, None) if cell.next_previous => on(Step::Previous),
            _ => None,
        }
    }

    /// Whether the test opened the host of part `st` as the cells that read the row at each step did: OpenEdit, the host's
    /// action or a GoToRecord having asked the part's Update, over `cell`, the Round Card's (corpus:"LT PFU Tests"/CardPartRefill_RoundsReadAtEachStep_RoundAfterInvokeFilterAndFirst,
    /// corpus:"LT PFG Round GoTo Tests"/OpenEdit_RoundCardGoToRecordReadAtEachStep_RowRefreshed).
    fn reads_at_each_step(&self, st: &St, cell: &Cell, typed_read: bool) -> bool {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let step = matches!(st.borrow().left_view_asked_by, HostStep::Action | HostStep::GoToRecord);
        step && cell.is_round_card()
            && host.is_some_and(|h| {
                let h = h.borrow();
                // AsInteger() and AssertEquals() as the first read are also measured on OpenView (corpus:"LT PFU Tests").
                h.test_open_edit() || (typed_read && h.test_open_view())
            })
    }

    /// Whether the test made the calls of the cells that read the row at each step and no other (reads aside): the host's
    /// GoToRecord, the part's filter and First, the host step, and with `refiltered` the filter again. Without it, any number
    /// of `AssertEquals` after the step counts as a read, the running one included (corpus:"LT PFU Reread Tests").
    fn made_the_step_cells_calls(st: &St, refiltered: bool) -> bool {
        let goto = TestCall::Page(PageMethod::GoToRecord);
        let step = match st.borrow().left_view_asked_by {
            HostStep::GoToRecord => goto,
            _ => TestCall::Other(PageMethod::Invoke),
        };
        let filter = PartStep::Own(TestCall::Other(PageMethod::SetFilter));
        let mut calls = vec![
            PartStep::Host(goto),
            filter,
            PartStep::Own(TestCall::Page(PageMethod::First)),
            PartStep::Host(step),
        ];
        if refiltered {
            calls.push(filter);
        }
        Self::part_steps(st).is_some_and(|mut steps| {
            // AssertEquals is no read of `part_steps`. Before a second filter, only the running one was measured.
            let assert = PartStep::Own(TestCall::Other(PageMethod::AssertEquals));
            while steps.last() == Some(&assert) {
                steps.pop();
                if refiltered {
                    break;
                }
            }
            steps == calls
        })
    }

    /// Whether the filter the test typed again after the host step, in the cells' history, finds the row part `st` held.
    fn held_row_refiltered(&mut self, st: &St) -> Result<bool, Signal> {
        if !Self::made_the_step_cells_calls(st, true) {
            return Ok(false);
        }
        let held = st.borrow().refresh.update_left_view().cloned();
        let Some([held]) = held.as_deref() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let used = self.ret_used;
        let rows = self.view_rows(&rec, 2);
        self.ret_used = used;
        Ok(matches!(rows?.as_slice(), [row] if Self::same_key(&table.primary_key(row), held)))
    }

    /// A Value, AsInteger() or AssertEquals() read of part `st` after the host step, with only such reads since it, in a cell of
    /// `reads_at_each_step`: the part shows the row it held, read again, so its Rec goes to it, also where the step's refresh
    /// read the rows from the top. The held rows are the one row the test's filter left, and the test wrote nothing.
    fn read_right_after_host_step(
        &mut self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<bool, Signal> {
        let Some(&ControlTarget::Control(idx)) = target else {
            return Ok(false);
        };
        let (host, held) = {
            let s = st.borrow();
            if s.left_view_row_held == HeldRow::Left {
                return Ok(false);
            }
            let host = s.host.as_ref().and_then(|(h, _)| h.upgrade());
            (host, s.refresh.update_left_view().cloned())
        };
        let (Some(host), Some([held])) = (host, held.as_deref()) else {
            return Ok(false);
        };
        let Some(cell) = self.refill_cell(&host, st) else {
            return Ok(false);
        };
        let name = page_of(&self.engine(), st).controls[idx].name.clone();
        let typed_read = m != PageMethod::Value || st.borrow().left_view_row_held == HeldRow::TypedRead;
        let filtered = matches!(st.borrow().test_filters.as_slice(), [f] if f.field == cell.filter_field
            && matches!(f.expr, FilterExpr::Eq(_)));
        if !(filtered
            && Self::made_the_step_cells_calls(st, false)
            && self.reads_at_each_step(st, cell, typed_read)
            && cell.value_reads.iter().any(|n| n.eq_ignore_ascii_case(&name))
            && self.writes_measured(st, cell))
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let used = self.ret_used;
        let rows = self.view_rows(&rec, usize::MAX);
        self.ret_used = used;
        let Some(row) = rows?.into_iter().find(|r| Self::same_key(&table.primary_key(r), held)) else {
            return Ok(false);
        };
        rec.borrow_mut().fields = row.into();
        if typed_read {
            st.borrow_mut().left_view_row_held = HeldRow::TypedRead;
        }
        Ok(true)
    }

    /// The calls that answer without the part's current row: `Filter` and its `GetFilter` and `SetFilter`, `CurrentKey` and
    /// `Ascending` read the view, `GetField` only returns a handle. TestPart `Visible` and `Enabled` read the host's part
    /// control; TestPart `Caption` of a part without a DataCaptionExpression (its own or an extension's) is kept.
    /// A control's `Editable`, `Enabled` and `Visible` read that property of the control and of the controls around it, and
    /// its `Caption` reads its CaptionClass and that of its source field: kept only when each of them is absent or a literal,
    /// since an expression (`Rec.Name <> 'First'`, a variable OnAfterGetCurrRecord sets) runs on the current row.
    fn reads_no_row(&self, st: &St, m: PageMethod, target: Option<&ControlTarget>) -> Result<bool, Signal> {
        if matches!(
            m,
            PageMethod::Filter
                | PageMethod::GetFilter
                | PageMethod::SetFilter
                | PageMethod::CurrentKey
                | PageMethod::Ascending
                | PageMethod::GetField
        ) {
            return Ok(true);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let idx = match target {
            None => {
                return Ok(match m {
                    PageMethod::Visible | PageMethod::Enabled => true,
                    PageMethod::Caption => super::effective_prop(&engine, object, "DataCaptionExpression")?.is_none(),
                    _ => false,
                });
            }
            Some(ControlTarget::Control(idx)) => *idx,
            Some(_) => return Ok(false),
        };
        let page = page_of(&engine, st);
        let fixed = |i: usize, name: &str| matches!(page.controls[i].prop(name), None | Some(ir::PropVal::Lit(_)));
        let up_the_chain = |name: &str| {
            let mut at = Some(idx);
            while let Some(i) = at {
                if !fixed(i, name) {
                    return false;
                }
                at = page.controls[i].parent;
            }
            true
        };
        Ok(match m {
            PageMethod::Editable => up_the_chain("editable"),
            PageMethod::Enabled => up_the_chain("enabled"),
            PageMethod::Visible => up_the_chain("visible"),
            PageMethod::Caption => {
                fixed(idx, "captionclass")
                    && self.control_field(st, idx).is_none_or(|f| {
                        f.properties
                            .iter()
                            .filter(|(k, _)| k.eq_ignore_ascii_case("captionclass"))
                            .all(|(_, v)| crate::recmeta::string_literal(v.trim()).is_some())
                    })
            }
            _ => false,
        })
    }
}
