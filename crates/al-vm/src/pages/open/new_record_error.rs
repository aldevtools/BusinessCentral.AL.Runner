//! What the test does on a page after the error of its OnNewRecord was held, until phase 3 of the design (calls on the blank record,
//! handoffs/redesign-10950-1218.md) moves it into `pages/blank_record.rs`: the First of a Card that stands on its blank record
//! (`first_on_blank_card`, gates 1 and 5) and the refusal of every call but First, Next, Close, New and SetValue
//! (`refuse_after_held_landing`). The held error itself (R13) and the abort (R14) are `blank_record.rs` `land_blank_record`.
use super::*;
use crate::pages::blank_record::NoRow;
use crate::pages::pinned_shape::TestCall;
use al_builtins::page_op::PageMethod;

impl Session {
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
        let held = self.land_blank_record(st)?;
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.no_row = if held { NoRow::Held } else { NoRow::Blank };
        }
        // The second landing of a Card's open is itself unpinned (main answers No without running OnNewRecord again; corpus PR 2359
        // Card_OpenEdit is the only measure), so every run through it is flagged, quiet or raising.
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordErrorHeld);
        Ok(Some(false))
    }

    /// After an error of OnNewRecord was held (`NoRow::Held`), the cells measure First, Next, Close, New, a SetValue and the read of a
    /// Rec field's Value and Editable (corpus branch p1218-blank-row-r5 T_C_5.al:367 `o.id`, `o.name`, `o.edId`): the blank record reads
    /// blank and not editable. New raises the insert-denied error (`new_record`), SetValue raises `The row does not exist on the
    /// TestPage.` Any other call of the test on the page is refused; `call` is the test's call (`note_test_call`), `target` the control
    /// it went to. Phase 3 of the design moves this into `blank_record.rs`.
    pub(in crate::pages) fn refuse_after_held_landing(
        &self,
        st: &St,
        call: Option<TestCall>,
        target: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        if st.borrow().no_row != NoRow::Held {
            return Ok(());
        }
        let rec_field = match target {
            Some(ControlTarget::Control(i)) => self.control_field(st, *i).is_some(),
            _ => false,
        };
        match call {
            None | Some(TestCall::Page(PageMethod::First | PageMethod::Next | PageMethod::Close | PageMethod::New)) => {
                Ok(())
            }
            Some(TestCall::Read | TestCall::Other(PageMethod::Editable)) if rec_field => Ok(()),
            Some(TestCall::Write(_)) => Err(crate::pages::row_not_found()),
            Some(_) => unsupported(
                "a call on a page after the error of its OnNewRecord was held at the open (only First, Next, Close, New, SetValue and the read of a record field are measured; what the blank record holds afterwards is not)",
            ),
        }
    }
}
