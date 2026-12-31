//! What a report variable is between its uses: new, or initialized with the flags `quit` and `run` and the request page
//! switch (assumption `report-html-save-init`; corpus-pr3119:"H8 Init State Tests", measured for an RDLC report with
//! and without a request page and for a report with a request page and no layout). `quit` is kept here, `run` is a mark of
//! `running.rs` ([`Started`]), and the switch is the request flag slot of the instance.
//!
//! | use | runs OnInitReport when new | after a quit | sets `run` | leaves it new |
//! |---|---|---|---|---|
//! | SetTableView, UseRequestPage(b), Language, ObjectId, a procedure | yes | works | no | no |
//! | Execute, Print, SaveAs to a stream, RunRequestPage | yes | nothing runs | yes | no |
//! | RunModal | yes | nothing runs | yes | when it raises |
//! | Run | yes | nothing runs | yes | always |
//!
//! An error of OnInitReport raises and leaves the variable new. A use that sets `run` finds `run`: it raises
//! ObjectHasAlreadyBeenRun, and a used SaveAs answers false. A pending write stops a use that opens the request page after
//! OnInitReport and before it reads `quit` and `run` ([`Session::write_stops_page`]).
//!
//! An instance without an entry is one main's rules answer (`report_started`, `report_save_tried`): an instance no measured
//! use changed, or a declaration no cell measures. An unmeasured use never reads the state, except where main refused an
//! earlier use ([`Session::refuse_unmeasured_use`]).

use std::rc::{Rc, Weak};

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;
use al_builtins::value::Value;

use crate::report_save::html_init::{HtmlLayout, html_layout, no_layout_with_page};
use crate::reports::Inst;
use crate::reports::running::Started;
use crate::state::ReportState;
use crate::transactions::TxModel;
use crate::{Session, Signal};

/// How the last OnInitReport of a report variable ended.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum VariableState {
    /// It raised: the next measured use runs it again.
    New,
    /// It returned after an earlier save on the variable: that save does not count.
    Initialized,
    /// It called `CurrReport.Quit`.
    Quit,
    /// It raised and runs again now: only [`VariableEntry::raised`] is left of the entry.
    Rerun,
}

/// The entry of one report instance ([`ReportState::variable_states`]).
pub(crate) struct VariableEntry {
    pub(crate) inst: Weak<std::cell::RefCell<crate::Instance>>,
    state: VariableState,
    /// Main refused the use that quit, so no answer of main exists for an unmeasured use after it.
    main_refused: bool,
    /// OnInitReport raised on this variable once: main ran it no second time, so main ran and counted every later use.
    raised: bool,
}

impl ReportState {
    pub(crate) fn variable_state(&self, inst: &Inst) -> Option<VariableState> {
        self.variable_entry(inst).map(|e| e.state)
    }

    fn variable_entry(&self, inst: &Inst) -> Option<&VariableEntry> {
        self.variable_states
            .iter()
            .find(|e| e.inst.as_ptr() == Rc::as_ptr(inst))
    }

    pub(crate) fn forget_variable_state(&mut self, inst: &Inst) {
        self.variable_states
            .retain(|e| e.inst.strong_count() > 0 && e.inst.as_ptr() != Rc::as_ptr(inst));
    }

    /// OnInitReport starts on a new instance: the state goes, but not that an earlier one raised.
    pub(crate) fn restart_variable_state(&mut self, inst: &Inst) {
        let of = Rc::as_ptr(inst);
        match self.variable_states.iter_mut().find(|e| e.inst.as_ptr() == of) {
            Some(e) if e.raised => (e.state, e.main_refused) = (VariableState::Rerun, false),
            _ => self.forget_variable_state(inst),
        }
    }

    fn set_variable_state(&mut self, inst: &Inst, state: VariableState) {
        let main_refused = self.variable_entry(inst).is_some_and(|e| e.main_refused);
        let raised = state == VariableState::New || self.raised_once(inst);
        self.forget_variable_state(inst);
        self.variable_states.push(VariableEntry {
            inst: Rc::downgrade(inst),
            state,
            main_refused,
            raised,
        });
    }

    pub(crate) fn raised_once(&self, inst: &Inst) -> bool {
        self.variable_entry(inst).is_some_and(|e| e.raised)
    }

    /// A use without a cell: the variable whose OnInitReport raised counts as initialized from here on.
    pub(crate) fn keep_raised_init(&mut self, inst: &Inst) {
        if self.variable_state(inst) == Some(VariableState::New) {
            self.forget_variable_state(inst);
        }
    }

    /// A save starts on a variable initialized again: from here on it is the save that counts.
    pub(crate) fn forget_initialized(&mut self, inst: &Inst) {
        if self.variable_state(inst) == Some(VariableState::Initialized) {
            self.forget_variable_state(inst);
        }
    }

    /// Whether a save on this variable started before.
    pub(crate) fn save_tried(&self, inst: &Inst) -> bool {
        self.report_save_tried.iter().any(|w| w.as_ptr() == Rc::as_ptr(inst))
    }
}

impl Session {
    /// Whether the cells measure the states of a variable of this report: it has an OnInitReport trigger, and an RDLC
    /// default layout, or no layout and a request page. Every other report keeps main's answer.
    pub(crate) fn states_measured(&self, inst: &Inst) -> bool {
        let object = inst.borrow().object as usize;
        let program = &self.engine.program;
        let has_init = program.objects[object]
            .report
            .as_ref()
            .is_some_and(|r| r.on_init.is_some());
        has_init
            && (html_layout(program, object) == Some(HtmlLayout::Unsupported) || no_layout_with_page(program, object))
    }

    /// Remembers how OnInitReport on `inst` ended; `quit`: it called `CurrReport.Quit`. A plain return needs an entry only
    /// where an earlier save is still remembered (`report_save_tried`).
    pub(crate) fn note_init_run<T>(&mut self, inst: &Inst, ran: &Result<T, Signal>, quit: bool) {
        let state = match ran {
            Err(Signal::Error(_)) => VariableState::New,
            Ok(_) if quit => VariableState::Quit,
            Ok(_) if self.report.save_tried(inst) => VariableState::Initialized,
            _ => return,
        };
        if self.states_measured(inst) {
            self.report.set_variable_state(inst, state);
        }
    }

    /// Whether the last OnInitReport of `inst` raised. After a Run or CLEAR (`rerun`) the variable starts again anyway.
    pub(crate) fn raised_before(&self, inst: &Inst) -> bool {
        !inst.borrow().rerun && self.report.variable_state(inst) == Some(VariableState::New)
    }

    /// A measured use of `inst` after OnInitReport raised runs it again on fresh globals
    /// (corpus-pr3119:"H8 Html Globals Tests"/Variable_InitError, corpus-pr3119:"H8 Init State Tests"/Table_Rdlc_RaisedTwice).
    /// `UseRequestPage` and `SetTableView` do so too
    /// (corpus-pr3119:"H8 Html Globals Tests"/Variable_InitErrorThenSucceeds).
    pub(crate) fn rerun_raised_init(&mut self, inst: &Inst) {
        if self.raised_before(inst) {
            assume(Assumption::ReportHtmlSaveInit);
            inst.borrow_mut().initialized = false;
        }
    }

    /// A use that works after a quit (a procedure call, SetTableView, UseRequestPage, Language, ObjectId) ran the
    /// OnInitReport that quit (corpus-pr3119:"H8 Init State Tests"/Uses_ThatWorkAfterQuit). Main refused it when it is
    /// the `first` run of OnInitReport. Answers whether the cells measure it.
    pub(crate) fn works_after_quit(&mut self, inst: &Inst, first: bool) -> bool {
        let of = Rc::as_ptr(inst);
        let entry = self.report.variable_states.iter_mut().find(|e| e.inst.as_ptr() == of);
        let Some(entry) = entry.filter(|e| e.state == VariableState::Quit) else {
            return false;
        };
        entry.main_refused |= first;
        assume(Assumption::ReportHtmlSaveInit);
        true
    }

    /// Whether a use that sets `run` finds that an earlier use quit, and none ran since: it runs nothing and raises nothing
    /// (corpus-pr3119:"H8 Init State Tests"/Uses_QuitSilentAndRun, corpus-pr3119:"H8 Init State Tests"/RerunQuit_NextUseSilent).
    pub(crate) fn silent_after_quit(&self, inst: &Inst) -> bool {
        let silent = self.report.variable_state(inst) == Some(VariableState::Quit) && !self.report.has_run(inst);
        if silent {
            assume(Assumption::ReportHtmlSaveInit);
        }
        silent
    }

    /// A use of a measured variable that main did not count as a start ran nothing after a quit, or is a save whose format
    /// or layout may stop it: `run` is set all the same. Answers whether the cells measure the variable.
    pub(crate) fn note_uncounted_run(&mut self, inst: &Inst) -> bool {
        let measured = self.states_measured(inst);
        if measured {
            self.report_mark_started(inst, Started::Uncounted);
        }
        measured
    }

    /// The answer of a SaveAs to a stream on a variable whose OnInitReport quit, for every format: a statement goes on, a
    /// used result is false, and no error is left (corpus-pr3119:"H8 Init State Tests"/UsedSave_AfterQuit_NoLastError).
    /// `None` where no cell measures the variable.
    pub(crate) fn save_after_quit(&mut self, inst: &Inst, result_used: bool) -> Option<Value> {
        if !self.note_uncounted_run(inst) {
            return None;
        }
        assume(Assumption::ReportHtmlSaveInit);
        self.clear_trigger_origin();
        Some(match result_used {
            true => Value::Boolean(false),
            false => Value::Null,
        })
    }

    /// A pending write stops a Run, RunModal or RunRequestPage that opens the request page (`page`) also on a variable that
    /// quit or ran, where the use would run nothing (corpus-pr3119:"H8 Init State Tests"/PendingWrite_PageOnAndOff). With
    /// neither flag `report_enter_world` raises the same error.
    pub(crate) fn write_stops_page(&mut self, inst: &Inst, page: bool) -> Result<(), Signal> {
        let flagged = self.report.has_run(inst) || self.report.variable_state(inst) == Some(VariableState::Quit);
        if !(page && flagged && self.tx_model == TxModel::AutoCommit && self.states_measured(inst))
            || !self.in_write_transaction()?
        {
            return Ok(());
        }
        assume(Assumption::ReportHtmlSaveInit);
        Err(self.transaction_stopped())
    }

    /// Whether a measured save finds the variable initialized again after an earlier save, which then does not count
    /// (corpus-pr3119:"H8 Init State Tests"/Table_Rdlc_Returned).
    pub(crate) fn new_since_save(&self, inst: &Inst, measured: bool) -> bool {
        let new = measured && self.report.variable_state(inst) == Some(VariableState::Initialized);
        if new {
            assume(Assumption::ReportHtmlSaveInit);
        }
        new
    }

    /// Refuses an unmeasured use of `inst` after a quit main refused.
    pub(crate) fn refuse_unmeasured_use(&self, inst: &Inst) -> Result<(), Signal> {
        match self.report.variable_entry(inst) {
            Some(e) if e.main_refused && !inst.borrow().rerun => unsupported(
                "this use of a report variable after CurrReport.Quit in OnInitReport of a procedure call (not pinned)",
            ),
            _ => Ok(()),
        }
    }
}
