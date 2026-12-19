//! What the test does on a page after the error of its OnNewRecord was held, until phase 3 of the design (calls on the blank record,
//! handoffs/redesign-10950-1218.md) moves it into `pages/blank_record.rs`: the refusal of every call but First, Next, Close, New
//! and SetValue (`refuse_after_held_landing`). The held error itself (R13) and the abort (R14) are `blank_record.rs` `land_blank_record`.
use super::*;
use crate::pages::blank_record::NoRow;
use crate::pages::pinned_shape::TestCall;
use al_builtins::page_op::PageMethod;

impl Session {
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
