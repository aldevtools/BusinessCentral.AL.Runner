//! The platform closes a page whose row it can no longer read (`read_page_again.rs` finds that out): `close_without_row` runs
//! `close_with` and settles what a refused or failed close leaves. The two paths that get here differ in what an error shows
//! (`RowGoneBy`). A page whose OnQueryClosePage answered false stays open without a row, and its next own action reads a row
//! again (`read_left_row_before_action`, `find_row_after_action`). Test names are those of codeunit "RC Close Tests", cited by
//! the assumption `testpage-row-reread`.

use super::modal_close_outside_lookup::{EMPTY_ERROR_TEXT, is_empty_error};
use super::relation_lookup_close::closing_error;
use super::state::RowGoneBy;
use super::*;
use al_builtins::native::AlError;

impl Session {
    /// OnQueryClosePage and OnClosePage run, then the page is not open any more (Del_Yes, Out_Yes, ViewDel_Yes). A false answer
    /// keeps the page open with empty values (Del_No, Sub_No, Ext_No). An error closes it: of OnQueryClosePage without
    /// OnClosePage and with its text as a message (Del_QueryErr), of OnClosePage as at `TestPage.Close()` (Del_CloseErr); by
    /// View neither is shown (ViewOut_QueryErr, ViewOut_CloseErr).
    pub(super) fn close_without_row(&mut self, st: &St, by: RowGoneBy) -> Result<(), Signal> {
        // A read over an empty view leaves an empty Rec; a deleted row is not read after another page's code (Both_OutOnly_PageNo,
        // Both_ViewDelOnly_PageNo, against Both_DelOnly_PartNo).
        let rec = self.page_rec(st);
        let was_read = by == RowGoneBy::View || self.stored_row(&rec)?.is_some();
        if was_read && self.view_row_count(st)? == 0 {
            self.clear_rec(st);
        }
        st.borrow_mut().close.row_gone(by);
        let r = self.close_with(st, "Close", false, false);
        st.borrow_mut().close.row_gone_close_ended();
        r?;
        if st.borrow().open {
            let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
            for part in parts {
                Self::lose_cursor(&part);
                self.clear_rec(&part);
            }
            Self::lose_cursor(st);
            st.borrow_mut().close.left_open_without_row(by);
        }
        Ok(())
    }

    fn lose_cursor(page: &St) {
        let mut s = page.borrow_mut();
        s.cursor = Cursor::None;
        s.window.set_rows(Vec::new());
    }

    fn clear_rec(&mut self, page: &St) {
        if self.has_source(page) {
            let rec = self.page_rec(page);
            let table = rec.borrow().table as usize;
            rec.borrow_mut().fields = self.initial_fields(table);
        }
    }

    /// The close code of that close: `parts` from the layout's end, those of the FactBoxes area first, parts hidden by an
    /// expression included, then the page (Doc_Del_Yes, HLast_Del_Yes, HFirst_Del_Yes). The first refusal or error of the query
    /// ends the walk (Doc_Del_BNo, Doc_Del_BQErr). An error of close code does not: the others still close, and the first error
    /// is the one shown (Doc_Del_AZErr, Both_Del_TwoZErr).
    pub(super) fn close_code_without_row(
        &mut self,
        st: &St,
        by: RowGoneBy,
        mut parts: Vec<St>,
        action: &str,
    ) -> Result<Value, Signal> {
        parts.reverse();
        parts.sort_by_key(|part| !self.part_in_factboxes(st, part));
        let part_shows_row = parts.iter().any(|part| part.borrow().cursor == Cursor::Row);
        for page in parts.iter().chain([st]) {
            let asked = if Rc::ptr_eq(page, st) { action } else { "None" };
            let allowed = match self.query_without_row(page, asked) {
                Err(Signal::Error(e)) => {
                    self.query_error_without_row(st, by, *e)?;
                    false
                }
                other => other?,
            };
            if !allowed {
                return Ok(Value::Null);
            }
        }
        st.borrow_mut().own_set_record.close_code_started();
        let mut first_error = None;
        for page in parts.iter().chain([st]) {
            match self.closed_without_row(page) {
                Err(Signal::Error(e)) => first_error = first_error.or(Some(e)),
                other => other?,
            }
        }
        match &first_error {
            Some(_) => self.mark_closed(st),
            None => {
                self.finish_close(st, action, false, false)?;
            }
        }
        match (by, first_error) {
            (RowGoneBy::OtherPage, Some(e)) => {
                let text = if is_empty_error(&e) {
                    EMPTY_ERROR_TEXT
                } else {
                    &e.message
                };
                Err(closing_error(text))
            }
            // View goes on with the parts of the closed page (Quiet_ViewOut), not over a part without rows (Quiet_ViewOut_NoLine)
            // or one that never opened (QuietNever_ViewOut).
            (RowGoneBy::View, _) if part_shows_row => Err(error_code("Server page is not open.", "NSFormNotOpened")),
            _ => Ok(Value::Null),
        }
    }

    /// OnQueryClosePage of `page` and its subscribers, which are asked whatever it answered and cannot take its refusal back
    /// (Both_Del_PartNo_SubForce, Both_Del_PageNo_SubForce).
    fn query_without_row(&mut self, page: &St, action: &str) -> Result<bool, Signal> {
        let own = self.query_close_answer(page, vec![super::platform_close::action_value(action)])?;
        let subscribers = self.page_event(page, "onqueryclosepageevent", Some(true), None)?;
        Ok(own != Some(false) && subscribers)
    }

    /// OnClosePage of `page`, then its subscribers unless it failed (Host_Del_PartZErr).
    fn closed_without_row(&mut self, page: &St) -> Result<(), Signal> {
        self.page_trigger(page, "onclosepage", vec![])?;
        self.page_event(page, "onclosepageevent", None, None).map(|_| ())
    }

    /// The error `e` of a query is shown as a message; `Ok`: the page stays open without a row, because a MessageHandler took it
    /// (Host_Del_PartQErr_Msg) or it has no text (Host_Del_PartQEmpty). Otherwise the page closes: another page's code gets the
    /// message's own error, or the dialog's of `e` (Both_Del_PartConfirm_NoHandler); View keeps it as the last error
    /// (Both_ViewOut_PageQWrite).
    fn query_error_without_row(&mut self, st: &St, by: RowGoneBy, e: AlError) -> Result<(), Signal> {
        if is_empty_error(&e) {
            return Ok(());
        }
        let raised = if e.code == "MissingUIHandler" {
            AlError {
                code: "TestWrapped".into(),
                ..e
            }
        } else {
            al_builtins::native::refuse_unpinned_text(&e, "The message shown for an error of OnQueryClosePage")?;
            match self.ui_message(e.message) {
                Err(Signal::Error(raised)) => *raised,
                other => return other,
            }
        };
        self.mark_closed(st);
        match by {
            RowGoneBy::OtherPage => Err(Signal::Error(Box::new(raised))),
            RowGoneBy::View => self.hold_error(raised),
        }
    }

    /// Before an own action of a page `close_without_row` left open: the row it lost is read once more when its view holds rows
    /// (Del_No, Jump_No), not over an empty view (Filter_No). `Some`: `st` is such a page, and what took its row.
    pub(super) fn read_left_row_before_action(&mut self, st: &St) -> Result<Option<RowGoneBy>, Signal> {
        let left = {
            let s = st.borrow();
            if s.open && s.cursor == Cursor::None {
                s.close.left_without_row_by()
            } else {
                None
            }
        };
        if let Some(by) = left
            && self.view_row_count(st)? > 0
        {
            self.populate_current(st)?;
            // The page still shows no row while the action runs, and after one that fails.
            st.borrow_mut().close.left_open_without_row(by);
        }
        Ok(left)
    }

    /// After that action: the row nearest to the lost one is read, then found again with OnFindRecord(`=><`) (Del_No, Jump_No).
    /// Over an empty view OnFindRecord and OnAfterGetCurrRecord run on an empty Rec (Filter_No), the latter not when the page's
    /// own View lost the row (NoFind_ViewDelOnly_No, NoFind_ViewOutOnly_No).
    pub(super) fn find_row_after_action(&mut self, st: &St, by: RowGoneBy) -> Result<(), Signal> {
        if !st.borrow().open || st.borrow().cursor != Cursor::None {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let nearest = Rc::new(RefCell::new(rec.borrow().working_copy()));
        nearest.borrow_mut().position = None;
        self.ret_used = true;
        if matches!(
            self.record_op(
                al_builtins::record_op::RecordOp::Find,
                &nearest,
                &mut [Value::Text("=><".into())]
            )?,
            Value::Boolean(true)
        ) {
            rec.borrow_mut().fields = nearest.borrow().fields.clone();
            self.populate_current(st)?;
        }
        rec.borrow_mut().position = None;
        let found = self.nav_find(st, "=><")?;
        if found {
            st.borrow_mut().cursor = Cursor::Row;
            self.populate_current(st)?;
        } else {
            self.clear_rec(st);
        }
        if found || by == RowGoneBy::OtherPage {
            self.current_record_trigger(st, None)?;
        }
        // The parts follow (Both_Del_PartNo `r2=ok:Y,ok:Y`).
        self.refresh_linked_parts_after_save(st)?;
        self.shown_refresh(st);
        Ok(())
    }
}
