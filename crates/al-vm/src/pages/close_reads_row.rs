//! The rows the pages of a tree read when the test closes it (al-runner issue 11726), and where BC's server stands.
//! Entry points: `row_read_again_at_close` (by `close_with`, before the close triggers run), `server_stands_elsewhere` (every
//! read at a close that depends on it).
//!
//! The rule (corpus PR 2848; assumption list-close-reads-row-again): the server stands on the row OnAfterGetRecord ran for last
//! (`PageState::agr_row`), or on no row when the client passed the blank new line since then (`PageState::agr_row_left`). At
//! the close, each page with a repeater whose cursor is on a stored row other than the server's reads that row once: the last
//! part first, the page itself last.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The name `row_read_again_at_close` leaves in `failed_trigger`: `page_close` wraps the error as one of OnClosePage.
pub(in crate::pages) const CLOSE_READ: &str = "close reads row";

impl Session {
    /// Whether BC's server stands on another row than `row`, the row page `st` shows, or on no row. No while
    /// OnAfterGetRecord has not run since the open (not measured).
    pub(in crate::pages) fn server_stands_elsewhere(st: &St, row: &[Value]) -> bool {
        let s = st.borrow();
        s.agr_row
            .as_ref()
            .is_some_and(|read| s.agr_row_left || !Self::same_key(read, row))
    }

    /// The test closes `st` with `action` (`test_close`: by `TestPage.Close()`, else by an action): `st` and its parts read
    /// their rows as the rule of this file says, before OnQueryClosePage (corpus-pr2848:"PGE List Tests"/GEmpty_Next `close`
    /// `GC`, corpus-pr2848:"PGE Part Tests"/ListGEmpty_PartSet `GB`). An error of the read of `st` itself at `Close()` comes out
    /// as one of OnClosePage (corpus-pr2848:"PGE List Tests"/GEmpty_ErrClose).
    ///
    /// Then a Cancel of a page variable in lookup mode reads the row `st` stands on once more, moved or not, with
    /// OnAfterGetCurrRecord (corpus PR 2848, cells List_Lookup_OpenOnly_Cancel `GA`, List_Lookup_Both_Next_Cancel `GB CB`).
    ///
    /// Not measured, so nothing is read, as before: `close_reads_unmeasured`, `row_to_read_at_close`, and a close that is not
    /// the test's own call (`close_with` asks only for those): after an error in a page handler, of a page its handler left
    /// open, by the page's code, and at the end of the test.
    pub(in crate::pages) fn row_read_again_at_close(
        &mut self,
        st: &St,
        action: &str,
        test_close: bool,
    ) -> Result<(), Signal> {
        let action = self.close_action(st, action);
        if !matches!(action.as_str(), "OK" | "Cancel" | "LookupOK" | "LookupCancel") {
            return Ok(());
        }
        let mut tree = vec![st.clone()];
        tree.extend(st.borrow().parts.iter().map(|(_, part)| part.clone()));
        if tree.iter().any(Self::close_reads_unmeasured) {
            return Ok(());
        }
        for page in tree.iter().rev() {
            let Some((at, stands_on)) = self.row_to_read_at_close(page)? else {
                continue;
            };
            if Self::server_stands_elsewhere(page, &stands_on) {
                assume(Assumption::ListCloseReadsRowAgain);
                let read = self.read_held_row(page, at);
                self.close_read_error(st, page, test_close, read)?;
            }
        }
        if action == "LookupCancel" && st.borrow().lookup_kind == LookupKind::Variable {
            if let Some((at, _)) = self.row_to_read_at_close(st)? {
                assume(Assumption::ListCloseReadsRowAgain);
                let read = self
                    .read_held_row(st, at)
                    .and_then(|()| self.page_trigger(st, "onaftergetcurrrecord", vec![]).map(drop));
                self.close_read_error(st, st, test_close, read)?;
            }
        }
        Ok(())
    }

    /// A page of the tree in a state no cell closes: an unsaved value, or a validation error of a control (after a `SetValue`
    /// BC refused, `Close()` reads nothing on the measured page: corpus:"LT RVR Tests"/Lines_SetValueQtyNotANumber_ValidationError
    /// `close` empty), or `CurrPage.Update` ran (`part_unsettled.rs` and `refill.rs` own a part's reads after it).
    fn close_reads_unmeasured(page: &St) -> bool {
        let s = page.borrow();
        s.dirty || s.updates_asked > 0 || !s.errors.is_empty()
    }

    /// The row page `page` with a repeater stands on, and its place in the rows the client holds, when the page has OnAfterGetRecord
    /// and the row is a stored one the page can read again. Not measured, so `None`:
    /// - an unsaved new row;
    /// - a row deleted or changed elsewhere since the page read it, and a row outside the rows the page holds;
    /// - a list whose open stepped back over the rows above its row (`PageState::window_held_above`): `held_above.rs` and
    ///   `held_above_quiet_close.rs` own its reads at the close;
    /// - a part hidden by a Visible expression.
    fn row_to_read_at_close(&mut self, page: &St) -> Result<Option<(usize, Vec<Value>)>, Signal> {
        let on_stored_row = {
            let s = page.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && s.window_held_above.is_none()
        };
        if !on_stored_row
            || !self.has_source(page)
            || !self.is_list(page)
            || !self.declares_or_ext_declares(page, "onaftergetrecord")
            || !self.page_view_has_rows(page)
        {
            return Ok(None);
        }
        let rec = self.page_rec(page);
        let stands_on = self.row_key(&rec)?;
        let held = page
            .borrow()
            .window
            .iter()
            .position(|row| Self::same_key(&row.key, &stands_on));
        let Some(at) = held else {
            return Ok(None);
        };
        let unchanged = self
            .stored_row(&rec)?
            .is_some_and(|stored| Self::same_values(&page.borrow().window[at].stored, &stored));
        Ok(unchanged.then_some((at, stands_on)))
    }

    /// What an error of the read of `page` at the close of `st` does.
    fn close_read_error(
        &mut self,
        st: &St,
        page: &St,
        test_close: bool,
        read: Result<(), Signal>,
    ) -> Result<(), Signal> {
        match read {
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
