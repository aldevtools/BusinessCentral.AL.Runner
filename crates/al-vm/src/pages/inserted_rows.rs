//! Rows inserted while a list is open: what the client holds after an action stored them, and what a GoToKey finds of a row the
//! test stored itself (corpus branch al-runtime-rs-staging-y65 eefaf01b, pages/actions/
//! corpus:"LT Y65 GTR Tests", al-runner issue 6671).

use super::actions::ListView;
use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// What an action leaves behind in the list: the window of the old view is dropped, then the rows the action inserted are held.
    pub(super) fn settle_rows_after_action(
        &mut self,
        st: &St,
        view_before: Option<actions::ListView>,
    ) -> Result<(), Signal> {
        self.drop_window_of_the_old_view(st, view_before)?;
        self.hold_rows_an_action_inserted(st)
    }

    /// After an action, the client holds the rows of the view as they are now: a row the action inserted, before the row the list
    /// stands on or after it, is among them, with `CurrPage.Update()`, `Update(false)` and without an update, so GoToRecord
    /// finds it on a Worksheet with both row triggers, with neither, with only one of them and on a List with both
    /// (corpus:"LT Y65 GTR Tests", `insert A, Update()`, `insert A, Update(false)`, `insert A, no Update`, `insert C,
    /// Update()` all `ok:on B Inserted A|C`).
    ///
    /// Pinned for a top-level list that held its whole view and whose view only gained rows; the rows it gains are held as
    /// stored, without a read (what the client reads for them is not pinned). A list that held a full first window of a longer
    /// view holds the first window of the new view the same way: a row inserted before every row or among the rows it held is
    /// found by GoToKey and GoToRecord, with 20, 21 and 60 rows, with and without `CurrPage.Update()`, on a Worksheet with both
    /// row triggers (corpus:"LT FW Tests"/Y7344_Both_InsertBeforeAll_Update, corpus:"LT FW Tests"/Y7344_Both_InsertBeforeAll_NoUpdate
    /// _NoUpdate, corpus:"LT FW Tests"/Y7344_Both_InsertMiddle_Update `found=Yes now=A|R1010A`; al-runner issue 7344); the rows it held that
    /// the new row pushes past the window are dropped, as a block read past the window reads them again. A row the action
    /// deleted, a tree and a list that serves its rows from OnFindRecord or OnNextRecord keep the rows as they were.
    pub(super) fn hold_rows_an_action_inserted(&mut self, st: &St) -> Result<(), Signal> {
        let shape = {
            let s = st.borrow();
            s.open
                && s.host.is_none()
                && s.cursor == Cursor::Row
                && !s.draft
                && !s.dirty
                && s.window_from_start
                && !s.window.is_empty()
                && !s.window_whole
                && s.window.len() <= Self::WINDOW
        };
        if !shape
            || !self.has_source(st)
            || !self.is_list(st)
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            || self.tree_indentation(st).is_some()
        {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if rec.borrow().marked_only {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let full = st.borrow().window.len() == Self::WINDOW;
        let mut rows: Vec<crate::pages::WindowRow> = Vec::new();
        self.ret_used = true;
        let mut at = matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("-".into())])?,
            Value::Boolean(true)
        );
        while at {
            if rows.len() == Self::WINDOW {
                if !full {
                    return Ok(());
                }
                break;
            }
            let key = self.row_key(&probe)?;
            let stored = probe.borrow().fields.clone();
            rows.push(crate::pages::WindowRow {
                key,
                stored: stored.to_vec(),
                shown: stored.into_vec(),
            });
            self.ret_used = true;
            at = matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0);
        }
        let held = st.borrow().window.to_vec();
        let kept = |h: &crate::pages::WindowRow| rows.iter().any(|r| Self::same_key(&r.key, &h.key));
        if full {
            // The rows held that the new first window no longer holds must be the last ones held (pushed past the window), and
            // the window must hold a row it did not hold before.
            let pushed_from = held.iter().position(|h| !kept(h)).unwrap_or(held.len());
            let gained = rows
                .iter()
                .any(|r| !held.iter().any(|h| Self::same_key(&h.key, &r.key)));
            if held[pushed_from..].iter().any(kept) || !gained {
                return Ok(());
            }
        } else if !held.iter().all(kept) || rows.len() <= held.len() {
            return Ok(());
        }
        let window = rows
            .into_iter()
            .map(|r| {
                held.iter()
                    .find(|h| Self::same_key(&h.key, &r.key))
                    .cloned()
                    .unwrap_or(r)
            })
            .collect::<Vec<_>>();
        let mut s = st.borrow_mut();
        s.window = window.into();
        if full {
            // The view gained a row past a full window: it goes on after the window.
            s.window_eof = false;
        }
        Ok(())
    }

    /// A GoToKey on a list without OnAfterGetCurrRecord walks the view from its first row (`page_go_to_key`). When the test stored
    /// a row before the first row the client holds, the rows it holds no longer start at the view's start: the walk finds the new
    /// row as any other, on a Worksheet with neither row trigger and with OnAfterGetRecord only (corpus:"LT Y65 GTR Tests"/Y65_GoToRecord_None,
    /// corpus:"LT Y65 GTR Tests"/Y65_GoToRecord_GetRecord `test inserts A, no action` `ok:on B Inserted A`). Which rows it reads on the way is not pinned.
    pub(super) fn forget_rows_held_behind_a_new_first_row(&mut self, st: &St) -> Result<(), Signal> {
        let shape = {
            let s = st.borrow();
            s.host.is_none() && s.window_from_start && !s.window.is_empty()
        };
        if !shape
            || !self.is_list(st)
            || self.declares(st, "onaftergetcurrrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
        {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("-".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(());
        }
        let first = self.row_key(&probe)?;
        if st.borrow().window.iter().any(|w| Self::same_key(&w.key, &first)) {
            return Ok(());
        }
        st.borrow_mut().window_from_start = false;
        Ok(())
    }

    /// Where the walk of `page_go_to_key` starts from: Rec's fields, the cursor and whether the row is a draft, after
    /// `forget_rows_held_behind_a_new_first_row`.
    pub(super) fn go_to_key_walk_start(&mut self, st: &St) -> Result<(Vec<Value>, Cursor, bool), Signal> {
        self.forget_rows_held_behind_a_new_first_row(st)?;
        let fields = self.page_rec(st).borrow().fields.clone();
        let s = st.borrow();
        Ok((fields.into_vec(), s.cursor, s.draft))
    }

    /// An action that changed the filters, the key or the order of a list without row triggers: the client drops the window of
    /// the old view and stands on the row of the new view nearest the one it stood on.
    pub(super) fn drop_window_of_the_old_view(&mut self, st: &St, before: Option<ListView>) -> Result<(), Signal> {
        let Some(before) = before else {
            return Ok(());
        };
        if !st.borrow().open
            || !self.is_list(st)
            || ["onaftergetrecord", "onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares(st, t))
        {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let now = ListView::of(&rec.borrow());
        let same_filters = self.same_filters(&before, &now);
        // A key change applies at once (corpus:"LT Y5 GK2 Tests"/Y5_GoToKeyAfterAction_SetCurrentKeyOnly on branch al-runtime-rs-staging-y5b), and
        // so does `Rec.Ascending(false)` (corpus:"SPR Tests"/Action_AscendingFalse_ThenTestPageReadsRows_ShowsDescending, corpus:"SPR Tests"/Action_AscendingFalse_ReadByALaterAction_IsDescending: the list shows the rows
        // descending). `SetAscending` of one field has no visible effect on the list (corpus:"LT Y5 GK2 Tests":
        // 236-268: Next, First and Last stay ascending), so it is not compared.
        if self.same_list_view(&before, &now) {
            return Ok(());
        }
        {
            let mut s = st.borrow_mut();
            s.window.clear();
            s.window_from_start = false;
            s.window_top_unread = false;
        }
        if same_filters || st.borrow().cursor != Cursor::Row || st.borrow().draft || st.borrow().dirty {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0) {
            let fields = probe.borrow().fields.clone();
            rec.borrow_mut().fields = fields;
            return Ok(());
        }
        // No row of the new view follows: the page stands on the nearest row before it, and moves go on from there
        // (corpus:"LT Y15 NV Tests"/Y15_NV_ReporterShape `after show included` `2/Yes`, `next end`
        // `false/2`; corpus:"LT Y15 NV Tests"/Y15_NV_MovesStraightAfterAction Next `false/2`, Previous `true/1`; corpus:"LT Y15 NV Tests"/Y15_NV_GoToAfterAction GoToRecord and GoToKey; corpus:"LT Y15 NV Tests"/Y15_NV_NarrowWithoutUpdate the same without
        // CurrPage.Update). A view left without rows shows a blank row, and First and Last answer false (corpus:"LT Y15 NV Tests"/Y15_NV_MiddleRowAndEmptyView
        // `after none` `[]`, `none first` `false/[]`; al-runner issue 6468).
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(-1)])?, Value::Integer(n) if n != 0) {
            let fields = probe.borrow().fields.clone();
            rec.borrow_mut().fields = fields;
            return Ok(());
        }
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.focus = None;
            s.focus_in_row = false;
        }
        let table = rec.borrow().table as usize;
        let fresh = self.initial_fields(table);
        rec.borrow_mut().fields = fresh;
        Ok(())
    }
}
