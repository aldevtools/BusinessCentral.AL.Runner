//! What a report variable is between its uses: new, or initialized with the flags `quit` and `run` (assumption
//! `report-html-save-init`; the table is `Expected` in corpus-pr3119:"H8 Init State Tests", measured for an RDLC report with
//! and without a request page and for a report with a request page and no layout). Every measured use asks this owner:
//! a procedure call, `Run`, `Execute('')`, an Html save, and an Xml save statement to a stream.
//!
//! 1. New: the use runs OnInitReport on empty globals. An error leaves the variable new; a return or a
//!    `CurrReport.Quit` initializes it.
//! 2. Initialized: OnInitReport does not run again, and a procedure call runs its body.
//! 3. The first other use after a quit runs nothing and raises nothing. Every other use after one that ran raises
//!    ObjectHasAlreadyBeenRun, and a used Html save answers false.
//! 4. `Run` leaves the variable new, whatever happened (`report_clear`).
//!
//! An instance without an entry is one main's rules answer (`report_started`, `report_save_tried`): an instance no measured
//! use changed, or a declaration no cell measures. An unmeasured use never reads the state, except where main refused an
//! earlier use ([`Session::refuse_unmeasured_use`]).

use std::rc::{Rc, Weak};

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;
use al_builtins::value::Value;

use crate::report_save::html_init::{HtmlLayout, html_layout, no_layout_with_page};
use crate::reports::{Inst, Schema};
use crate::state::ReportState;
use crate::{Session, Signal};

/// The state of a report variable after a measured use.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum VariableState {
    /// OnInitReport raised: the next measured use runs it again.
    New,
    /// Initialized again after an earlier save on the variable: that save does not count.
    Initialized,
    /// OnInitReport called `CurrReport.Quit`, and only procedures were called since.
    Quit,
    /// The report ran, or stopped at a quit or at the format or layout error.
    Run,
}

/// The entry of one report instance ([`ReportState::variable_states`]).
pub(crate) struct VariableEntry {
    pub(crate) inst: Weak<std::cell::RefCell<crate::Instance>>,
    state: VariableState,
    /// Main refused the use that quit, so no answer of main exists for an unmeasured use after it.
    main_refused: bool,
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

    fn set_variable_state(&mut self, inst: &Inst, state: VariableState) {
        let main_refused = self.variable_entry(inst).is_some_and(|e| e.main_refused);
        self.forget_variable_state(inst);
        self.variable_states.push(VariableEntry {
            inst: Rc::downgrade(inst),
            state,
            main_refused,
        });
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
    fn states_measured(&self, inst: &Inst) -> bool {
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

    /// A use other than a procedure call ended the way the cells measure: the next one says the report has run.
    pub(crate) fn variable_ran(&mut self, inst: &Inst, measured: bool) {
        if measured && self.states_measured(inst) {
            self.report.set_variable_state(inst, VariableState::Run);
        }
    }

    /// Whether the last OnInitReport of `inst` raised. After a Run or CLEAR (`rerun`) the variable starts again anyway.
    pub(crate) fn raised_before(&self, inst: &Inst) -> bool {
        !inst.borrow().rerun && self.report.variable_state(inst) == Some(VariableState::New)
    }

    /// A measured use of `inst` after OnInitReport raised runs it again on fresh globals
    /// (corpus-pr3119:"H8 Html Globals Tests"/Variable_InitError, corpus-pr3119:"H8 Init State Tests"/Table_Rdlc_RaisedTwice).
    /// `UseRequestPage(false)` and `SetTableView` do so too
    /// (corpus-pr3119:"H8 Html Globals Tests"/Variable_InitErrorThenSucceeds).
    pub(crate) fn rerun_raised_init(&mut self, inst: &Inst) {
        if self.raised_before(inst) {
            assume(Assumption::ReportHtmlSaveInit);
            inst.borrow_mut().initialized = false;
        }
    }

    /// [`Session::rerun_raised_init`] of a report method on the variable `receiver`, when `measured`.
    pub(crate) fn rerun_at_method(&mut self, receiver: &Option<Value>, measured: bool) {
        if let (true, Some(Value::Codeunit(inst))) = (measured, receiver) {
            self.rerun_raised_init(inst);
        }
    }

    /// A procedure call whose OnInitReport quit runs its body (corpus-pr3119:"H8 Init State Tests"/Table_Rdlc_QuitFirst). Main
    /// refused it when it is the `first` run of OnInitReport. Answers whether the cells measure it.
    pub(crate) fn procedure_after_quit(&mut self, inst: &Inst, first: bool) -> bool {
        let of = Rc::as_ptr(inst);
        let entry = self.report.variable_states.iter_mut().find(|e| e.inst.as_ptr() == of);
        let Some(entry) = entry.filter(|e| e.state == VariableState::Quit) else {
            return false;
        };
        entry.main_refused |= first;
        assume(Assumption::ReportHtmlSaveInit);
        true
    }

    /// Whether a measured use finds the report quit and not run: it runs nothing and raises nothing
    /// (corpus-pr3119:"H8 Init State Tests"/Table_Rdlc_QuitFirst, corpus-pr3119:"H8 Init State Tests"/Table_RdlcPage_QuitInRerun).
    /// A `Run` that can open a request page while a write is pending has no cell.
    pub(crate) fn silent_after_quit(&mut self, inst: &Inst, run: bool) -> Result<bool, Signal> {
        if self.report.variable_state(inst) != Some(VariableState::Quit) {
            return Ok(false);
        }
        let object = inst.borrow().object as usize;
        let report = self.engine.program.objects[object].report.as_ref();
        if run && report.is_some_and(|r| r.use_request_page != Some(false)) && self.in_write_transaction()? {
            self.refuse_unmeasured_use(inst)?;
            return Ok(false);
        }
        assume(Assumption::ReportHtmlSaveInit);
        Ok(true)
    }

    /// Whether an Html save statement on a variable of this report without a layout, after a quit, raises nothing
    /// (corpus-pr3119:"H8 Init State Tests"/Table_Page_QuitFirst).
    pub(crate) fn silent_without_layout(&self, schema: &Schema) -> bool {
        let silent = no_layout_with_page(&self.engine.program, schema.object);
        if silent {
            assume(Assumption::ReportHtmlSaveInit);
        }
        silent
    }

    /// Whether a measured use finds that the report ran (corpus-pr3119:"H8 Init State Tests"/Table_Rdlc_Returned).
    pub(crate) fn ran_before(&self, inst: &Inst, measured: bool) -> bool {
        let ran = measured && self.report.variable_state(inst) == Some(VariableState::Run);
        if ran {
            assume(Assumption::ReportHtmlSaveInit);
        }
        ran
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
