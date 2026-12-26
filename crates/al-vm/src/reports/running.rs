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
    /// Nothing started: the test's [ReportHandler] took every call so far (`Session::report_handler_takes`).
    Handed,
}

impl Session {
    /// `Print` of a report with a bound `[ReportHandler]`, with one text as parameters: the handler takes it, or a processing-only
    /// report runs as by an Execute (assumption `report-handler-nested-run`). Measured with an empty text of a variable, and in a
    /// handler of the report that takes it with any text and for the static call. Returns whether it was one of these.
    pub(super) fn handler_prints(
        &mut self,
        id: BuiltinId,
        inst: &Inst,
        schema: &Schema,
        args: &[Value],
    ) -> Result<bool, Signal> {
        let by_variable = id == ids::REPORT_PRINT_1;
        let text = match args {
            [Value::Text(text)] if by_variable => text,
            [_, Value::Text(text)] if !by_variable => text,
            _ => return Ok(false),
        };
        let taken = self.report_handler_takes(schema, false, false);
        let in_handler = taken && self.in_handler_of(schema.object);
        let bound = self.has_page_handler(UiKind::Report, schema.object as u32);
        if !(in_handler || bound && by_variable && text.is_empty()) {
            return Ok(false);
        }
        assume(Assumption::ReportHandlerNestedRun);
        if self.report_started_before(inst, Started::Execute, taken) {
            return Err(already_run());
        }
        self.report_mark_call(inst, Started::Execute, taken);
        if !by_variable && self.report_init(inst)? {
            return unsupported("CurrReport.Quit in OnInitReport of a Report.Print (not pinned)");
        }
        self.flag_off_by_execute(inst, schema, taken, |s| {
            s.report_run(inst, schema, Entry::Print, false, None, false)
        })?;
        Ok(true)
    }

    /// Whether the handler takes a Run or RunModal of report variable `inst`. Read before the run: the handler can change the flag.
    pub(super) fn handler_takes_variable_run(&self, inst: &Inst, quit: bool) -> Result<bool, Signal> {
        let schema = self.report_schema(inst)?;
        if quit || !self.has_page_handler(UiKind::Report, schema.object as u32) {
            return Ok(false);
        }
        Ok(self.report_handler_takes(&schema, self.report_shows_page(inst, &schema)?, false))
    }

    /// A Run or RunModal (`id`) of report variable `inst` from the routine of instance `running`, refused when the variable
    /// already ran. The refused call leaves the variable fresh (corpus:"LT P141 S Tests"/P141_StoredAfterRun_RunAgain,
    /// corpus:"LT TN SV Body Filter Tests"/RunModalTwice_SameVariable_SecondIsRefused `ran=No parent=[] child=[]`), except the bare
    /// `RunModal()` in a procedure of the instance (corpus:"LT Y40 BRR Tests"/Y40_BareRunModal_SecondCallOnSameVariable
    /// `found=Yes visited=2`).
    /// `taken`: the handler takes this call (`handler_takes_variable_run`), which is no start of the variable.
    pub(super) fn variable_run_again(
        &mut self,
        id: BuiltinId,
        inst: &Inst,
        running: &Inst,
        taken: bool,
    ) -> Result<(), Signal> {
        let now = if id == ids::REPORT_RUN_1 {
            Started::Run
        } else {
            Started::RunModal
        };
        if !self.report_started_before(inst, now, taken) {
            if taken {
                self.report_mark_call(inst, now, taken);
            } else {
                let of = Rc::as_ptr(inst);
                (self.report.report_started).retain(|(w, how)| w.as_ptr() != of || *how != Started::Handed);
            }
            return Ok(());
        }
        if !Rc::ptr_eq(running, inst) {
            self.report_clear(inst)?;
            self.report_mark_started(inst, Started::Refused);
        }
        Err(already_run())
    }

    /// Notes a call `how` of `inst`. One the handler takes starts nothing: it is noted only where nothing else is, so that a
    /// later call, which was refused before, can name its assumption (`report_started_before`).
    pub(super) fn report_mark_call(&mut self, inst: &Inst, how: Started, taken: bool) {
        let of = Rc::as_ptr(inst);
        if !taken {
            self.report_mark_started(inst, how);
        } else if !self.report.report_started.iter().any(|(w, _)| w.as_ptr() == of) {
            self.report_mark_started(inst, Started::Handed);
        }
    }

    /// A Run or RunModal (`how`) of `inst` ended: it was started, unless the handler took the call.
    pub(crate) fn report_mark_ended_run(&mut self, inst: &Inst, how: Started) {
        let of = Rc::as_ptr(inst);
        let handed = |(w, how): &(std::rc::Weak<_>, Started)| w.as_ptr() == of && *how == Started::Handed;
        if !self.report.report_started.iter().any(handed) {
            self.report_mark_started(inst, how);
        }
    }

    /// Notes that `inst` was started by `how`.
    pub(crate) fn report_mark_started(&mut self, inst: &Inst, how: Started) {
        let of = Rc::as_ptr(inst);
        self.report
            .report_started
            .retain(|(w, _)| w.strong_count() > 0 && w.as_ptr() != of);
        self.report.report_started.push((Rc::downgrade(inst), how));
    }

    /// Whether report variable `inst`, about to be started by `now`, was started before: BC runs one instance once. A second Run or
    /// RunModal and a second Execute or RunRequestPage raise the error, a second SaveAs answers false with it, and nothing runs.
    /// Pinned for a call after the same call and for RunRequestPage after RunModal
    /// (corpus:"LT RpT Request Page"/UseRequestPageFalse_RunModalAndRunRequestPage). Every other pair of calls, and the run after a
    /// refused one, is assumption `report-variable-started-once`.
    ///
    /// A call the handler takes (`taken`) starts nothing: nothing stops it, and it stops nothing (`report-handler-nested-run`).
    /// So of a report that is not processing-only only a SaveAs after a SaveAs raises, whatever stands between them.
    pub(super) fn report_started_before(&mut self, inst: &Inst, now: Started, taken: bool) -> bool {
        let of = Rc::as_ptr(inst);
        let Some(at) = self.report.report_started.iter().position(|(w, _)| w.as_ptr() == of) else {
            return false;
        };
        let first = self.report.report_started[at].1;
        if taken || first == Started::Handed {
            assume(Assumption::ReportHandlerNestedRun);
            return false;
        }
        if first != now && (first, now) != (Started::RunModal, Started::RequestPage) {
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
        if !self
            .report
            .report_running
            .iter()
            .any(|r| r.by_run && r.inst.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
        {
            return Ok(());
        }
        if id == ids::REPORT_RUN_1 {
            return unsupported("Report.Run of the report instance that is running (not pinned)");
        }
        Err(already_run())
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
        Ok(Value::Boolean(self.report_shows_page(inst, schema)?))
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
