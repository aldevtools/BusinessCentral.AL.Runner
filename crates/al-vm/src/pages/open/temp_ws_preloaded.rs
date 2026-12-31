//! A Worksheet without OnOpenPage that opens on the row its Page variable's Rec was left on.
//!
//! Temporary rows that a page procedure inserted before `Run()` or `RunModal()`, in the key of its SourceTableView: the
//! open on Rec's row and, for the pinned edit, the refill of `CurrPage.Update(false)` (al-runner issue 7420,
//! corpus:"PNL Page Var Open Row"). A trapped `Run()` of a temporary or stored Worksheet: the same open row, by the
//! assumption testfilter-eq-text-extended-worksheet (corpus PR 3128; al-runner issue 12646). There a primary key
//! assigned without a read names its row, and a stored source with a blank Rec opens on the first row of the view.
//! Entry points:
//! `temp_ws_preloaded_without_onopenpage` (the entry predicate), `open_temp_ws_preloaded`,
//! `temp_ws_edit_begin` (by `validate_step_begin`), `refresh_temp_ws_preloaded` (by `run_refresh`),
//! `trapped_worksheet_opens_on_rec` and `view_leaves_rec_on_its_row` (by the page open).

use super::*;
use crate::pages::pinned_shape::{PinnedCode, TestCall};
use crate::pages::state::row_block::is_a_load;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// A control validation on a page `open_temp_ws_preloaded` opened (`Session::temp_ws_edit_begin`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TempWsEdit {
    /// The pinned edit: `CurrPage.Update(false)` in it drops the edit and reads the view again.
    Pinned,
    /// The pinned edit, but on another row than the first of the view: `CurrPage.Update(false)` in it is refused.
    OffFirstRow,
}

impl Session {
    /// The entry condition of the open below: every fact is what corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_Run (and corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_RunModal, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_LastInsertedIsFirstOfView_Run) has, and all of them
    /// are required. Every other page keeps the open it had.
    /// - the page (page 63427, corpus:page:"PNL OR Temp Ws"): PageType Worksheet, InsertAllowed = false, a temporary source without code,
    ///   SourceTableView = sorting(the table's second key, one field), ascending, no filter, no marks; its only code the page
    ///   trigger OnAfterGetRecord and one control's OnValidate; a repeater of fields of Rec; no part, no action, no page
    ///   extension, no subscriber (`page_code_is`); not a tree; on its own;
    /// - how it opened: `Run()` (corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_Run, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_LastInsertedIsFirstOfView_Run) or `RunModal()` (corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_RunModal) of a Page variable from other code, not in lookup mode;
    /// - the rows: a procedure of the page inserted them before the run (`temp_worksheet_set_before_open`), 2 (:998) to 4
    ///   (:942), and Rec stands on the one inserted last, as it is stored: the first (:998) or the second (:942) row of the view.
    pub(super) fn temp_ws_preloaded_without_onopenpage(&mut self, st: &St) -> Result<bool, Signal> {
        const CODE: PinnedCode = PinnedCode {
            triggers: &["onaftergetrecord"],
            control_triggers: &["onvalidate"],
            properties: &["sourcetabletemporary", "sourcetableview", "insertallowed"],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        let rec = self.page_rec(st);
        let opened = {
            let s = st.borrow();
            s.host.is_none()
                && !s.lookup
                && !s.opened_by_test
                && !s.run_by_currpage
                && s.modal_run != ModalRun::Static
                && s.set_record.is_none()
                && s.test_calls.is_empty()
        };
        let shape = opened
            && self.temp_worksheet_set_before_open(st)
            && self.rec_view_is(st, 1)
            && self.table(&rec)?.keys[1].len() == 1
            && self.tree_indentation(st).is_none()
            && super::super::flag_denied(&self.engine(), st.borrow().object as usize, "InsertAllowed")?
            && self.page_code_is(st, &CODE)?;
        if !shape {
            return Ok(false);
        }
        // Rec is a stored row as stored, the first or the second of 2 to 4 rows.
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        if !Self::same_values(&stored, &rec.borrow().fields) || !(2..=4).contains(&self.view_row_count(st)?) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        let above = self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(-2)])?;
        Ok(matches!(above, Value::Integer(0 | -1)))
    }

    /// Whether page `st` opens where `=><` lands from Rec, on another row than the first of its view: a trapped Worksheet whose
    /// Page variable ran page code before `Run()` (corpus PR 3128 "XA R3 WFM Tests"/RowTemp_*, RowStored_*; al-runner issue
    /// 12646), without code that sees the open (OnOpenPage, a record-read trigger) or a subscriber that could.
    pub(super) fn trapped_worksheet_opens_on_rec(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.trapped_worksheet_opens_unseen(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        // A stored source with a blank Rec opens on the first row of the view (corpus PR 3128 "XA R4O
        // Tests"/Open_SDesc_3_blank).
        if !rec.borrow().temporary && self.rec_is_blank(&rec) {
            return Ok(false);
        }
        let keyed = self.row_of_recs_primary_key(&rec)?;
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        if let Some(fields) = &keyed {
            probe.borrow_mut().fields = fields.clone().into();
        }
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=><".to_string().into())])?;
        let row = self.row_key(&probe)?;
        let other = matches!(found, Value::Boolean(true))
            && self
                .first_view_row_key(st)?
                .is_some_and(|first| !Self::same_key(&row, &first));
        if other {
            if let Some(fields) = keyed {
                rec.borrow_mut().fields = fields.into();
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextExtendedWorksheet);
        }
        Ok(other)
    }

    /// The row a primary key assigned without a read stands for, also under another sorting key (corpus PR 3128
    /// "XA R4O Tests"/Open_SGrp_3_keyonly, Open_TGrp_3_keyonly): the first row of the view at or after the sorting key of
    /// the row with that primary key, filters ignored, counted ascending also on a descending view. For a row outside the
    /// view this is an assumption (cells `Key_*` of a standalone run, corpus PR 3128). `None`: no row has the key, or no
    /// row of the view is at or after it.
    fn row_of_recs_primary_key(&mut self, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        let Some(stored) = self.stored_row(rec)? else {
            return Ok(None);
        };
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        {
            let mut probe = probe.borrow_mut();
            probe.fields = stored.into();
            probe.ascending = true;
        }
        self.ret_used = true;
        let held = self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=>".to_string().into())])?;
        Ok(matches!(held, Value::Boolean(true)).then(|| probe.borrow().fields.to_vec()))
    }

    /// The page and the run of `trapped_worksheet_opens_on_rec`, without a look at the rows.
    fn trapped_worksheet_opens_unseen(&self, st: &St) -> bool {
        let ran = {
            let s = st.borrow();
            s.trapped_variable_run_edit()
                && s.trapped_built_variable
                && self.engine.object_facts[s.object as usize].page_type == Some(al_ir::PageType::Worksheet)
        };
        ran && !self.declares_or_ext_declares(st, "onopenpage")
            && Self::reads_no_trigger(page_of(&self.engine(), st))
            && self.unwatched_reads(st, true)
    }

    /// Whether the view of a `SetTableView` alone leaves the temporary Rec of page `st` on the row the page's own code left it on:
    /// a view carries no position (corpus PR 3128 "XA R3 WFM Tests"/RowTemp_SetTableView, `pre=5` with Rec on 6 and the view
    /// 2..5). Every other open takes the blank buffer that comes with the view.
    pub(super) fn view_leaves_rec_on_its_row(&self, st: &St) -> bool {
        let view_alone =
            st.borrow().trapped_run == Some(crate::pages::page_run_close::PageRunCall::VariableAfterSetTableView);
        view_alone && self.page_rec(st).borrow().temporary && self.trapped_worksheet_opens_unseen(st)
    }

    /// The page opens on the row Rec was left on. The client reads that row first, then the rows from it to the end of the view,
    /// the row again, then each row above it; it holds the whole view and runs no read when the test walks it
    /// (corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_Run#'log at handler' TempWs_SecondaryKeyView_FilledBeforeRun_Run `log at handler` `R:D R:D R:A R:C R:D R:B `,
    /// `opened on` D, `log of the walk` empty; corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_RunModal the same run modally; corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_LastInsertedIsFirstOfView_Run Rec on the first row of the view
    /// `R:B R:B R:A R:B `). Only on the pinned scenario (`temp_ws_preloaded_without_onopenpage`, which looked at the rows): the
    /// refusals below are a safety net and are not reached.
    pub(super) fn open_temp_ws_preloaded(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let mut pk = self.row_key(&rec)?;
        self.ret_used = true;
        if !matches!(self.record_op(RecordOp::Get, &rec, &mut pk)?, Value::Boolean(true)) {
            return unsupported(
                "a temporary Worksheet whose row was set before it opened, on a primary key no row has (not pinned)",
            );
        }
        let start = rec.borrow().fields.clone();
        self.populate_current(st)?;
        rec.borrow_mut().fields = start.clone();
        let mut below = Vec::new();
        loop {
            below.push(self.read_window_row(st)?);
            if !self.nav_next(st, 1)? {
                break;
            }
            if is_a_load(below.len()) {
                return unsupported(
                    "a temporary Worksheet whose row was set before it opened, with more rows than a window holds (not pinned)",
                );
            }
        }
        rec.borrow_mut().fields = start.clone();
        self.populate_current(st)?;
        let shown = rec.borrow().fields.clone();
        below[0].shown = shown.to_vec();
        rec.borrow_mut().fields = start.clone();
        let mut above = Vec::new();
        while self.nav_next(st, -1)? {
            if is_a_load(above.len() + below.len()) {
                return unsupported(
                    "a temporary Worksheet whose row was set before it opened, with more rows than a window holds (not pinned)",
                );
            }
            above.push(self.read_window_row(st)?);
        }
        above.reverse();
        above.extend(below);
        rec.borrow_mut().fields = shown;
        self.set_xrec_fields(st, start.into_vec());
        {
            let mut s = st.borrow_mut();
            s.window.set_rows(above);
            s.window.from_start = true;
            s.window.eof = true;
            s.window.whole = true;
            s.cursor = Cursor::Row;
            s.draft = false;
            s.temp_ws_preloaded = true;
        }
        self.current_record_trigger(st, None)
    }

    /// Reads the row Rec stands on (OnAfterGetRecord) as a row of the client's window; Rec is left on the stored row.
    pub(in crate::pages) fn read_window_row(&mut self, st: &St) -> Result<crate::pages::WindowRow, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let stored = rec.borrow().fields.to_vec();
        self.populate_current(st)?;
        let shown = std::mem::replace(&mut rec.borrow_mut().fields, stored.clone().into()).into_vec();
        Ok(crate::pages::WindowRow { key, stored, shown })
    }

    /// A control validation starts on field `pos` of Rec: whether it is the edit the pin of the page has
    /// (PageVarOpenRow.al:947 `Ws.First(); Ws.Name.SetValue('changed')` in `ReadWs` at :903), noted for
    /// `refresh_temp_ws_preloaded`. All of it is required: the page opened by `open_temp_ws_preloaded`; the test read control
    /// values and called First and Next since (:906-:913), and this is the first value it types; the row held no unsaved edit;
    /// the field is in neither the primary key nor the view's key; the page stands on the first row of the view. On another
    /// row the edit is `OffFirstRow`; anything else is no pinned edit and keeps the earlier behavior.
    pub(in crate::pages) fn temp_ws_edit_begin(
        &mut self,
        st: &St,
        pos: usize,
        was_dirty: bool,
    ) -> Result<bool, Signal> {
        st.borrow_mut().temp_ws_edit = None;
        if !st.borrow().temp_ws_preloaded || was_dirty || st.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let calls = match Self::test_calls(st).as_deref() {
            Some([before @ .., TestCall::Write(_)]) => before.iter().all(|c| {
                matches!(
                    c,
                    TestCall::Read | TestCall::Page(PageMethod::First) | TestCall::Page(PageMethod::Next)
                )
            }),
            _ => false,
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        if !calls || table.keys[0].contains(&pos) || table.keys[rec.borrow().key].contains(&pos) {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let mut s = st.borrow_mut();
        let first = s.window.first().is_some_and(|w| Self::same_key(&w.key, &key));
        let moves = Self::moves_and_writes(&s.test_calls);
        s.temp_ws_edit = Some((
            moves,
            if first {
                TempWsEdit::Pinned
            } else {
                TempWsEdit::OffFirstRow
            },
        ));
        Ok(true)
    }

    /// The calls of the test that are not reads of a control's value.
    fn moves_and_writes(calls: &[TestCall]) -> usize {
        calls.iter().filter(|c| **c != TestCall::Read).count()
    }

    /// `CurrPage.Update(false)` in the pinned edit (`temp_ws_edit_begin`), standing on the first row of the view: the client
    /// reads the row, then every row from it to the end of the view, then the row again (corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_Run
    /// `log of the edit` `R:B R:B R:D R:A R:C R:B `, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_FilledBeforeRun_RunModal#'log of the edit' run modally, corpus:"PNL Page Var Open Row"/TempWs_SecondaryKeyView_LastInsertedIsFirstOfView_Run#'log of the edit' two rows `R:B R:B R:A R:B `). From another row it
    /// is not pinned and refused. False when the refresh is not the one of that edit: `Update(true)`, an Update outside a
    /// control validation, a later call of the test.
    pub(in crate::pages) fn refresh_temp_ws_preloaded(&mut self, st: &St) -> Result<bool, Signal> {
        let edit = {
            let s = st.borrow();
            match s.temp_ws_edit {
                Some((moves, edit))
                    if s.temp_ws_preloaded
                        && s.refresh.update_false()
                        && moves == Self::moves_and_writes(&s.test_calls) =>
                {
                    edit
                }
                _ => return Ok(false),
            }
        };
        st.borrow_mut().temp_ws_edit = None;
        if edit == TempWsEdit::OffFirstRow {
            return unsupported(
                "CurrPage.Update on a temporary Worksheet whose rows were set before it opened, off its first row (not pinned)",
            );
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let mut pk = key;
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut pk)?;
        let start = rec.borrow().fields.clone();
        self.populate_current(st)?;
        rec.borrow_mut().fields = start.clone();
        let mut rows = Vec::new();
        loop {
            rows.push(self.read_window_row(st)?);
            if !self.nav_next(st, 1)? {
                break;
            }
            if is_a_load(rows.len()) {
                return unsupported(
                    "a temporary Worksheet whose row was set before it opened, with more rows than a window holds (not pinned)",
                );
            }
        }
        rec.borrow_mut().fields = start.clone();
        self.populate_current(st)?;
        rows[0].shown = rec.borrow().fields.to_vec();
        self.set_xrec_fields(st, start.into_vec());
        {
            let mut s = st.borrow_mut();
            s.window.set_rows(rows);
            s.refresh.cancel();
        }
        self.current_record_trigger(st, None)?;
        Ok(true)
    }
}
