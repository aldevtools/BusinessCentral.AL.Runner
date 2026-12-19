//! An error that leaves OnNewRecord while a page the test opened with OpenEdit lands on its blank row (corpus PR 2359, file
//! pages/newrecord-error/NreOpenModes.al, and the corpus branch p1218-blank-row-editable, tests/al-language/pages/newrecord-blank-row,
//! al-runner issue 6924), assumption `open-edit-new-record-error`.
//!
//! Two steps, both measured. Step S, the landing: OpenEdit of an editable top-level page whose view shows no row lands on a blank
//! row and runs OnNewRecord. Main's own for a repeater that is not read-only (a List twice at the open, a Card once at the open
//! and once more at the First() that follows), and `repeater_new_line.rs` for a repeater whose Editable is false after OnOpenPage
//! (once; the repeater's Editable decides only whether a second run follows). Step B, the boundary: an error that leaves OnNewRecord
//! during that landing does not come out of OpenEdit. It becomes the last error (`GetLastErrorText`, code `Dialog:TargetInvocation`,
//! kept through Close until `ClearLastError`), the landing ends there, the page stays open and shows no row, and First() answers No.
//! Why the view is empty, the page's properties and type, and the body of the trigger (the measured raise is nested in a
//! SingleInstance codeunit that changed globals) are not read.
//!
//! Six gates, each one line below (`open_edit_new_record_error`, `refuse_after_held_landing`): 1 the boundary (the test's own
//! OpenEdit, top-level, not modal, not a lookup, the first landing of the open or the First of a Card on its blank record);
//! 2 the source (the page's own OnNewRecord trigger: `Landing::NewRecordFailed`); 3 the error code `Dialog`; 4 no database write
//! since the landing began; 5 the frame after the raise (`new_record_frame_measured`: no OnAfterGetCurrRecord of an extension or a
//! subscriber, none of the page's own except on a Worksheet, no OnNewRecordEvent subscriber, no page extension OnNewRecord, no part control);
//! 6 the state after (`landing_error_held`: First, Next and Close are served; Next answers No: corpus branch p1218-blank-row-editable SEQ cells). A
//! shape that fails a gate keeps main's refusal.
//!
//! Still to measure (the entry's text): an error of another kind (TestField at OpenEdit raises FormAbort, an error at OpenNew
//! raises FormAbort too: both measured, not served), a database write before the raise, what the blank record holds after the held
//! error (a field assigned before the raise, SetValue, New, an action), the same error at a landing that is not the open, at a modal
//! or a lookup open, at OpenView.
use super::*;
use crate::pages::blank_record::NoRow;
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

    /// Whether error `e` of the page's OnNewRecord, raised while `st` landed on its blank row at the open, ends the open with
    /// `Page <name> has to close.` instead of becoming the last error: a TestField (corpus branch p1218-blank-row-editable
    /// T_W_E5 and the other page shapes, trail `Init;Open;New`, no OnQueryClosePage or OnClosePage). Gates 1, 4 and 5 as above;
    /// gate 3 is the error code `TestField`. Only the open's own landing: a Card's First() that lands again keeps main's refusal.
    pub(super) fn open_edit_new_record_abort(
        &self,
        st: &St,
        e: &al_builtins::native::AlError,
        writes: (i64, u64),
    ) -> bool {
        let at_open_edit = {
            let s = st.borrow();
            s.test_open_edit() && !s.lookup && s.open_read
        };
        at_open_edit && e.code == "TestField" && self.write_mark() == writes && self.new_record_frame_measured(st)
    }

    /// The error that ends the open of `open_edit_new_record_abort`: `Page <name> has to close.`, code `FormAbort:TestField`. The
    /// text is measured for a page without a Caption only (`page_close_for_permission` names the Caption when there is one).
    pub(super) fn new_record_form_abort(&self, st: &St) -> Signal {
        let object = st.borrow().object as usize;
        let has_caption = self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"));
        if has_caption {
            return Signal::Unsupported("TestField in OnNewRecord at the open of a page with a Caption (the text of `Page <name> has to close.` is measured without one)".into());
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenEditNewRecordError);
        match self.page_close_for_permission(object) {
            Signal::Error(mut abort) => {
                abort.code = "FormAbort:TestField".into();
                Signal::Error(abort)
            }
            other => other,
        }
    }

    /// Gate 5: the frames that would run after the held error are the ones the cells measured. No OnAfterGetCurrRecord of a page
    /// extension or a subscriber, no OnNewRecordEvent subscriber, no OnNewRecord of a page extension, no part control. The
    /// page's own OnAfterGetCurrRecord only on a Worksheet (corpus branch p1218-blank-row-editable T_W_E0_Agcr, T_W_E5_Agcr:
    /// it runs after each OnNewRecord that returned, and not after one that raised). A hidden or visible system part and
    /// `CurrPage.Update` in OnOpenPage change nothing there (T_W_E5_PartH, _PartV, _UpdA, _UpdB); the page lowers no system part.
    pub(super) fn new_record_frame_measured(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ext_declares = |name: &str| page.ext_triggers.iter().any(|(n, ..)| n == name);
        let own_curr_record = page.triggers.iter().any(|(n, _)| n == "onaftergetcurrrecord");
        let worksheet = engine.object_facts[object].page_type == Some(al_ir::PageType::Worksheet);
        st.borrow().parts.is_empty()
            && !page.controls.iter().any(|c| c.kind == ir::ControlKind::Part)
            && (worksheet || !own_curr_record)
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
            s.test_open_edit() && !s.lookup && s.no_row.shows_blank() && s.cursor == Cursor::None
        };
        on_blank && self.is_card(st) && self.new_record_frame_measured(st)
    }

    /// The First() of `card_first_lands_again`: lands on the blank record again (an error of OnNewRecord is held as at the open)
    /// and answers No. `None`: not the measured shape.
    pub(in crate::pages) fn first_on_blank_card(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        if !self.card_first_lands_again(st) {
            return Ok(None);
        }
        let held = self.land_on_new_line_over_empty_view(st, true)?;
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.no_row = if held { NoRow::Held } else { NoRow::Blank };
        }
        // The second landing of a Card's open is itself unpinned (main answers No without running OnNewRecord again; corpus PR 2359
        // Card_OpenEdit is the only measure), so every run through it is flagged, quiet or raising.
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenEditNewRecordError);
        Ok(Some(false))
    }

    /// Gate 6: after an error of OnNewRecord was held (`PageState::landing_error_held`), the cells measure First, Next, Close,
    /// New and a SetValue (corpus branch p1218-blank-row-editable SEQ cells): New raises the insert-denied error (`new_record`),
    /// SetValue raises `The row does not exist on the TestPage.` Any other call of the test on the page is refused; `call` is the
    /// test's call (`note_test_call`).
    pub(in crate::pages) fn refuse_after_held_landing(&self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        if st.borrow().no_row != NoRow::Held {
            return Ok(());
        }
        match call {
            None | Some(TestCall::Page(PageMethod::First | PageMethod::Next | PageMethod::Close | PageMethod::New)) => {
                Ok(())
            }
            Some(TestCall::Write(_)) => Err(crate::pages::row_not_found()),
            Some(_) => unsupported(
                "a call on a page after the error of its OnNewRecord was held at the open (only First, Next, Close, New and SetValue are measured; what the blank record holds afterwards is not)",
            ),
        }
    }
}
