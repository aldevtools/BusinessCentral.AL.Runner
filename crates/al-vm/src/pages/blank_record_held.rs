//! The errors of a blank-record landing and the test's calls on a page that holds one (al-runner issue 6924, corpus PR 2392 and
//! corpus PR 2401; assumptions `new-record-error-held`, `new-record-abort`). `blank_record.rs` owns the state
//! (`NoRow`) and the landing; this module owns what an error of OnNewRecord does (`hold_or_abort`, `open_new_draft`) and what the
//! test can call while the error is held (`call_on_held`, `blank_field_editable`).
use super::blank_record::{Cause, NoRow};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// What an error `e` of the landing's OnNewRecord does, by the facts the cells measure: the page's own trigger raised it (not an
    /// extension's: the frame ends at the page's body) and `serve`, the gate `blank_row_measured`.
    /// `Dialog` (`Error(text)`, `Error('')`, `Error(ErrorInfo)`): held, the open succeeds, the code is `Dialog:TargetInvocation`
    /// (TestBlankRowWorksheetEditableLiteralFalse ErrorText cells, BRY *_ErrorText_*). `TestField` at the open ends the page: the
    /// test's OpenEdit raises `Page <name> has to close.` with the code `FormAbort:TestField`, RunModal raises the TestField error
    /// with the code `ClientPageAbort:FormAbort`. A TestField after a filter or on First, a page with a Caption and every other
    /// route keep main's refusal (the cells end the test there, nothing is assertable).
    pub(super) fn hold_or_abort(
        &mut self,
        st: &St,
        cause: Cause,
        serve: bool,
        e: Box<al_builtins::native::AlError>,
    ) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let own = self.own_new_record_failed(st);
        if !(serve && own) {
            return Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false);
        }
        let (modal, page_run, test_page) = {
            let s = st.borrow();
            (
                s.modal,
                s.page_run.is_some(),
                s.opened_by_test && !s.lookup && s.host.is_none(),
            )
        };
        match e.code.as_str() {
            "Dialog" => {
                let mut e = *e;
                e.code = "Dialog:TargetInvocation".into();
                self.hold_error(e)?;
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordErrorHeld);
                Ok(true)
            }
            "TestField" if cause == Cause::Open && modal && !page_run => {
                let mut abort = *e;
                abort.code = "ClientPageAbort:FormAbort".into();
                Err(self.abort_landing(st, Signal::Error(Box::new(abort))))
            }
            "TestField" if cause == Cause::Open && test_page && !modal && !self.has_caption(object) => {
                match self.page_close_for_permission(object) {
                    Signal::Error(mut abort) => {
                        abort.code = "FormAbort:TestField".into();
                        Err(self.abort_landing(st, Signal::Error(abort)))
                    }
                    other => Err(other),
                }
            }
            _ => Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false),
        }
    }

    /// What an error `e` raised anywhere in the landing of `blank-record-key-filter` does: a key field's OnValidate, OnNewRecord,
    /// OnAfterGetCurrRecord or a subscriber of theirs. Main ran none of them, so a code or route no cell measures keeps main's
    /// answer: the page opens and no error is seen.
    /// - `Dialog` and `DB:RecordNotFound`, every route: held. The open succeeds and the error is the last error.
    /// - `TestField`, a division by zero, `FieldError`: under RunModal the open raises it. The first two leave as
    ///   `ClientPageAbort:FormAbort` and no close trigger runs.
    pub(super) fn hold_key_filter_error(
        &mut self,
        st: &St,
        e: Box<al_builtins::native::AlError>,
    ) -> Result<(), Signal> {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BlankRecordKeyFilter);
        let run_modal = {
            let s = st.borrow();
            s.modal && s.page_run.is_none()
        };
        let mut e = *e;
        match e.code.as_str() {
            "Dialog" => {
                e.code = "Dialog:TargetInvocation".into();
                self.hold_error(e)
            }
            "DB:RecordNotFound" => self.hold_error(e),
            "TestField" | "AL:DivideByZero" if run_modal => {
                e.code = "ClientPageAbort:FormAbort".into();
                self.mark_closed(st);
                Err(Signal::Error(Box::new(e)))
            }
            "NCLCSRTS:TableErrorStr" if run_modal => {
                self.mark_closed(st);
                Err(Signal::Error(Box::new(e)))
            }
            _ => Ok(()),
        }
    }

    /// The page is gone: no close trigger runs.
    pub(super) fn abort_landing(&mut self, st: &St, abort: Signal) -> Signal {
        self.mark_closed(st);
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewRecordAbort);
        abort
    }

    /// TestPage.OpenNew: the draft's OnNewRecord. Over an empty view an error with the code Dialog or TestField from the page's own
    /// trigger ends the page: `Page New - <page name> has to close.`, the code `FormAbort:` and the error's own code, no close
    /// trigger (TestBlankRow*PageEditableFalse aside, the `AeNew_err_s0` cells of every page type but a Worksheet, whose OpenNew
    /// main already refuses). A page outside `blank_row_measured` (a part, a filter on another type), with a Caption, a temporary source and a view with rows keep main's raw error (the text is
    /// measured without a caption, on a stored source, over no row).
    pub(in crate::pages) fn open_new_draft(&mut self, st: &St, view_empty: bool) -> Result<(), Signal> {
        self.pages.failed_trigger = None;
        match self.start_draft(st, false) {
            Err(Signal::Error(e))
                if view_empty
                    && matches!(e.code.as_str(), "Dialog" | "TestField")
                    && self.own_new_record_failed(st)
                    && self.blank_row_measured(st)
                    && !self.page_property_true(st, "SourceTableTemporary")
                    && !self.has_caption(st.borrow().object as usize) =>
            {
                let name = self.engine.program.objects.heads()[st.borrow().object as usize]
                    .name
                    .clone();
                let abort = Signal::Error(Box::new(al_builtins::native::AlError {
                    message: format!("Page New - {name} has to close."),
                    code: format!("FormAbort:{}", e.code),
                    ..Default::default()
                }));
                Err(self.abort_landing(st, abort))
            }
            other => other,
        }
    }

    fn own_new_record_failed(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.pages
            .failed_trigger
            .as_ref()
            .is_some_and(|(o, n)| *o as usize == object && n == "onnewrecord")
    }

    /// The page object declares a Caption or CaptionML property (the abort texts are measured without one).
    fn has_caption(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"))
    }

    /// The editable of a control bound to a Rec field while the page shows no row: a blank record is not editable on a Card and when
    /// held; a quiet list's keeps the repeater's Editable (`None`: the caller decides).
    pub(in crate::pages) fn blank_field_editable(&self, st: &St, idx: usize) -> Option<bool> {
        let no_row = st.borrow().no_row();
        let on_field = matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Field(_));
        (no_row != NoRow::Off && on_field && !(no_row == NoRow::Blank && self.is_list(st))).then_some(false)
    }

    /// A call of the test on a page whose OnNewRecord error was held (`NoRow::Held`); `call` is the test's call
    /// (`note_test_call`). The calls of a row start a new life: a row under the cursor ends `Held`. Next and Close take main's
    /// path, First is `first_on_no_row`; New raises what a page that denies inserts raises; SetValue on a Rec field and on a page
    /// variable inside the repeater raise `The row does not exist on the TestPage.`, on a page variable outside it writes it;
    /// GoToKey on a list raises it too; reads answer from the blank record (`blank_field_editable`); anything else is refused
    /// (a Card's GoToKey, an action).
    pub(in crate::pages) fn call_on_held(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        if st.borrow().cursor != Cursor::None {
            st.borrow_mut().drop_held();
        }
        if st.borrow().no_row() != NoRow::Held {
            return Ok(());
        }
        let list = self.is_list(st);
        match call {
            None
            | Some(TestCall::Page(PageMethod::First | PageMethod::Next | PageMethod::Close | PageMethod::SetFilter)) => {
                Ok(())
            }
            Some(TestCall::Read | TestCall::Other(PageMethod::Editable)) => Ok(()),
            Some(TestCall::Page(PageMethod::New)) => Err(self.new_denied_error(st)?),
            Some(TestCall::Page(PageMethod::GoToKey)) if list => Err(crate::pages::row_not_found()),
            Some(TestCall::Write(i)) => self.set_value_on_held(st, i, list),
            Some(_) => unsupported(
                "a call on a page after the error of its OnNewRecord was held at the open (First, Next, Close, New, SetValue, the read of a control, a test filter and GoToKey of a list are measured; what the blank record holds after an action or a Card's GoToKey is not)",
            ),
        }
    }

    /// SetValue on control `i` of a held page: a Rec field and a page variable inside a list's repeater raise `The row does not exist
    /// on the TestPage.`, a page variable elsewhere writes. With a row in a list's view BC lands on it first (`AGR;AGR;AGCR;AGR;AGCR`,
    /// the call still raises inside the repeater); that read is not built.
    fn set_value_on_held(&mut self, st: &St, i: usize, list: bool) -> Result<(), Signal> {
        let rec_field = self.control_field(st, i).is_some();
        if !rec_field && list && self.first_view_row_key(st)?.is_some() {
            return unsupported(
                "a page variable SetValue on a list whose OnNewRecord error was held, with a row in its view (BC reads the row; not built)",
            );
        }
        if rec_field || (list && self.in_repeater(st, i)) {
            Err(crate::pages::row_not_found())
        } else {
            Ok(())
        }
    }
}
