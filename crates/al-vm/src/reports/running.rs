//! A Run or RunModal of a report instance that is running now, or of a report variable that already ran.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The call that started a report instance.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum Started {
    Run,
    RunModal,
    Execute,
    SaveAs,
    RequestPage,
    /// A Run or RunModal that was refused because the variable ran before: the variable is fresh and runs again.
    Refused,
    /// Not a start: the instance is the one a raised RunModal left. Kept beside its starts until a Clear.
    Raised,
    /// A use the pinned corpus does not count as a start: it ran nothing after a quit, or is a save whose format or layout may
    /// stop it (`variable_state.rs`, assumption `report-html-save-init`).
    Uncounted,
}

impl crate::state::ReportState {
    /// Whether report variable `inst` ran since it was new (`run` of `variable_state.rs`).
    pub(crate) fn has_run(&self, inst: &Inst) -> bool {
        (self.report_started.iter())
            .any(|(w, h)| w.as_ptr() == Rc::as_ptr(inst) && !matches!(h, Started::Raised | Started::Refused))
    }
}

impl Session {
    /// The variable in `place` held `old` when its RunModal ended with `r`. A RunModal that raises leaves a new instance there,
    /// as Run does after every end: OnInitReport runs again at the next use, and no value, table view, Language or
    /// UseRequestPage of `old` is left (assumption `report-run-modal-raised`). Another variable that was assigned `old` keeps
    /// it, and a parameter by value shares the new instance with its caller. Not the bare `RunModal()` in a procedure of `old`
    /// and not a RunModal of the report that runs now, which keep it, nor a refused one, which cleared `old` already.
    pub(crate) fn report_after_run_modal(
        &mut self,
        r: Result<Value, Signal>,
        old: &Inst,
        place: &ir::Place,
        f: &mut crate::Frame,
    ) -> Result<Value, Signal> {
        let kept = old.borrow().rerun || Rc::ptr_eq(&f.instance, old) || self.runs_by_run(old);
        if kept || !matches!(r, Err(Signal::Error(_))) {
            return r;
        }
        let engine = self.engine.clone();
        let routine = &engine.program.objects[f.object].routines[f.routine];
        if matches!(place, ir::Place::Local(i) if routine.by_var.get(*i) == Some(&false)) {
            self.report_clear(old)?;
            self.report_mark_started(old, Started::Raised);
        } else {
            let fresh = self.report_fresh_instance(old);
            self.report_mark_started(&fresh, Started::Raised);
            self.ext_close_follows(old, &fresh);
            self.write(place, Value::Codeunit(fresh), f)?;
        }
        r
    }

    /// A use of a report variable. One whose instance was replaced runs OnInitReport again. The instance a raised RunModal
    /// left stays marked until a Clear, so every test that uses it passes through assumption `report-run-modal-raised`.
    pub(super) fn start_again(&mut self, inst: &Inst) {
        if std::mem::take(&mut inst.borrow_mut().rerun) {
            inst.borrow_mut().initialized = false;
        }
        let of = Rc::as_ptr(inst);
        if (self.report.report_started.iter()).any(|(w, how)| *how == Started::Raised && w.as_ptr() == of) {
            assume(Assumption::ReportRunModalRaised);
        }
    }

    /// Whether a Run or RunModal of `inst` runs now.
    fn runs_by_run(&self, inst: &Inst) -> bool {
        (self.report.report_running.iter()).any(|r| r.by_run && r.inst.as_ptr() == Rc::as_ptr(inst))
    }

    /// A Run or RunModal (`id`) of report variable `inst` from the routine of instance `running`, refused when the variable
    /// already ran. The refused call leaves the variable fresh (corpus:"LT P141 S Tests"/P141_StoredAfterRun_RunAgain,
    /// corpus:"LT TN SV Body Filter Tests"/RunModalTwice_SameVariable_SecondIsRefused `ran=No parent=[] child=[]`), except the bare
    /// `RunModal()` in a procedure of the instance (corpus:"LT Y40 BRR Tests"/Y40_BareRunModal_SecondCallOnSameVariable
    /// `found=Yes visited=2`).
    pub(super) fn variable_run_again(&mut self, id: BuiltinId, inst: &Inst, running: &Inst) -> Result<(), Signal> {
        let now = if id == ids::REPORT_RUN_1 {
            Started::Run
        } else {
            Started::RunModal
        };
        let own = Rc::ptr_eq(running, inst);
        let page = !own && self.request_page_on(inst)?;
        let ended = match self.write_stops_page(inst, page) {
            Ok(()) if self.report_started_before(inst, now, true) => already_run(),
            Ok(()) => return Ok(()),
            Err(stopped) => stopped,
        };
        if !own {
            // A pending write also stops a variable that only quit: it was not refused for a run, so it gets no mark.
            let ran = self.report.has_run(inst);
            self.report_clear(inst)?;
            if ran {
                self.report_mark_started(inst, Started::Refused);
            }
        }
        Err(ended)
    }

    /// The request page switch of a report variable. An Execute leaves it off, also after a `UseRequestPage`
    /// (corpus-pr3119:"H8 Init State Tests"/Execute_LeavesPageOff).
    fn request_page_on(&self, inst: &Inst) -> Result<bool, Signal> {
        let schema = self.report_schema(inst)?;
        let slot = schema.report().request_flag_slot;
        let after_execute = matches!(
            inst.borrow().globals[slot],
            Value::Integer(REQUEST_PAGE_UNPINNED_GETTER | REQUEST_PAGE_OFF_UNPINNED_GETTER)
        );
        Ok(!after_execute && Self::report_shows_page(inst, &schema)?)
    }

    /// Notes that `inst` was started by `how`.
    pub(crate) fn report_mark_started(&mut self, inst: &Inst, how: Started) {
        let of = Rc::as_ptr(inst);
        self.report
            .report_started
            .retain(|(w, h)| w.strong_count() > 0 && (w.as_ptr() != of || *h == Started::Raised));
        self.report.report_started.push((Rc::downgrade(inst), how));
    }

    /// Whether report variable `inst`, about to be started by `now`, was started before: BC runs one instance once. A second Run or
    /// RunModal and a second Execute or RunRequestPage raise the error, a second SaveAs answers false with it, and nothing runs.
    /// Pinned for a call after the same call and for RunRequestPage after RunModal
    /// (corpus:"LT RpT Request Page"/UseRequestPageFalse_RunModalAndRunRequestPage). Every other pair of calls, and the run after a
    /// refused one, is assumption `report-variable-started-once`. A use without a cell (`measured` false) does not see a
    /// [`Started::Uncounted`] mark, so it keeps the answer it has without the table of `variable_state.rs`. It sees the
    /// mark of a variable whose OnInitReport raised once: without that table the use counted there.
    pub(super) fn report_started_before(&mut self, inst: &Inst, now: Started, measured: bool) -> bool {
        let of = Rc::as_ptr(inst);
        let starts = &self.report.report_started;
        let Some(at) = starts
            .iter()
            .position(|(w, h)| w.as_ptr() == of && *h != Started::Raised)
        else {
            return false;
        };
        let first = self.report.report_started[at].1;
        if first == Started::Uncounted {
            // Where OnInitReport had raised, main counted the use: that answer stays for a use without a cell.
            if !measured && !self.report.raised_once(inst) {
                return false;
            }
            assume(Assumption::ReportHtmlSaveInit);
        } else if first != now && (first, now) != (Started::RunModal, Started::RequestPage) {
            assume(Assumption::ReportVariableStartedOnce);
        }
        if first == Started::Refused {
            self.report.report_started.swap_remove(at);
        }
        first != Started::Refused
    }

    /// A RunModal of the instance that is running now (the bare `RunModal()` in a procedure its OnPreReport calls) raises the
    /// error and runs nothing; the run goes on (corpus:"LT Y40 BRR Tests"/Y40_BareRequestOptionsPage_Caption,
    /// Y40_BareRunModal_InsidePreReport, corpus master ac3499d6). A Run there is not pinned.
    pub(super) fn run_of_running_instance(&self, id: al_ir::BuiltinId, inst: &Inst) -> Result<(), Signal> {
        if !self.runs_by_run(inst) {
            return Ok(());
        }
        if id == ids::REPORT_RUN_1 {
            return unsupported("Report.Run of the report instance that is running (not pinned)");
        }
        Err(already_run())
    }

    /// `Rep.Print(Parameters)`: on a variable that quit it runs nothing (`None`), and on one that ran it raises
    /// (`variable_state.rs`). Every other Print prints the report of the answer.
    pub(super) fn report_print_variable(
        &mut self,
        receiver: Option<Value>,
        args: &[Value],
    ) -> Result<Option<Schema>, Signal> {
        let measured = match (&receiver, args) {
            (Some(Value::Codeunit(inst)), [Value::Text(p)]) => p.is_empty() && self.states_measured(inst),
            _ => false,
        };
        if !measured {
            let inst = self.report_instance(receiver, InitQuit::Refuses)?.0;
            return self.report_schema(&inst).map(Some);
        }
        let (inst, quit) = self.report_instance_after_quit(receiver, InitQuit::Stops, true)?;
        if self.report.has_run(&inst) {
            assume(Assumption::ReportHtmlSaveInit);
            return Err(already_run());
        }
        if quit {
            assume(Assumption::ReportHtmlSaveInit);
            self.note_uncounted_run(&inst);
            return Ok(None);
        }
        self.report_schema(&inst).map(Some)
    }

    /// Report `arg` (a number) is processing-only and declares UseSystemPrinter: the shape whose `Print` is pinned.
    pub(super) fn report_print_runs_as_execute(&self, arg: Option<&Value>) -> bool {
        let Some(Value::Integer(n)) = arg else { return false };
        let objects = &self.engine.program.objects;
        super::report_numbered(objects, *n).is_some_and(|i| {
            objects[i].report.as_ref().is_some_and(|r| r.processing_only)
                && self.object_property(i, "UseSystemPrinter").is_some()
        })
    }
}

impl Session {
    /// The `UseRequestPage()` getter. In a trigger of the run that is running now (Run, RunModal or Execute), read in the
    /// report's own code through `CurrReport.` or bare, with or without parentheses, it answers whether this run showed its
    /// request page: OnPreReport, OnPreDataItem, OnAfterGetRecord, OnPostDataItem, OnPostReport and the request page's
    /// OnOpenPage (corpus:"RPT UseRp Read Tests", BC 27, 28 and 29; al-runner issues
    /// 7413, 7414):
    /// - a variable's `UseRequestPage(false)` with Run and RunModal, static Run and RunModal with RequestWindow false, and
    ///   `Execute` with empty parameters answer false (corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_Run, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetFalse_RunModal, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunModalFalse, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_Run_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_RunRequestPageThenExecute); so does a report declaring `UseRequestPage = false`
    ///   run by a variable never set (corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_VariableDefault_RunModal, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_StaticRunTrue);
    /// - a run that showed its page answers true, also the variable's `UseRequestPage(true)` on such a report (corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_Run_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableSetTrue_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunTrue_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_StaticRunModalTrue_RequestPageOk, corpus:"RPT UseRp Read Tests"/UseRp_Read_VariableDefault_RunModal_RequestPageCancel, corpus:"RPT UseRp Read Tests"/UseRp_Read_ExecuteEmptyParameters, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_VariableSetTrue_RunModal_RequestPageOk, corpus:"RPT UseRp Read Tests"/OkHandlerA, corpus:"RPT UseRp Read Tests"/CancelHandlerA);
    /// - `Execute` with the parameters RunRequestPage returned answers false in OnOpenPage, which it runs (corpus:"RPT UseRp Read Tests"/UseRp_Read_RunRequestPageThenExecute, corpus:"RPT UseRp Read Tests"/UseRp_Read_PropertyFalse_VariableDefault_RunModal).
    ///
    /// Anywhere else it answers what the next Run does (`report_shows_page`): OnInitReport (it reads the property:
    /// corpus:"LT P147 Urp InitGet Test"/P147_Urp_InitGet_RunWithoutRequestPage, the probe above `init Yes/Yes/Yes`), a report variable that is
    /// not running, the other request page triggers, a reportextension's triggers, a trigger of another report the run
    /// started from, and a Print run as an Execute (none of them pinned). A static `RunModal(id, false)` keeps its
    /// OnPreReport answer false there (corpus:"LT P147 Urp PreGet Test"/PwTryRunVarNoRp, corpus:"LT P147 Urp PreGet Test"/PW_Urp_PreGet_RunModalWithoutRequestPage).
    pub(super) fn use_request_page_getter(
        &self,
        inst: &Inst,
        schema: &Schema,
        own_code: bool,
    ) -> Result<Value, Signal> {
        if let Some(shows_page) = self.running_page_answer(inst).filter(|_| own_code) {
            return Ok(Value::Boolean(shows_page));
        }
        let slot = schema.report().request_flag_slot;
        if matches!(self.report.report_trigger, Some((_, TrigKind::Pre)))
            && matches!(
                inst.borrow().globals[slot],
                Value::Integer(REQUEST_PAGE_OFF_UNPINNED_GETTER)
            )
        {
            return Ok(Value::Boolean(false));
        }
        Ok(Value::Boolean(Self::report_shows_page(inst, schema)?))
    }

    /// Whether the innermost running report is `inst` and the code runs in one of the triggers `use_request_page_getter`
    /// pins for that run: then whether the run showed its request page. A report trigger counts when the run entered it
    /// (deeper than the run's start); the request page's OnOpenPage when it is the one page trigger the run opened and no
    /// report trigger of the run has started.
    fn running_page_answer(&self, inst: &Inst) -> Option<bool> {
        let run = self.report.report_running.last()?;
        if !run.answers_getter || !run.inst.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)) {
            return None;
        }
        let in_run = |depth: usize| depth > run.depth;
        let report_trigger = matches!(
            self.report.report_trigger,
            Some((
                depth,
                TrigKind::Pre | TrigKind::PreItem | TrigKind::Row | TrigKind::PostItem | TrigKind::PostReport
            )) if in_run(depth)
        );
        let open_page = self.pages.trigger_kinds.len() == run.page_triggers + 1
            && (self.pages.trigger_kinds.last()).is_some_and(|t| t.kind == crate::pages::TriggerKind::OpenPage)
            && !self.report.report_trigger.is_some_and(|(depth, _)| in_run(depth));
        (report_trigger || open_page).then_some(run.shows_page)
    }
}

/// The error of a report variable that already ran (corpus:"LT P105 TotArr Tests"/P105_CreateTotals_Array_RunTwice; the code:
/// corpus:"LT Y40 BRR Tests"/Y40_BareRunModal_SecondCallOnSameVariable, corpus:"LT PnB SaveAs Xml"/PW_SecondSaveAs_LastErrorCode).
pub(super) fn already_run_error() -> al_builtins::native::AlError {
    al_builtins::native::AlError {
        message: "The object has been run. Use the function CLEAR(Report).".into(),
        code: "ObjectHasAlreadyBeenRun".into(),
        call_stack: String::new(),
        ..Default::default()
    }
}

pub(super) fn already_run() -> Signal {
    Signal::Error(Box::new(already_run_error()))
}
