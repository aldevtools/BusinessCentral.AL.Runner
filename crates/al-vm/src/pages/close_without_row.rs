//! The platform closes a page whose row it can no longer read (`read_page_again.rs` finds that out): `close_without_row` runs
//! `close_with` and settles what a refused or failed close leaves. The two paths that get here differ in what an error shows
//! (`RowGoneBy`). A page whose OnQueryClosePage answered false stays open without a row, and its next own action reads a row
//! again (`read_left_row_before_action`, `find_row_after_action`). Test names are those of codeunit "RC Close Tests", cited by
//! the assumption `testpage-row-reread`.

use super::state::RowGoneBy;
use super::*;

impl Session {
    /// OnQueryClosePage and OnClosePage run, then the page is not open any more (Del_Yes, Out_Yes, ViewDel_Yes). A false answer
    /// keeps the page open with empty values (Del_No, Sub_No, Ext_No). An error closes it: of OnQueryClosePage without
    /// OnClosePage and with its text as a message (Del_QueryErr), of OnClosePage as at `TestPage.Close()` (Del_CloseErr); by
    /// View neither is shown (ViewOut_QueryErr, ViewOut_CloseErr).
    pub(super) fn close_without_row(&mut self, st: &St, by: RowGoneBy) -> Result<(), Signal> {
        st.borrow_mut().close.row_gone(by);
        let (r, origin) = self.traced(st, |s| s.close_with(st, "Close", false, false));
        st.borrow_mut().close.row_gone_close_ended();
        if st.borrow().close.error() {
            self.mark_closed(st);
            return r.map(|_| ());
        }
        match r {
            Err(Signal::Error(e)) if origin.as_deref() == Some("onclosepage") => {
                self.mark_closed(st);
                match by {
                    RowGoneBy::OtherPage => Err(crate::pages::relation_lookup_close::close_page_error(&e)),
                    RowGoneBy::View => Ok(()),
                }
            }
            Err(e) => Err(e),
            Ok(_) => {
                if st.borrow().open {
                    let mut s = st.borrow_mut();
                    s.cursor = Cursor::None;
                    s.window.set_rows(Vec::new());
                    s.close.left_open_without_row();
                }
                Ok(())
            }
        }
    }

    /// Before an own action of a page `close_without_row` left open: the row it lost is read once more when its view holds rows
    /// (Del_No, Jump_No), not over an empty view (Filter_No). `true`: `st` is such a page.
    pub(super) fn read_left_row_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        let left = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::None && s.close.is_left_open_without_row()
        };
        if left && self.view_row_count(st)? > 0 {
            self.populate_current(st)?;
            // The page still shows no row while the action runs, and after one that fails.
            st.borrow_mut().close.left_open_without_row();
        }
        Ok(left)
    }

    /// After that action: the row nearest to the lost one is read, then found again with OnFindRecord(`=><`) (Del_No, Jump_No).
    /// Over an empty view only OnFindRecord and OnAfterGetCurrRecord run, on an empty Rec (Filter_No).
    pub(super) fn find_row_after_action(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().open || st.borrow().cursor != Cursor::None {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let nearest = Rc::new(RefCell::new(rec.borrow().clone()));
        nearest.borrow_mut().position = None;
        self.ret_used = true;
        if matches!(
            self.record_op(al_builtins::record_op::RecordOp::Find, &nearest, &mut [Value::Text("=><".into())])?,
            Value::Boolean(true)
        ) {
            rec.borrow_mut().fields = nearest.borrow().fields.clone();
            self.populate_current(st)?;
        }
        rec.borrow_mut().position = None;
        if self.nav_find(st, "=><")? {
            st.borrow_mut().cursor = Cursor::Row;
            self.populate_current(st)?;
        } else {
            let table = rec.borrow().table as usize;
            rec.borrow_mut().fields = self.initial_fields(table);
        }
        self.current_record_trigger(st, None)?;
        self.shown_refresh(st);
        Ok(())
    }
}
