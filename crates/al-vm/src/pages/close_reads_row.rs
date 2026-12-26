//! The rows the pages of a tree read when the test closes it (al-runner issue 11726), and where BC's server stands.
//! Entry points: `row_read_again_at_close` (by `close_with`, before the close triggers run), `lookup_cancel_reads` (by
//! `cancel_reads`, before the close), `server_stands_elsewhere` (the reads of this file; the older part reads at a close look at `agr_row` only).
//!
//! The rule (corpus PR 2848; assumption list-close-reads-row-again): the server stands on the row OnAfterGetRecord ran for last
//! (`PageState::agr_row`), or on no row when the client passed the blank new line since then (`PageState::agr_row_left`). At
//! the close, each page with a repeater whose cursor is on a stored row other than the server's reads that row once: the last
//! part first, the page itself last.

use super::relation_lookup_close::closing_error;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unpinned_error;

impl Session {
    /// Whether BC's server stands on another row than `row`, the row page `st` shows, or on no row: the client passed the
    /// new line since the last read, also when no row was read before it (corpus PR 2848, cell
    /// Empty_List_Edit_NewRowSaved_Close `GN`). No while OnAfterGetRecord has not run and the client passed no new line (not
    /// measured).
    pub(in crate::pages) fn server_stands_elsewhere(st: &St, row: &[Value]) -> bool {
        let s = st.borrow();
        s.agr_row_left || s.agr_row.as_ref().is_some_and(|read| !Self::same_key(read, row))
    }

    /// The test closes `st` with `action` (`test_close`: by `TestPage.Close()`, else by an action): `st` and its parts read
    /// their rows as the rule of this file says, before OnQueryClosePage (corpus-pr2848:"PGE List Tests"/GEmpty_Next `close`
    /// `GC`, corpus-pr2848:"PGE Part Tests"/ListGEmpty_PartSet `GB`).
    ///
    /// Not measured, so nothing is read, as before: `close_reads_unmeasured`, `row_to_read_at_close`, and a close that is not
    /// the test's own call (`close_with` asks only for those): after an error in a page handler, of a page its handler left
    /// open, by the page's code, and at the end of the test.
    pub(in crate::pages) fn row_read_again_at_close(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        let action = self.close_action(st, action);
        if !matches!(action.as_str(), "OK" | "Cancel" | "LookupOK" | "LookupCancel") {
            return Ok(());
        }
        for page in Self::close_reads_tree(st).iter().rev() {
            if let Some((at, stands_on)) = self.row_to_read_at_close(page)? {
                self.read_row_server_left(st, page, at, &stands_on, false)?;
            }
        }
        Ok(())
    }

    /// `Cancel().Invoke()` of a page variable in lookup mode reads the row of every page once more, moved or not, with
    /// OnAfterGetCurrRecord: the first part first, the page itself last, each after the read of the rule. `Close()` in lookup
    /// mode does not (corpus PR 2848, cells List_Lookup_OpenOnly_Cancel `GA`, List_Lookup_Both_Next_Cancel `GB CB`,
    /// SheetHost_Lookup_OpenOnly_Cancel `GA HA gH1`, TwoParts_Lookup_LinesNext_Cancel `GB GB HA`, List_Lookup_Next_Close `GB`).
    pub(in crate::pages) fn lookup_cancel_reads(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().lookup_kind != LookupKind::Variable || self.close_action(st, "Cancel") != "LookupCancel" {
            return Ok(());
        }
        let mut tree = Self::close_reads_tree(st);
        if !tree.is_empty() {
            tree.rotate_left(1);
        }
        for page in &tree {
            let Some((at, stands_on)) = self.row_to_read_at_close(page)? else {
                continue;
            };
            self.read_row_server_left(st, page, at, &stands_on, true)?;
            assume(Assumption::ListCloseReadsRowAgain);
            let read = self
                .read_held_row(page, at)
                .and_then(|()| self.curr_record_trigger(page));
            self.close_read_ends(st, read, true)?;
        }
        Ok(())
    }

    /// `st` and its parts, `st` first; empty when a page of the tree is in a state no cell closes.
    fn close_reads_tree(st: &St) -> Vec<St> {
        let mut tree = vec![st.clone()];
        tree.extend(st.borrow().parts.iter().map(|(_, part)| part.clone()));
        if tree.iter().any(Self::close_reads_unmeasured) {
            tree.clear();
        }
        tree
    }

    /// The rule for one page of the tree of `st`: it reads the row it stands on when the server stands elsewhere.
    fn read_row_server_left(
        &mut self,
        st: &St,
        page: &St,
        at: usize,
        stands_on: &[Value],
        lookup_cancel: bool,
    ) -> Result<(), Signal> {
        if !Self::server_stands_elsewhere(page, stands_on) {
            return Ok(());
        }
        assume(Assumption::ListCloseReadsRowAgain);
        let read = self.read_held_row(page, at);
        self.close_read_ends(st, read, lookup_cancel)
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

    /// An error of a read at the close of `st` closes the page without its close triggers. It comes out as an error of
    /// OnClosePage does, at `Close()`, at an action and in a part (corpus-pr2848:"PGE List Tests"/GEmpty_ErrClose, corpus PR
    /// 2848, cells Err_List_Modal_Next_OK, Err_Part_Next_Close, Err_Part_Modal_Next_OK, Err_TestField_Next_Close); at a
    /// Cancel in lookup mode with its own text and the code ClientPageAbort:FormAbort (cells Err_List_Lookup_OpenOnly_Cancel,
    /// Err_Lookup_Next_Cancel). Measured for `Error` and `TestField` (not at a Cancel in lookup mode); another error's text and
    /// code cannot be read.
    fn close_read_ends(&mut self, st: &St, read: Result<(), Signal>, lookup_cancel: bool) -> Result<(), Signal> {
        let Err(Signal::Error(e)) = read else {
            return read;
        };
        self.mark_closed(st);
        Err(match (e.code.as_str(), lookup_cancel) {
            ("Dialog" | "TestField", false) => closing_error(&e.message),
            ("Dialog", true) => error_code(e.message, "ClientPageAbort:FormAbort"),
            _ => Signal::Error(Box::new(unpinned_error())),
        })
    }
}
