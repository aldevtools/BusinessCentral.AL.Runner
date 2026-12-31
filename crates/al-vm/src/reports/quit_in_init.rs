//! `CurrReport.Quit` in OnInitReport of the report corpus:report:"LT RqI Quit Proc" measures, for the ways to
//! start it that a quit stopped only by refusing before (al-runner issue 7964 item 3; corpus:"LT RqI Quit OnInit"):
//! RunRequestPage on a variable with no argument and the static one with the id alone or the id and '' answer '' and open
//! no page, an Xml SaveAs to a stream answers false and writes nothing, and `UseRequestPage(false)` as the first use of a variable quits so that its next Run or RunModal runs
//! nothing (a Clear gives the variable a new instance, which does not hold it). A Run, RunModal or Execute that runs
//! OnInitReport itself already stopped there (`REPORT_RUN_1 | REPORT_RUNMODAL_1`, `REPORT_EXECUTE_1`, the static forms)
//! and is not changed here.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// How a caller of [`Session::report_instance`] takes a quit in the OnInitReport its first use runs.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum InitQuit {
    /// The method cannot stop the report: a quit refuses.
    Refuses,
    /// The method stops: it gets the quit back.
    Stops,
    /// Run and RunModal of a variable: they stop, and also take the quit a `UseRequestPage(false)` deferred.
    StopsTakingDeferred,
    /// `UseRequestPage(false)`: a quit in the measured report is kept for the next Run or RunModal.
    Defers,
}

impl InitQuit {
    /// How `UseRequestPage` on `receiver` with argument `arg` takes a quit: `UseRequestPage(false)` on a variable as its first
    /// use keeps it (corpus:"LT RqI Quit OnInit"/Quit_ThenUseRequestPageFalseRun); every other form refuses it.
    pub(super) fn of_use_request_page(receiver: &Option<Value>, arg: Option<&Value>) -> Self {
        if receiver.is_some() && matches!(arg, Some(Value::Boolean(false))) {
            InitQuit::Defers
        } else {
            InitQuit::Refuses
        }
    }
}

/// A quit in OnInitReport before a method that cannot stop the report, or of a report the probe did not measure.
const QUIT_BEFORE_NON_RUN: &str =
    "CurrReport.Quit in OnInitReport before a method that does not run the report (not pinned)";

impl Session {
    /// The report instance behind a receiver, initialised: the first use of a report variable
    /// runs `OnInitReport` (corpus:"Test OnInitReport Timing"/ReportVarFirstUse_RunsOnInitReport_BeforeRunIsCalled).
    /// Returns whether that trigger quit the report; `how` says what a quit does ([`InitQuit`]).
    pub(super) fn report_instance(&mut self, receiver: Option<Value>, how: InitQuit) -> Result<(Inst, bool), Signal> {
        match receiver {
            Some(Value::Codeunit(rc)) => {
                self.admit_start(rc.borrow().object as usize, Start::Variable)?;
                if how == InitQuit::StopsTakingDeferred && self.quit_deferred_on(&rc) {
                    return Ok((rc.clone(), self.take_deferred_quit(&rc)));
                }
                self.refuse_after_kept_quit(&rc)?;
                // Still initialized here after OnInitReport raised: this use did not run it again, and no later one does.
                if rc.borrow().initialized && !rc.borrow().rerun {
                    self.report.keep_raised_init(&rc);
                }
                // Used again after a Run, it is a new instance: OnInitReport runs.
                // A second Run on one variable runs OnInitReport again (corpus:"LT RpT Trigger Order"/VariableRun_Twice_InitReportEachTime
                // VariableRun_Twice_InitReportEachTime; corpus:"LT PnH Ext Tests"/One_Extension_Variable_RunTwice_ExtensionGlobals).
                if std::mem::take(&mut rc.borrow_mut().rerun) {
                    rc.borrow_mut().initialized = false;
                }
                let first = !rc.borrow().initialized;
                let quit = first && self.report_init(&rc)?;
                if first && !quit && matches!(how, InitQuit::Refuses | InitQuit::Defers) {
                    self.used_first_without_start(&rc)?;
                }
                match how {
                    InitQuit::Defers if quit => self.defer_quit(&rc).map(|()| (rc, false)),
                    InitQuit::Refuses if quit => unsupported(QUIT_BEFORE_NON_RUN),
                    _ => Ok((rc, quit)),
                }
            }
            other => unsupported(format!("a Report method on {}", other.describe())),
        }
    }

    /// [`Self::report_instance`] for `Run`, `Execute('')` and the Html and Xml saves to a stream (`measured`), which
    /// run a raised OnInitReport again (`rerun_raised_init`). Where that run called `CurrReport.Quit`, now or at an
    /// earlier use, the use gets a quit: it runs nothing and raises nothing
    /// (corpus-pr3119:"H8 Init State Tests"/Rdlc_RaiseThenQuits, corpus-pr3119:"H8 Init State Tests"/Rdlc_Quit;
    /// assumption `report-html-save-init`). A quit that such a use ran itself is forgotten after it: what the next one
    /// does is not measured, and it keeps main's answer. So does `Run` of a report with a request page.
    pub(super) fn report_instance_after_quit(
        &mut self,
        receiver: Option<Value>,
        how: InitQuit,
        measured: bool,
    ) -> Result<(Inst, bool), Signal> {
        if !measured {
            return self.report_instance(receiver, how);
        }
        let had = matches!(&receiver, Some(Value::Codeunit(i)) if self.report.quit_rerun(i));
        self.rerun_at_method(&receiver, true);
        let (inst, quit) = self.report_instance(receiver, how)?;
        let object = inst.borrow().object as usize;
        let run_with_page = how == InitQuit::StopsTakingDeferred
            && self.engine.program.objects[object]
                .report
                .as_ref()
                .is_some_and(|r| r.has_request_page);
        let silent = self.report.quit_rerun(&inst) && !run_with_page;
        if !had {
            self.report.forget_quit_rerun(&inst);
        }
        if silent {
            assume(Assumption::ReportHtmlSaveInit);
        }
        Ok((inst, quit || silent))
    }

    /// The report the probe measured (corpus:report:"LT RqI Quit Proc"):ProcessingOnly (corpus:report:"LT RqI Quit Proc"), a request page (corpus:report:"LT RqI Quit Proc") without
    /// an OnInit trigger, no UseRequestPage property, no report extension.
    pub(super) fn quit_in_init_measured(&self, schema: &Schema) -> bool {
        let r = schema.report();
        let page = self.engine.program.objects[schema.object].page.as_ref();
        r.processing_only
            && r.has_request_page
            && r.use_request_page.is_none()
            && r.extensions.is_empty()
            && page.is_some_and(|p| p.ext_triggers.is_empty() && p.triggers.iter().all(|(n, _)| n != "oninit"))
    }

    /// Refuses every use of `inst` while it holds the quit `UseRequestPage(false)` kept: the probe runs the variable's Run or
    /// RunModal right after it (:265, :305, :355), and only those take the quit ([`InitQuit::StopsTakingDeferred`]). Called
    /// for every Report method on a variable (`report_builtin`, `report_instance`) and every call of one of its procedures
    /// (`first_use`).
    pub(crate) fn refuse_after_kept_quit(&self, inst: &Inst) -> Result<(), Signal> {
        if self.quit_deferred_on(inst) {
            return unsupported(
                "a use of a report variable after CurrReport.Quit in OnInitReport of UseRequestPage(false) (not pinned)",
            );
        }
        Ok(())
    }

    /// [`Self::refuse_after_kept_quit`] for Report method `id` on a variable, other than the Run and RunModal that take the quit.
    pub(super) fn refuse_method_after_kept_quit(
        &self,
        id: al_ir::BuiltinId,
        receiver: &Option<Value>,
    ) -> Result<(), Signal> {
        match receiver {
            Some(Value::Codeunit(rc)) if !matches!(id, ids::REPORT_RUN_1 | ids::REPORT_RUNMODAL_1) => {
                self.refuse_after_kept_quit(rc)
            }
            _ => Ok(()),
        }
    }

    /// Whether `inst` holds a quit that `UseRequestPage(false)` deferred.
    pub(super) fn quit_deferred_on(&self, inst: &Inst) -> bool {
        self.report
            .report_quit_deferred
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
    }

    /// The quit of the OnInitReport that `UseRequestPage(false)` ran as the first use of `inst` (:265, :305, :355): kept for the
    /// next Run or RunModal. Any other report than the measured one refuses.
    pub(super) fn defer_quit(&mut self, inst: &Inst) -> Result<(), Signal> {
        let schema = self.report_schema(inst)?;
        if !self.quit_in_init_measured(&schema) {
            return unsupported(QUIT_BEFORE_NON_RUN);
        }
        self.report.report_quit_deferred.retain(|w| w.strong_count() > 0);
        self.report.report_quit_deferred.push(Rc::downgrade(inst));
        Ok(())
    }

    /// Takes the deferred quit of `inst` for its Run or RunModal (:265 Run, :305 RunModal, :355 the first of two Runs).
    pub(super) fn take_deferred_quit(&mut self, inst: &Inst) -> bool {
        let had = self.quit_deferred_on(inst);
        if had {
            self.report
                .report_quit_deferred
                .retain(|w| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst)));
        }
        had
    }

    /// RunRequestPage after a quit in OnInitReport: '' and no page, for the measured report and the argument shapes the probe
    /// measured (`request_page_args_measured`); any other refuses.
    pub(super) fn request_page_after_quit(
        &mut self,
        schema: &Schema,
        static_form: bool,
        args: &[Value],
    ) -> Result<Value, Signal> {
        if !(request_page_args_measured(static_form, args) && self.quit_in_init_measured(schema)) {
            return unsupported("CurrReport.Quit in OnInitReport of a RunRequestPage (not pinned)");
        }
        Ok(Value::Text("".into()))
    }

    /// An Xml SaveAs to a stream with its answer used after a quit in OnInitReport (:325 variable, :335 static): false and
    /// nothing written, for the measured report; any other refuses.
    pub(super) fn save_as_after_quit(
        &mut self,
        schema: &Schema,
        stream: bool,
        result_used: bool,
    ) -> Result<Value, Signal> {
        if !(stream && result_used && self.quit_in_init_measured(schema)) {
            return unsupported("CurrReport.Quit in OnInitReport of a SaveAs of a processing-only report (not pinned)");
        }
        Ok(Value::Boolean(false))
    }
}

/// The RunRequestPage arguments the probe measured after a quit in OnInitReport: the variable form with no argument (:154, test
/// :235), the static form with the report id alone (:156, test :245) and with the report id and the empty Text (:204, test
/// :255). A parameters string that is not empty is not measured.
fn request_page_args_measured(static_form: bool, args: &[Value]) -> bool {
    match (static_form, args) {
        (false, []) | (true, [_]) => true,
        (true, [_, Value::Text(parameters)]) => parameters.is_empty(),
        _ => false,
    }
}
