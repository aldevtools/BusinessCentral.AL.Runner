//! FindFirstField, FindNextField and FindPreviousField on a TestPage: the search over the rows, the move back after a miss, and
//! what BC shows when the row the page stood on was deleted while the page was open.

use super::*;
use crate::pages::blank_record::NoRow;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// `FindFirstField` / `FindNextField` / `FindPreviousField`: walks the rows of the view from the
    /// first row, the row after the current one, or the row before it, and stops on the first row
    /// whose control shows `value`. The Variant is type-sensitive: a Text never matches an Integer
    /// field (corpus:"Test Page Advanced"/Page_FindPreviousField_StringValue_DoesNotMatchIntegerField Page_FindPreviousField_StringValue_*). After a
    /// miss the runner moves back to the row the search started from.
    pub(super) fn page_find_field(&mut self, st: &St, how: PageMethod, args: &mut [Value]) -> Result<Value, Signal> {
        if !self.has_source(st) {
            return unsupported(format!("{how} on a page without a source table"));
        }
        let Some(Value::TestControl(c)) = args.first() else {
            return unsupported(format!("{how} without a control"));
        };
        let ControlTarget::Control(idx) = control_of(c).target else {
            return unsupported(format!("{how} on a built-in control"));
        };
        let wanted = args.get(1).cloned().unwrap_or(Value::Null);
        let result_used = self.pages.result_used;
        let origin = self.row_key(&self.page_rec(st))?;
        let deleted = self.find_origin_deleted(st)?;
        let (first_step, step) = match how {
            PageMethod::FindFirstField => (PageMethod::First, PageMethod::Next),
            PageMethod::FindNextField => (PageMethod::Next, PageMethod::Next),
            _ => (PageMethod::Previous, PageMethod::Previous),
        };
        let mut at = self.page_move(st, first_step)?;
        // A search that had no row to look at (FindPreviousField on the first row) raises nothing (misc/lt-probes-needed-3/
        // corpus:"LT PnC TestPage Validation"/FindField_MissWithUnusedResult `previous`).
        let searched = matches!(at, Value::Boolean(true));
        while matches!(at, Value::Boolean(true)) {
            let here = self.control_value(st, idx)?;
            if Self::variant_matches(&here, &wanted) {
                return Ok(Value::Boolean(true));
            }
            at = self.page_move(st, step)?;
        }
        let mut key = origin;
        // The runner's own move, not a statement of the test: a miss answers false.
        self.with_page_result_used(true, |s| s.page_go_to_key(st, &mut key))?;
        let mut raises = searched;
        if let Some(held) = deleted {
            raises |= how == PageMethod::FindFirstField;
            self.find_miss_after_delete(st, how, held, searched)?;
        }
        // A Find...Field whose result is not used raises when no row carries the value
        // (corpus:"Test Page Platform Src Tests"/MissingValueRaisesRowDoesNotExist, the whole message; pages/controls/W2FindFieldAssign.al:
        // FindNextField_MissWithResultUnused and FindPreviousField_MissWithResultUnused, BC 27.5 and 29.0).
        if !result_used && raises {
            return Err(error_code("The row does not exist on the TestPage.", "TestRowNotFound"));
        }
        Ok(Value::Boolean(false))
    }

    /// The row on screen, when the measured shape holds and the table no longer has it under its key, deleted or renamed: a
    /// [`MissPage`](super::gotokey_find::MissPage) without parts and without extension triggers (BC shows other rows with
    /// them, al-runner issue 11846), opened to view or to edit, not a temporary source, standing on an unchanged row
    /// (assumption find-field-origin-deleted).
    fn find_origin_deleted(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let standing = {
            let s = st.borrow();
            let mode = matches!(s.mode, PageMode::View | PageMode::Edit);
            mode && s.cursor == Cursor::Row && !s.draft && !s.dirty
        };
        let measured = self
            .miss_page(st)
            .is_some_and(|p| !p.parts && !p.ext_row_triggers);
        let rec = self.page_rec(st);
        if !(standing && measured && !rec.borrow().temporary) {
            return Ok(None);
        }
        if self.stored_row(&rec)?.is_some() {
            return Ok(None);
        }
        let held = rec.borrow().fields.to_vec();
        Ok(Some(held))
    }

    /// What BC shows after a miss when the row the page stood on is deleted (assumption find-field-origin-deleted).
    fn find_miss_after_delete(
        &mut self,
        st: &St,
        how: PageMethod,
        held: Vec<Value>,
        searched: bool,
    ) -> Result<(), Signal> {
        let list = self.is_list(st);
        // A list with no new line: opened to view, not editable, or taking no insert
        // (corpus-pr2779:"LT FFD Find Locked Pages"/ReadOnlyList_FindFirstField_Miss).
        let view = st.borrow().mode == PageMode::View || self.miss_page(st).is_some_and(|p| p.locked);
        if !searched {
            // A list with no new line keeps the row on screen; a card and a list with one show none.
            if how == PageMethod::FindFirstField {
                let keeps = list && view;
                // Used on a list that keeps the row, this is main's answer: no mark
                // (corpus-pr2779:"LT FFD Find List View"/FindFirstField_Nothing_Used).
                if !(keeps && self.pages.result_used) {
                    assume(Assumption::FindFieldOriginDeleted);
                }
                if !keeps {
                    st.borrow_mut().set_no_row(NoRow::Blank);
                }
            }
            return Ok(());
        }
        if list {
            // A forward search of a list opened to edit ends on the new line, which shows no row.
            if view || how == PageMethod::FindPreviousField {
                assume(Assumption::FindFieldOriginDeleted);
                self.page_rec(st).borrow_mut().fields = held.into();
                st.borrow_mut().cursor = Cursor::Row;
                return self.populate_current(st);
            }
            return Ok(());
        }
        // Forward searches already stop on the last row (corpus-pr2779:"LT FFD Find Card View"/FindFirstField_Miss_Stmt; no mark, main
        // answers the same, as for a list opened to edit).
        if how == PageMethod::FindPreviousField {
            assume(Assumption::FindFieldOriginDeleted);
            self.with_page_result_used(true, |s| s.page_move(st, PageMethod::Last))?;
        }
        Ok(())
    }
}
