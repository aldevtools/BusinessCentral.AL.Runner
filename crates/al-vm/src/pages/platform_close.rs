//! The close the platform asks of a page its handler left open (`answer_page`), a `TestPage.Close()` in a modal handler,
//! and what a Page variable is after either. Owns `PageState::variable_form`. Entry points: `close_page_left_open` and
//! `closed_in_modal_handler` (by `answer_page`), `raise_registered_form` and `end_variable_run` (by `run_page_var`),
//! `ask_held` (by `Clear` and `Close()`), `take_released_form` (by the next use).
//!
//! Measured in corpus PR 2634 (pages/refused-close-matrix) and 2412 (pages/dialog-close-refused/DialogCloseRefused.al), the
//! cell names below. One rule (`EndedRun::leaves`) and one table of what is measured (`MEASURED`) serve every site; what the
//! pinned corpus does not hold runs under the assumption `dialog-close-refused`, and a run outside the table keeps main's answer.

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
    /// `after_refusal`: a refused close came before; only then a run of the other kind is measured
    /// (A_2nd_{D,C}_vr_thenmodal, A_2nd_{D,C}_vm_thenrun3).
    Released { dropped: bool, after_refusal: bool },
    /// A use after the release made the new form; the variable has not run since.
    Renewed { after_refusal: bool },
}

/// A run of a page that ended: every fact the rule (`leaves`) and its evidence (`measured`) read.
struct EndedRun {
    page: Option<PageType>,
    /// RunModal, not Run.
    modal: bool,
    /// By a Page variable, not by the page id.
    variable: bool,
    lookup: bool,
    /// The handler called `TestPage.Close()`; otherwise the platform closed the page the handler left open.
    by_handler: bool,
    refused: bool,
    /// An extension's OnQueryClosePage or a subscriber to its event takes part.
    others: bool,
    /// No parts, and no manual binding held (whether the binding ends with the form is not measured).
    plain: bool,
}

/// One row of measured cells; `None`: both values are measured.
struct Cells {
    pages: &'static [PageType],
    modal: bool,
    by_handler: Option<bool>,
    refused: bool,
    variable: bool,
    others: Option<bool>,
    lookup: Option<bool>,
}

const fn cells(pages: &'static [PageType], modal: bool, by_handler: Option<bool>, refused: bool) -> Cells {
    Cells {
        pages,
        modal,
        by_handler,
        refused,
        variable: true,
        others: Some(false),
        lookup: Some(false),
    }
}

const RUN: bool = false;
const MODAL: bool = true;
const PLATFORM: Option<bool> = Some(false);
const HANDLER: Option<bool> = Some(true);

/// Corpus PR 2634, pages/refused-close-matrix. A new cell is a new value here, not a new arm at a site.
#[rustfmt::skip]
const MEASURED: &[Cells] = &[
    // A_type_{D,C,L,F}_vr, A_type_{D,C,L,F}_pr, A_who_{DX,DS,CX,CS}_vr_none, A_2nd_{D,C}_vr_lookon
    cells(&[StandardDialog, Card, List, ConfirmationDialog], RUN, PLATFORM, true),
    Cells { variable: false, lookup: None, ..cells(&[StandardDialog, Card, List, ConfirmationDialog], RUN, PLATFORM, true) },
    Cells { others: Some(true), ..cells(&[StandardDialog, Card], RUN, PLATFORM, true) },
    Cells { lookup: Some(true), ..cells(&[StandardDialog, Card], RUN, PLATFORM, true) },
    // A_h_{D,C,L}_vr_close, A_h_D_pr_close, A_who_{DX,DS,CX,CS}_vr_close
    cells(&[StandardDialog, Card, List], RUN, HANDLER, true),
    Cells { variable: false, lookup: None, ..cells(&[StandardDialog], RUN, HANDLER, true) },
    Cells { others: Some(true), ..cells(&[StandardDialog, Card], RUN, HANDLER, true) },
    // A_allow_{D,C,DX,DS,CX,CS}_vr_{none,close}
    Cells { others: None, ..cells(&[StandardDialog, Card], RUN, None, false) },
    // A_type_{D,C,L,F}_{vm,vl}, A_type_{D,C,L,F}_pm, A_who_{DX,DS,CX,CS}_vm_none
    Cells { lookup: None, ..cells(&[StandardDialog, Card, List, ConfirmationDialog], MODAL, PLATFORM, true) },
    Cells { variable: false, lookup: None, ..cells(&[StandardDialog, Card, List, ConfirmationDialog], MODAL, PLATFORM, true) },
    Cells { others: Some(true), ..cells(&[StandardDialog, Card], MODAL, PLATFORM, true) },
    // A_h_{D,C,L}_vm_close, A_look_{D,C,L}_close, A_h_D_pm_close, A_who_{DX,DS,CX,CS}_vm_close
    Cells { lookup: None, ..cells(&[StandardDialog, Card, List], MODAL, HANDLER, true) },
    Cells { variable: false, lookup: None, ..cells(&[StandardDialog], MODAL, HANDLER, true) },
    Cells { others: Some(true), ..cells(&[StandardDialog, Card], MODAL, HANDLER, true) },
    // A_allow_{D,C,DX,DS,CX,CS}_vm_close
    Cells { others: None, ..cells(&[StandardDialog, Card], MODAL, HANDLER, false) },
];

impl EndedRun {
    fn measured(&self) -> bool {
        let both = |cell: Option<bool>, fact: bool| cell.is_none_or(|c| c == fact);
        self.plain
            && self.page.as_ref().is_some_and(|page| {
                MEASURED.iter().any(|c| {
                    c.pages.contains(page)
                        && c.modal == self.modal
                        && c.refused == self.refused
                        && c.variable == self.variable
                        && both(c.by_handler, self.by_handler)
                        && both(c.others, self.others)
                        && both(c.lookup, self.lookup)
                })
            })
    }

    /// The rule: a Run ends its form, however it closed; so does a RunModal whose handler closed the page, refused or not.
    /// A RunModal whose close the platform was refused leaves the form registered. The page type, who refuses, lookup mode
    /// and a static run change none of it.
    fn leaves(&self) -> VariableForm {
        match (self.modal, self.by_handler, self.refused) {
            (RUN, ..) | (MODAL, true, _) => VariableForm::Released {
                dropped: false,
                after_refusal: self.refused,
            },
            (MODAL, false, true) => VariableForm::Registered,
            (MODAL, false, false) => VariableForm::Own,
        }
    }
}

impl Session {
    fn ended_run(&self, st: &St, by_handler: bool) -> EndedRun {
        let s = st.borrow();
        let modal = s.modal;
        EndedRun {
            page: self.page_type(st).cloned(),
            modal,
            variable: if modal {
                s.modal_run == ModalRun::Variable
            } else {
                s.code_calls
                    .iter()
                    .any(|m| matches!(m, al_builtins::page_op::PageMethod::Run))
            },
            lookup: s.lookup,
            by_handler,
            refused: s.close.refused(),
            others: self.modal_veto_unpinned(st),
            plain: self.without_parts(st) && !self.holds_a_binding(st),
        }
    }

    fn page_type(&self, st: &St) -> Option<&PageType> {
        self.engine.object_facts[st.borrow().object as usize].page_type.as_ref()
    }

    fn without_parts(&self, st: &St) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .all(|c| c.kind != ir::ControlKind::Part)
    }

    /// The form of `st` is gone: the next use of the variable makes a new one, with blank variables, and runs OnInit.
    pub(crate) fn release_page_variable(&mut self, st: &St, after_refusal: bool) {
        let dropped = self.holds_state(st);
        let rec = self.instance_rec(st);
        let mut s = st.borrow_mut();
        s.released_rec = rec;
        s.instance = None;
        s.ext_instances.clear();
        s.inited = false;
        s.variable_form = VariableForm::Released { dropped, after_refusal };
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
        let engine = self.engine();
        let curr_page = page_of(&engine, st).curr_page_slot;
        let new = self.slot_defaults(&engine.program.objects[object].globals);
        let globals = inst.borrow().globals.clone();
        let mut seen = Vec::new();
        (globals.iter().zip(&new).enumerate())
            .any(|(slot, (now, new))| slot != curr_page && self.differs_from_new(now, new, &mut seen))
    }

    /// `seen`: the codeunit instances already compared (they can hold each other). A SingleInstance codeunit outlives the form.
    fn differs_from_new(
        &mut self,
        now: &Value,
        new: &Value,
        seen: &mut Vec<*const RefCell<al_builtins::value::Instance>>,
    ) -> bool {
        match (now, new) {
            (Value::Record(now), Value::Record(_)) => {
                let blank = self.initial_fields(now.borrow().table as usize);
                let now = now.borrow();
                !now.filters.is_empty() || !Self::same_values(&now.fields, &blank)
            }
            (Value::Codeunit(now), _) => {
                if now.borrow().single || seen.contains(&Rc::as_ptr(now)) {
                    return false;
                }
                seen.push(Rc::as_ptr(now));
                let (object, globals) = (now.borrow().object as usize, now.borrow().globals.clone());
                let new = self.slot_defaults(&self.engine().program.objects[object].globals);
                globals.iter().zip(&new).any(|(a, b)| self.differs_from_new(a, b, seen))
            }
            _ => !now.identical(new),
        }
    }

    /// First line of `run_page_var` (Run and RunModal alike): a registered form raises before any trigger and is released.
    pub(crate) fn raise_registered_form(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().variable_form != VariableForm::Registered {
            return Ok(());
        }
        self.release_page_variable(st, true);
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
        let run = self.ended_run(st, false);
        if run.measured() && st.borrow().instance.is_some() {
            self.release_page_variable(st, run.refused);
            // GetRecord after a refused Run is not measured.
            if run.refused {
                st.borrow_mut().released_rec = None;
            }
        }
        Ok(())
    }

    /// A use of `st` makes a new form: whether the last run released one that held state, and no use has made one since.
    pub(crate) fn take_released_form(&self, st: &St) -> bool {
        let mut s = st.borrow_mut();
        let VariableForm::Released { dropped, after_refusal } = s.variable_form else {
            return false;
        };
        s.variable_form = VariableForm::Renewed { after_refusal };
        dropped
    }

    /// The next run of `st`: whether the run before it released the form, and whether a refused close came before.
    pub(super) fn run_after_release(&self, st: &St) -> (bool, bool) {
        let mut s = st.borrow_mut();
        let released = match s.variable_form {
            VariableForm::Released { after_refusal, .. } => (true, after_refusal),
            VariableForm::Renewed { after_refusal } => (true, after_refusal),
            _ => return (false, false),
        };
        s.variable_form = VariableForm::Own;
        released
    }

    /// Clear(P) and P.Close() of a registered form ask OnQueryClosePage once more; its answer changes nothing.
    pub(crate) fn ask_held(&mut self, st: &St) -> Result<Value, Signal> {
        if st.borrow().variable_form == VariableForm::Registered {
            // A_2nd_{D,C}_vm_{clear,close}
            if self.runs_close_code(st) {
                assume(Assumption::DialogCloseRefused);
            }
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
        let dialog = matches!(self.page_type(st), Some(StandardDialog));
        if !modal && st.borrow().lookup && dialog && self.ended_run(st, false).plain && self.runs_close_code(st) {
            assume(Assumption::DialogCloseRefused);
            a = "LookupCancel";
        }
        self.close_modal_left_open(st, a)?;
        if !st.borrow().open {
            return Ok(());
        }
        let (own, error) = {
            let s = st.borrow();
            (s.close.vetoed(), s.close.error())
        };
        let run = self.ended_run(st, false);
        // Main serves: modal, refused by the page's own trigger alone, or an error of it.
        let main = modal && (error && !run.refused || own && !run.others);
        if !main {
            if error || !run.refused || !run.measured() {
                return unsupported("a page whose OnQueryClosePage refused the platform's close");
            }
            assume(Assumption::DialogCloseRefused);
        }
        if run.refused {
            self.last_error = veto_error();
        }
        self.mark_closed(st);
        // A_2nd_{D,C,L}_vm_again: no second run of a ConfirmationDialog.
        let registers = run.variable && run.measured() && run.page != Some(ConfirmationDialog);
        let mut s = st.borrow_mut();
        if modal {
            s.result = Some("None".into());
            if registers {
                s.variable_form = run.leaves();
            }
        }
        Ok(())
    }

    /// A `TestPage.Close()` OnQueryClosePage refused and that no modal handler's run answers for: what the last error is.
    pub(super) fn refused_test_close_error(&mut self, st: &St) {
        if self.ui_state.page_handler_depth == 0 {
            self.last_error = veto_error();
        } else if st.borrow().page_run.is_some() && self.ended_run(st, true).measured() {
            // Main passes a test that never reads it: the mark goes with the error to its readers (`AlError::read_hits`).
            let mut e = veto_error();
            e.read_hits = e.read_hits.with(Assumption::DialogCloseRefused);
            self.last_error = e;
        } else if st.borrow().close.vetoed() {
            self.last_error = al_builtins::native::unpinned_error();
        }
    }

    /// A List without parts that a Page variable runs modal, not in lookup mode. Its `TestPage.Close()` asks with OK
    /// (A_h_L_vm_close, assumption `dialog-close-refused`).
    pub(super) fn variable_modal_list(&self, st: &St) -> bool {
        let shape = {
            let s = st.borrow();
            s.modal && !s.lookup && s.modal_run == ModalRun::Variable
        };
        let run = self.ended_run(st, true);
        let list = shape && run.plain && run.page == Some(List);
        // Only the page's close code sees the action.
        if list && self.runs_close_code(st) {
            assume(Assumption::DialogCloseRefused);
        }
        list
    }

    /// `answer_page`: TestPage.Close() in the handler of a modal run, refused (`vetoed`) or allowed: RunModal raises
    /// (PageModalQueryCloseVeto.al:167, :236; "LT CB Handler Tests"/ModalHandler_CallsClose_RunModalOutcome).
    pub(super) fn closed_in_modal_handler(&mut self, st: &St, vetoed: bool) -> Result<Value, Signal> {
        let run = EndedRun {
            modal: MODAL,
            refused: vetoed,
            ..self.ended_run(st, true)
        };
        let of = st.borrow().modal_run;
        // Pinned (no mark): the page's own refusal, and an allowed close of these page types and runs.
        let pinned = if vetoed {
            !run.others
        } else {
            match (&run.page, of) {
                (Some(StandardDialog), ModalRun::Static) | (Some(Card), ModalRun::Variable) => true,
                // corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerClose_NoError ListStaticRunModal_HandlerClose_NoError
                (Some(Card | List), ModalRun::Static) if self.without_parts(st) && !run.others => true,
                _ => self.empty_open_test_close_measured(st)?,
            }
        };
        if !pinned {
            if !run.measured() {
                if vetoed {
                    self.refuse_unpinned_modal_veto(st)?;
                }
                return unsupported(
                    "a TestPage.Close() in a ModalPageHandler of a page type or run other than a static RunModal of a StandardDialog or a Page variable's RunModal of a Card (not pinned)",
                );
            }
            assume(Assumption::DialogCloseRefused);
        }
        let releases = run.variable && run.measured() && matches!(run.leaves(), VariableForm::Released { .. });
        st.borrow_mut().modal = false;
        // Main blanks an allowed close's Rec, so only its variables are dropped by the release.
        if !vetoed {
            self.blank_rec_after_close_in_handler(st);
        }
        if releases {
            self.release_page_variable(st, vetoed);
        }
        let id = crate::object_ids::declared_id(self.engine.program.objects[st.borrow().object as usize].id)?;
        Err(error_code(
            format!("The RunModal procedure could not close the page {id} as it has already been closed."),
            "TestCodeUnit",
        ))
    }
}
