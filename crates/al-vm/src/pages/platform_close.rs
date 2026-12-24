//! The close the platform asks of a page its handler left open (`answer_page`), a `TestPage.Close()` in a modal handler,
//! and what a Page variable is after either. Owns `PageState::variable_form`. Entry points: `close_page_left_open` and
//! `closed_in_modal_handler` (by `answer_page`), `raise_registered_form` and `end_variable_run` (by `run_page_var`),
//! `ask_held` (by `Clear` and `Close()`), `take_released_form` (by the next use).
//!
//! Measured in corpus PR 2634 (pages/refused-close-matrix) and 2412 (pages/dialog-close-refused/DialogCloseRefused.al), the
//! cell names below. Each site names the page types its cells have (`matrix_page`); what the pinned corpus does not hold runs
//! under the assumption `dialog-close-refused`, and every other page keeps main's answer.

use super::state::{ModalRun, veto_error};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_ir::PageType::{self, Card, ConfirmationDialog, List, StandardDialog};

/// The argument of a close trigger asked with `action`.
pub(in crate::pages) fn action_value(action: &str) -> Value {
    let members: std::sync::Arc<[String]> = al_builtins::value::ACTION_MEMBERS
        .iter()
        .map(|m| m.to_string())
        .collect();
    let ordinal = al_builtins::value::ACTION_MEMBERS
        .iter()
        .position(|m| *m == action)
        .unwrap_or(0) as i32;
    Value::Option(ordinal, members)
}

/// What the last run left of a Page variable's form (`PageState::variable_form`; closed.rs: `variable_form: untouched(variable_form)`).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum VariableForm {
    /// The form the variable's calls made, or none yet.
    #[default]
    Own,
    /// A RunModal whose close OnQueryClosePage refused: the form stays registered, its variables keep their values.
    Registered,
    /// The form is gone; the next use makes a new one. `dropped`: it held a variable or a Rec that was not blank.
    Released { dropped: bool },
    /// A use after the release made the new form; the variable has not run since.
    Renewed,
}

impl Session {
    fn page_type(&self, st: &St) -> Option<&PageType> {
        self.engine.object_facts[st.borrow().object as usize].page_type.as_ref()
    }

    /// The pages of the matrix: one of the `types` the cells of the calling site have, without parts, and no manual binding
    /// held (whether the binding ends with the form is not measured).
    fn matrix_page(&self, st: &St, types: &[PageType]) -> bool {
        self.page_type(st).is_some_and(|t| types.contains(t)) && self.without_parts(st) && !self.holds_a_binding(st)
    }

    fn without_parts(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .all(|c| c.kind != ir::ControlKind::Part)
    }

    /// The form of `st` is gone: the next use of the variable makes a new one, with blank variables, and runs OnInit.
    pub(crate) fn release_page_variable(&mut self, st: &St) {
        let dropped = self.holds_state(st);
        let rec = self.instance_rec(st);
        let mut s = st.borrow_mut();
        s.released_rec = rec;
        s.instance = None;
        s.ext_instances.clear();
        s.inited = false;
        s.variable_form = VariableForm::Released { dropped };
    }

    fn instance_rec(&self, st: &St) -> Option<Value> {
        let s = st.borrow();
        let slot = self.engine.program.objects[s.object as usize].rec_slot?;
        s.instance.as_ref().map(|inst| inst.borrow().globals[slot].clone())
    }

    /// Whether a variable of the page, or its Rec, differs from a new instance's: what a release can be seen by.
    fn holds_state(&mut self, st: &St) -> bool {
        let Some(inst) = st.borrow().instance.clone() else {
            return false;
        };
        let object = st.borrow().object as usize;
        let rec_slot = self.engine.program.objects[object].rec_slot;
        let globals = inst.borrow().globals.clone();
        globals.iter().enumerate().any(|(slot, v)| match v {
            Value::Record(r) if Some(slot) == rec_slot => {
                let blank = self.initial_fields(r.borrow().table as usize);
                let r = r.borrow();
                !r.filters.is_empty() || !Self::same_values(&r.fields, &blank)
            }
            Value::Boolean(b) => *b,
            Value::Integer(n) => *n != 0,
            Value::BigInteger(n) => *n != 0,
            Value::Decimal(d) => !d.is_zero(),
            Value::Option(n, _) => *n != 0,
            Value::Text(t) | Value::Code(t) => !t.is_empty(),
            Value::List(l) => !l.borrow().is_empty(),
            Value::Dictionary(d) => !d.borrow().is_empty(),
            _ => false,
        })
    }

    /// First line of `run_page_var` (Run and RunModal alike): a registered form raises before any trigger and is released.
    pub(crate) fn raise_registered_form(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().variable_form != VariableForm::Registered {
            return Ok(());
        }
        self.release_page_variable(st);
        assume(Assumption::DialogCloseRefused);
        Err(error_code(
            "A page with the identical handle has previously been registered.",
            "InvalidFormHandle",
        ))
    }

    /// End of a Page variable's `Run()` that returned Ok (`run_page_var`, `if variable_run`). No instance: a Trap() took it, or a
    /// Page-typed handler's site released it; both keep main.
    pub(crate) fn end_variable_run(&mut self, st: &St) -> Result<(), Signal> {
        self.empty_temp_rec_after_variable_run(st)?;
        let vetoed = {
            let s = st.borrow();
            s.close.vetoed() || s.close.vetoed_by_subscriber()
        };
        let measured = if vetoed {
            // A_type_{D,C,L,F}_vr
            self.matrix_page(st, &[StandardDialog, Card, List, ConfirmationDialog])
        } else {
            // A_allow_{D,C}_vr_*
            self.matrix_page(st, &[StandardDialog, Card])
        };
        if measured && st.borrow().instance.is_some() {
            self.release_page_variable(st);
            // GetRecord after a refused Run is not measured.
            if vetoed {
                st.borrow_mut().released_rec = None;
            }
        }
        Ok(())
    }

    /// A use of `st` makes a new form: whether the last run released one that held state, and no use has made one since.
    pub(crate) fn take_released_form(&self, st: &St) -> bool {
        let mut s = st.borrow_mut();
        let VariableForm::Released { dropped } = s.variable_form else {
            return false;
        };
        s.variable_form = VariableForm::Renewed;
        dropped
    }

    /// The next run of `st`: whether the run before it released the form.
    pub(super) fn run_after_release(&self, st: &St) -> bool {
        let mut s = st.borrow_mut();
        let released = matches!(s.variable_form, VariableForm::Released { .. } | VariableForm::Renewed);
        if released {
            s.variable_form = VariableForm::Own;
        }
        released
    }

    /// Clear(P) and P.Close() of a registered form ask OnQueryClosePage once more; its answer changes nothing.
    pub(crate) fn ask_held(&mut self, st: &St) -> Result<Value, Signal> {
        if st.borrow().variable_form == VariableForm::Registered {
            let action = action_value(self.unattended_action(st));
            self.query_close_answer(st, vec![action])?;
        }
        Ok(Value::Null)
    }

    pub(super) fn close_page_left_open(&mut self, st: &St, modal: bool) -> Result<(), Signal> {
        if !st.borrow().open {
            return Ok(());
        }
        let mut a = self.unattended_action(st);
        // A StandardDialog run non-modal in lookup mode is asked with LookupCancel (A_2nd_D_vr_lookon).
        let lookup = st.borrow().lookup;
        if !modal && lookup && self.matrix_page(st, &[StandardDialog]) {
            assume(Assumption::DialogCloseRefused);
            a = "LookupCancel";
        }
        self.close_modal_left_open(st, a)?;
        if !st.borrow().open {
            return Ok(());
        }
        let (own, by_subscriber, error) = {
            let s = st.borrow();
            (s.close.vetoed(), s.close.vetoed_by_subscriber(), s.close.error())
        };
        let vetoed = own || by_subscriber;
        // Main serves: modal, refused by the page's own trigger, or an error of it.
        let outside = by_subscriber || self.modal_veto_unpinned(st);
        let main = modal && (error || vetoed) && !(vetoed && outside);
        if !main {
            let measured = if outside {
                // A_who_{DX,DS,CX,CS}_{vr,vm}_none
                self.matrix_page(st, &[StandardDialog, Card])
            } else {
                // A_type_{D,C,L,F}_{vr,pr}
                self.matrix_page(st, &[StandardDialog, Card, List, ConfirmationDialog])
            };
            if !(measured && vetoed && !error) {
                return unsupported("a page whose OnQueryClosePage refused the platform's close");
            }
            assume(Assumption::DialogCloseRefused);
        }
        if vetoed {
            self.last_error = veto_error();
        }
        self.mark_closed(st);
        // A_2nd_{D,C,L}_vm_again
        let registers = vetoed && self.matrix_page(st, &[StandardDialog, Card, List]);
        let mut s = st.borrow_mut();
        if modal {
            s.result = Some("None".into());
            if registers && s.modal_run == ModalRun::Variable {
                s.variable_form = VariableForm::Registered;
            }
        }
        Ok(())
    }

    /// A `TestPage.Close()` OnQueryClosePage refused and that no modal handler's run answers for: what the last error is.
    /// Inside a handler it is measured for AL code's Run (A_h_{D,C}_vr_close2, A_h_L_vr_close).
    pub(super) fn refused_test_close_error(&mut self, st: &St) {
        self.last_error = if self.ui_state.page_handler_depth == 0 {
            veto_error()
        } else if st.borrow().page_run.is_some() && self.matrix_page(st, &[StandardDialog, Card, List]) {
            // Main passes a test that never reads it: the mark goes with the error to its readers (`AlError::read_hits`).
            let mut e = veto_error();
            e.read_hits = e.read_hits.with(Assumption::DialogCloseRefused);
            e
        } else {
            al_builtins::native::unpinned_error()
        };
    }

    /// A List without parts that a Page variable runs modal, not in lookup mode. Its `TestPage.Close()` asks with OK
    /// (A_h_L_vm_close, assumption `dialog-close-refused`).
    pub(super) fn variable_modal_list(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.modal && !s.lookup && s.modal_run == ModalRun::Variable
        };
        let list = shape && self.matrix_page(st, &[List]);
        // Only the page's close code sees the action.
        if list && self.runs_close_code(st) {
            assume(Assumption::DialogCloseRefused);
        }
        list
    }

    /// `answer_page`: TestPage.Close() in the handler of a modal run, refused (`vetoed`) or allowed: RunModal raises
    /// (PageModalQueryCloseVeto.al:167, :236; "LT CB Handler Tests"/ModalHandler_CallsClose_RunModalOutcome).
    pub(super) fn closed_in_modal_handler(&mut self, st: &St, vetoed: bool) -> Result<Value, Signal> {
        let (run, lookup) = {
            let s = st.borrow();
            (s.modal_run, s.lookup)
        };
        // Pinned (no mark): the page's own refusal, and an allowed close of these page types and runs.
        let pinned = if vetoed {
            !self.modal_veto_unpinned(st)
        } else {
            match (self.page_type(st), run) {
                (Some(StandardDialog), ModalRun::Static) | (Some(Card), ModalRun::Variable) => true,
                // corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerClose_NoError ListStaticRunModal_HandlerClose_NoError
                (Some(Card | List), ModalRun::Static) if self.without_parts(st) => true,
                _ => self.empty_open_test_close_measured(st)?,
            }
        };
        if !pinned {
            // A_allow_{D,DX,DS,CX,CS}_vm_close, A_who_{DX,DS,CX,CS}_vm_close
            if !(run == ModalRun::Variable && !lookup && self.matrix_page(st, &[StandardDialog, Card])) {
                if vetoed {
                    self.refuse_unpinned_modal_veto(st)?;
                }
                return unsupported(
                    "a TestPage.Close() in a ModalPageHandler of a page type or run other than a static RunModal of a StandardDialog or a Page variable's RunModal of a Card (not pinned)",
                );
            }
            assume(Assumption::DialogCloseRefused);
        }
        let releases = if vetoed {
            // A_h_{D,C,L}_vm_close, A_look_{D,C,L}_close
            self.matrix_page(st, &[StandardDialog, Card, List])
        } else {
            self.matrix_page(st, &[StandardDialog, Card])
        };
        st.borrow_mut().modal = false;
        // Main blanks an allowed close's Rec, so only its variables are dropped by the release.
        if !vetoed {
            self.blank_rec_after_close_in_handler(st);
        }
        if releases {
            self.release_page_variable(st);
        }
        let id = crate::object_ids::declared_id(self.engine.program.objects[st.borrow().object as usize].id)?;
        Err(error_code(
            format!("The RunModal procedure could not close the page {id} as it has already been closed."),
            "TestCodeUnit",
        ))
    }
}
