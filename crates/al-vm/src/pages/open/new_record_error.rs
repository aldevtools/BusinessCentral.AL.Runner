//! An error that leaves OnNewRecord while a page the test opened with OpenEdit lands on its blank row (corpus PR 2359, file
//! pages/newrecord-error/NreOpenModes.al, al-runner issue 6924), assumption `open-edit-new-record-error`.
//!
//! Two steps, both measured. Step S, the landing, is main's own (`landing.rs`): OpenEdit of an editable top-level page whose view
//! shows no row lands on a blank row and runs OnNewRecord; a List lands twice at the open, a Card once at the open and once more
//! at the First() that follows. Step B, the boundary: an error that leaves OnNewRecord during that landing does not come out of
//! OpenEdit. It becomes the last error (`GetLastErrorText`, kept through Close until `ClearLastError`), the landing ends there,
//! the page stays open and shows no row, and First() answers No. Why the view is empty, the page's properties and type, and the
//! body of the trigger (the measured raise is nested in a SingleInstance codeunit that changed globals) are not read.
//!
//! Six gates, each one line below (`open_edit_new_record_error`, `refuse_after_held_landing`): 1 the boundary (the test's own
//! OpenEdit, top-level, not modal, not a lookup, the first landing of the open or the First of a Card on its blank record);
//! 2 the source (the page's own OnNewRecord trigger: `Landing::NewRecordFailed`); 3 the error code `Dialog`; 4 no database write
//! since the landing began; 5 the frame after the raise (no OnAfterGetCurrRecord on the page, an extension or a subscriber, no
//! OnNewRecordEvent subscriber, no page extension OnNewRecord, no part); 6 the state after (`landing_error_held`: only First and
//! Close are served). A shape that fails a gate keeps main's refusal.
//!
//! Still to measure (the entry's text): whether OnAfterGetCurrRecord, an OnNewRecordEvent subscriber or a page extension's
//! OnNewRecord runs after the held error, an error of another kind (TestField, a failed Get, Evaluate, ErrorInfo), a database
//! write before the raise, what the blank record holds after the held error (a field assigned before the raise, SetValue, Next,
//! an action), a page with parts, the same error at a landing that is not the open, at a modal or a lookup open.
use super::*;
use crate::pages::pinned_shape::TestCall;
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether error `e` of the page's OnNewRecord, raised while `st` landed on its blank row, is held as the last error.
    /// `writes` is the write mark before the landing.
    pub(super) fn open_edit_new_record_error(
        &self,
        st: &St,
        e: &al_builtins::native::AlError,
        writes: (i64, u64),
    ) -> bool {
        let top_level_open_edit = {
            let s = st.borrow();
            s.test_open_edit() && !s.lookup
        };
        top_level_open_edit // gate 1
            && e.code == "Dialog" // gate 3
            && self.write_mark() == writes // gate 4
            && self.new_record_frame_measured(st) // gate 5
    }

    /// Gate 5: the frames that would run after the held error are the ones the cells measured: none. No OnAfterGetCurrRecord
    /// (page, page extension, subscriber), no OnNewRecordEvent subscriber, no OnNewRecord of a page extension, no part.
    fn new_record_frame_measured(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ext_declares = |name: &str| page.ext_triggers.iter().any(|(n, ..)| n == name);
        st.borrow().parts.is_empty()
            && !page.triggers.iter().any(|(n, _)| n == "onaftergetcurrrecord")
            && !ext_declares("onaftergetcurrrecord")
            && !ext_declares("onnewrecord")
            && !engine.events.is_subscribed(object, "onnewrecordevent")
            && !engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
    }

    /// The First() of a Card the test opened with OpenEdit that still stands on the blank record it landed on at the open: the
    /// landing runs once more (corpus PR 2359 Card_OpenEdit `OnOpenPage;OnNewRecord;open;OnNewRecord;first=No`). Gate 1 and gate 5.
    pub(in crate::pages) fn card_first_lands_again(&mut self, st: &St) -> bool {
        let on_blank = {
            let s = st.borrow();
            s.test_open_edit() && !s.lookup && s.blank_on_open && s.cursor == Cursor::None
        };
        on_blank && self.is_card(st) && self.new_record_frame_measured(st)
    }

    /// The First() of `card_first_lands_again`: lands on the blank record again (an error of OnNewRecord is held as at the open)
    /// and answers No. `None`: not the measured shape.
    pub(in crate::pages) fn first_on_blank_card(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        if !self.card_first_lands_again(st) {
            return Ok(None);
        }
        self.land_on_new_line_over_empty_view(st, true)?;
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.blank_on_open = true;
        }
        // The second landing of a Card's open is itself unpinned (main answers No without running OnNewRecord again; corpus PR 2359
        // Card_OpenEdit is the only measure), so every run through it is flagged, quiet or raising.
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenEditNewRecordError);
        Ok(Some(false))
    }

    /// Gate 6: after an error of OnNewRecord was held (`PageState::landing_error_held`), only First and Close are measured. Any
    /// other call of the test on the page is refused; `call` is the test's call (`note_test_call`).
    pub(in crate::pages) fn refuse_after_held_landing(&self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let measured = matches!(call, None | Some(TestCall::Page(PageMethod::First | PageMethod::Close)));
        if st.borrow().landing_error_held && !measured {
            return unsupported(
                "a call on a page after the error of its OnNewRecord was held at the open (only First and Close are measured; what the blank record holds afterwards is not)",
            );
        }
        Ok(())
    }
}
