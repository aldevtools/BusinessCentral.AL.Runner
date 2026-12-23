//! The close the platform asks of a page its handler left open (`answer_page`), and what a Page variable is after a close
//! OnQueryClosePage refused. Owns `PageState::refused_close`. Entry points: `close_page_left_open` (by `answer_page`),
//! `run_after_refused_close` (by `run_page_ui_with`), `refuse_after_refused_close` (every other call on the page).
//!
//! The measured shapes are those of corpus PR 2412 (pages/dialog-close-refused/DialogCloseRefused.al), all under the
//! assumption `dialog-close-refused`: a page without a source table and without parts, run by a Page variable.

use super::state::ModalRun;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// A run of a Page variable whose platform close OnQueryClosePage refused, in a measured shape.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RefusedClose {
    /// A non-modal `Run()`: the variable starts again from a new instance.
    Run,
    /// A `RunModal()`: the page stays registered under its handle.
    RunModal,
}

impl Session {
    /// The platform closes the page `st` its handler left open, and OnQueryClosePage raises or refuses again.
    pub(super) fn close_page_left_open(&mut self, st: &St, modal: bool) -> Result<(), Signal> {
        if !st.borrow().open {
            return Ok(());
        }
        // A veto the handler's own call got (the close below forgets it).
        let vetoed_in_handler = st.borrow().close.vetoed();
        let a = self.unattended_action(st);
        // A save at close that raises: pages/modal_close_save_error.rs.
        self.close_modal_left_open(st, a)?;
        if !st.borrow().open {
            return Ok(());
        }
        // The platform closes the page the handler left open, and OnQueryClosePage
        // raises again: a second message, a second refusal. The caller gets control back
        // with the page gone and no action completed; the page's writes stay (corpus
        // corpus:"QCM Query Close Msg Tests":
        // ErrorInQueryClosePage_MessageConsumed_CallerRegainsControl, ..._SettlesThePagesUncommittedWrite).
        // A refusal by a plain `false` of a modal page's own OnQueryClosePage: RunModal answers None without an error,
        // the last error is the veto's, and OnClosePage does not run (pages/triggers/
        // PageModalQueryCloseVeto.al:275 Modal_HandlerDoesNothing_VetoAlways; after a vetoed OK or Cancel in the
        // handler the platform asks once more with its own action, :129, :148, :255; the next run is a clean one, :309).
        let (vetoed, error) = {
            let s = st.borrow();
            (s.close.vetoed(), s.close.error())
        };
        if !modal && vetoed && !error && self.refused_run_measured(st, vetoed_in_handler)? {
            self.refuse_unpinned_modal_veto(st)?;
            assume(Assumption::DialogCloseRefused);
            self.mark_closed(st);
            // Run returns without an error (DialogCloseRefused.al:164-254, :603); the last error after it is not measured.
            self.last_error = al_builtins::native::unpinned_error();
            // A new instance for the next use (DialogCloseRefused.al:675, blank globals on the second Run).
            let mut s = st.borrow_mut();
            s.instance = None;
            s.ext_instances.clear();
            s.inited = false;
            s.code_calls.clear();
            s.refused_close = Some(RefusedClose::Run);
            return Ok(());
        }
        if !(modal && (error || vetoed)) {
            return unsupported("a page whose OnQueryClosePage refused the platform's close");
        }
        if vetoed {
            self.refuse_unpinned_modal_veto(st)?;
            self.last_error = crate::pages::state::veto_error();
            if self.refused_run_modal_measured(st) {
                st.borrow_mut().refused_close = Some(RefusedClose::RunModal);
            }
        }
        self.mark_closed(st);
        st.borrow_mut().result = Some("None".into());
        Ok(())
    }

    /// The page type of `st`, lower case, if it has no source table and no part; else empty.
    pub(super) fn bare_page_type(&self, st: &St) -> String {
        let s = st.borrow();
        if self.has_source(st) || !s.parts.is_empty() || !s.hidden_parts.is_empty() {
            return String::new();
        }
        self.engine.object_facts[s.object as usize]
            .page_type_lower()
            .to_string()
    }

    /// A Page variable's `Run()` with no other call on the page, of a StandardDialog (whatever its handler did,
    /// DialogCloseRefused.al:164 _HandlerNone, :187 _HandlerOk, :210 _HandlerCancel) or of a Card whose handler invoked no
    /// action (:603 Card_Run_CloseVetoed_HandlerNone).
    fn refused_run_measured(&self, st: &St, vetoed_in_handler: bool) -> Result<bool, Signal> {
        let variable_run = st.borrow().page_run.as_ref().is_some_and(|r| r.is_variable_run_only());
        Ok(variable_run
            && match self.bare_page_type(st).as_str() {
                "standarddialog" => true,
                "card" => !vetoed_in_handler,
                _ => false,
            })
    }

    /// A Page variable's `RunModal()` of a StandardDialog, not in lookup mode (DialogCloseRefused.al:699).
    fn refused_run_modal_measured(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.modal_run == ModalRun::Variable && !s.lookup
        };
        shape && self.bare_page_type(st) == "standarddialog"
    }

    /// A run of `st` after a refused close. A second RunModal raises before any trigger (DialogCloseRefused.al:699). `true`
    /// for the second Run of a variable after a refused Run, which starts from a new instance (:675).
    pub(super) fn run_after_refused_close(&mut self, st: &St, modal: bool) -> Result<bool, Signal> {
        let last = st.borrow().refused_close;
        match (last, modal) {
            (Some(RefusedClose::RunModal), true) => {
                assume(Assumption::DialogCloseRefused);
                Err(error_code(
                    "A page with the identical handle has previously been registered.",
                    "InvalidFormHandle",
                ))
            }
            (Some(RefusedClose::Run), false) => {
                st.borrow_mut().refused_close = None;
                assume(Assumption::DialogCloseRefused);
                Ok(true)
            }
            // A RunModal after a refused Run: refused as a run of the other kind (`run_page_ui_with`).
            (Some(RefusedClose::Run), true) | (Some(RefusedClose::RunModal), false) | (None, _) => Ok(false),
        }
    }

    /// A call other than a run on a Page variable after its `Run()` was refused: what it reads or sets is not measured.
    pub(crate) fn refuse_after_refused_close(&self, st: &St, method: Option<PageMethod>) -> Result<(), Signal> {
        if st.borrow().refused_close == Some(RefusedClose::Run)
            && !matches!(method, Some(PageMethod::Run | PageMethod::RunModal))
        {
            return unsupported(
                "a call on a Page variable after OnQueryClosePage refused the close of its Run (not pinned)",
            );
        }
        Ok(())
    }
}
