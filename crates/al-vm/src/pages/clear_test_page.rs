//! `Clear` of a TestPage variable: the variable then holds a fresh, closed page (`al_builtins::native::values::clear` asks
//! `Ctx::clear_test_page`). One that is open or waits for `Trap()` is closed first.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageOp;

impl Session {
    /// `Clear` of a TestPage variable, or of a Page variable (`page_variable`), that holds `page`: the fresh, closed page of
    /// the same object the variable holds afterwards (corpus:"Test Page Editable Tests"/EditableBoundToPageVariable_FollowsTheRow).
    /// A page that is open, waits for Trap() or is a part of a host goes through `clear_test_page` first.
    /// `al_builtins::native::values::clear` did the first and last step itself before the page state moved to this crate
    /// (ADR-072 decision 3).
    ///
    /// An open page another variable still holds, which the test client closes as `TestPage.Close()` does
    /// (`closes_like_test_close`), assumption `held-host-closed-at-test-end`:
    /// - the TestPage variable cleared: `TestPage.Close()` at the `Clear`, an unsaved value or a new line with a key saved
    ///   first, and nothing at the end of the test (corpus-pr2432:"R2 H2 Clear" `ClearTP_view`, `_val`, `_key`);
    /// - the Page variable cleared, no unsaved change: the same, and `TestPage.Close()` after it raises "The TestPage is not
    ///   open." (`ClearPg_view`; "HR Held Host" S2 `var_open`, `var_close`);
    /// - the Page variable cleared, an unsaved change: the `Clear` only saves it, the TestPage stays open and the close events
    ///   run at the end of the test (`ClearPg_val`, `ClearPg_key`).
    ///
    /// The same page of type Card after a SetValue on it raised: the `Clear` of either variable runs nothing, the page stays
    /// as it is (the TestPage readable when the Page variable was cleared), and nothing runs at the end of the test
    /// (`ClearTP_raise`, `ClearPg_raise` on "R2 CardT" and "R2 CardN").
    pub(crate) fn cleared_test_page(
        &mut self,
        page: &al_builtins::page_handle::PageHandle,
        page_variable: bool,
    ) -> Result<al_builtins::page_handle::PageHandle, Signal> {
        let st = st_of(page);
        let object = st.borrow().object;
        if st.borrow().open && Rc::strong_count(st) > 1 && self.held_by_test_client(st) {
            let raised = st.borrow().set_value_raised;
            if raised && self.is_card(st) {
                assume(Assumption::HeldHostClosedAtTestEnd);
                return Ok(state::closed_page(object));
            }
            if !raised {
                if page_variable && st.borrow().dirty {
                    assume(Assumption::HeldHostClosedAtTestEnd);
                    self.save_record_now(st, PageOp::PageSaveRecord)?;
                } else {
                    self.close_held_host_in_clear(st)?;
                }
                return Ok(state::closed_page(object));
            }
        }
        let busy = {
            let s = st.borrow();
            s.open || s.trapping || s.host.is_some()
        };
        if busy {
            self.clear_test_page(st)?;
        }
        Ok(state::closed_page(object))
    }

    /// Closes an open TestPage without running anything and drops its trap, before `Clear` gives the variable a fresh page.
    ///
    /// Pinned: an open card cleared runs nothing, reading or closing the variable then raises TestPageNotOpened and OpenEdit
    /// runs OnInit again (corpus:"W2 Init Tests"/Clear_OpenTestPage, pages/lifecycle/
    /// corpus:"LT PgVar Tests"/TestPageVar_ClearClosedOpenAndReopen, corpus:"LT AN TestPage Tests"/An10_ClearPartTestPage
    /// An10_ClearPartTestPage for a ListPart opened by OpenView); a trapping one cleared does not catch the next Page.Run, which
    /// then has no handler (corpus:"W2 Init Tests"/Clear_OpenTestPage, corpus:"W2 Init Tests"/Clear_TrappingTestPage).
    ///
    /// Not pinned, refused: a page that declares OnQueryClosePage or OnClosePage (none of those pages does), one with an unsaved
    /// value, a modal or trapped page, a page with parts, and a part of a host.
    pub(crate) fn clear_test_page(&mut self, st: &St) -> Result<(), Signal> {
        let (open, unpinned) = {
            let s = st.borrow();
            (
                s.open,
                s.host.is_some() || (s.open && (s.dirty || s.modal || s.caught_by_trap || !s.parts.is_empty())),
            )
        };
        if unpinned
            || (open
                && ["onqueryclosepage", "onclosepage"]
                    .iter()
                    .any(|t| self.declares_or_ext_declares(st, t)))
        {
            return Err(Signal::Unsupported(
                "Clear of a TestPage that is open, trapping or a part (not pinned)".into(),
            ));
        }
        if st.borrow().trapping {
            st.borrow_mut().trapping = false;
            self.pages.traps.retain(|t| !Rc::ptr_eq(t, st));
        }
        if open {
            self.mark_closed(st);
        }
        Ok(())
    }
}
