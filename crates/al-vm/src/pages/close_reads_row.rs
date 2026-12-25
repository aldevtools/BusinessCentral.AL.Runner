//! The read a page with a repeater makes of its current row when the test closes it (al-runner issue 11726). Entry point:
//! `row_read_again_at_close` (by `close_with`, before the close triggers run).
//!
//! Measured in 299 cells with a close (corpus PR 2848; assumption list-close-reads-row-again): a List, a ListPart and a
//! Worksheet, by `TestPage.Close()` and by the OK of a page handler. The shapes it leaves on the earlier answer are named at
//! the function.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The name `row_read_again_at_close` leaves in `failed_trigger`: `page_close` wraps the error as one of OnClosePage.
pub(in crate::pages) const CLOSE_READ: &str = "close reads row";

impl Session {
    /// The test closes `st` with `action` (`test_close`: by `TestPage.Close()`, else by an action). When the cursor of a page with a
    /// repeater, `st` or one of its parts, stands on a stored row and OnAfterGetRecord ran last for another row
    /// (`PageState::agr_row`), the page reads the row it stands on again, before OnQueryClosePage
    /// (corpus-pr2848:"PGE List Tests"/GEmpty_Next `close` `GC`, corpus-pr2848:"PGE Part Tests"/ListGEmpty_PartSet `GB`). An
    /// error of that read at `Close()` comes out as one of OnClosePage (corpus-pr2848:"PGE List Tests"/GEmpty_ErrClose).
    ///
    /// The close reads as OK, Cancel or LookupCancel (`close_action`): a Cancel in lookup mode reads the row too
    /// (corpus:"ELK Empty Lookup Tests"/RunModal0_NonEmpty_NoFilter `H(..);L.AGR(..)` before `L.Close`).
    ///
    /// Not measured, so nothing is read, as before:
    /// - a close that reads as LookupOK, and every other action;
    /// - a page tree with an unsaved value, and a page on an unsaved new row;
    /// - a page tree on which `CurrPage.Update` ran (`part_unsettled.rs` and `refill.rs` own a part's reads after it);
    /// - a page tree that holds a validation error of a control: after a `SetValue` BC refused, `Close()` reads nothing on
    ///   the measured page (corpus:"LT RVR Tests"/Lines_SetValueQtyNotANumber_ValidationError `close` empty);
    /// - a row deleted or changed elsewhere since the page read it, and a row outside the rows the page holds;
    /// - a list whose open stepped back over the rows above its row (`PageState::window_held_above`): `held_above.rs` and
    ///   `held_above_quiet_close.rs` own its reads at the close;
    /// - a part hidden by a Visible expression;
    /// - two pages of the tree that would both read (which one reads first);
    /// - a close that is not the test's own call (`close_with` asks only for those): after an error in a page handler, of a
    ///   page its handler left open, by the page's code, and at the end of the test.
    ///
    /// Measured and not served: a Worksheet after First, Last, Previous and First reads its row although it read that row
    /// last (corpus-pr2848:"PGE Other Tests"/WorksheetGEmpty_First).
    pub(in crate::pages) fn row_read_again_at_close(
        &mut self,
        st: &St,
        action: &str,
        test_close: bool,
    ) -> Result<(), Signal> {
        if !matches!(self.close_action(st, action).as_str(), "OK" | "Cancel" | "LookupCancel") {
            return Ok(());
        }
        let mut tree = vec![st.clone()];
        tree.extend(st.borrow().parts.iter().map(|(_, part)| part.clone()));
        let unmeasured = |page: &St| {
            let s = page.borrow();
            s.dirty || s.updates_asked > 0 || !s.errors.is_empty()
        };
        if tree.iter().any(unmeasured) {
            return Ok(());
        }
        let mut reading = Vec::new();
        for page in tree {
            let on_stored_row = {
                let s = page.borrow();
                s.open && s.cursor == Cursor::Row && !s.draft && s.window_held_above.is_none()
            };
            if !on_stored_row || !self.has_source(&page) || !self.is_list(&page) {
                continue;
            }
            let stands_on = self.row_key(&self.page_rec(&page))?;
            let read_another_last = page
                .borrow()
                .agr_row
                .as_ref()
                .is_some_and(|read| !Self::same_key(read, &stands_on));
            if read_another_last && self.page_view_has_rows(&page) {
                reading.push((page, stands_on));
            }
        }
        let [(page, stands_on)] = reading.as_slice() else {
            return Ok(());
        };
        if !self.declares_or_ext_declares(page, "onaftergetrecord") {
            return Ok(());
        }
        let rec = self.page_rec(page);
        let held = page
            .borrow()
            .window
            .iter()
            .position(|row| Self::same_key(&row.key, stands_on));
        let Some(at) = held else {
            return Ok(());
        };
        let unchanged = self
            .stored_row(&rec)?
            .is_some_and(|stored| Self::same_values(&page.borrow().window[at].stored, &stored));
        if !unchanged {
            return Ok(());
        }
        assume(Assumption::ListCloseReadsRowAgain);
        match self.read_held_row(page, at) {
            Err(e @ Signal::Error(_)) if test_close && Rc::ptr_eq(page, st) => {
                self.pages.failed_trigger = Some((st.borrow().object, CLOSE_READ.to_string()));
                Err(e)
            }
            Err(Signal::Error(_)) => unsupported(
                "an error of OnAfterGetRecord in the read of the current row while a page closes by an action or in a part (not pinned)",
            ),
            other => other,
        }
    }
}
