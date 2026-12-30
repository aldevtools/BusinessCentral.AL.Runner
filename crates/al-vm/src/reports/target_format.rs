//! `CurrReport.TargetFormat()`: the output format of the running report. Each run that a start method opens
//! pushes its value here and pops it when it ends, so a nested run has its own value and the outer one is back
//! afterwards. Only the start paths and triggers that a corpus test or the `report-target-format` assumption covers
//! answer; everything else is refused.

use std::cell::RefCell;
use std::rc::{Rc, Weak};

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{Instance, Value};

use super::save_trigger_error::FailedSave;
use super::{Entry, Session, Signal, TrigKind, unsupported};
use crate::report_save::html_init::{HtmlLayout, html_layout};
use crate::reports::Inst;

/// The ordinal of `ReportFormat` member `None`.
const NONE: i32 = 0;

/// The value of one run of a report.
pub(crate) struct RunFormat {
    inst: Weak<RefCell<Instance>>,
    /// The `ReportFormat` ordinal, `None` for a start path that nothing measured.
    format: Option<i32>,
    /// A `SaveAs` of a report variable, or a save to a server file: measured under `report-target-format` only.
    assumed_only: bool,
    /// A save whose every trigger was read (`every_trigger_read`): OnPreDataItem and OnPostDataItem answer too.
    every_trigger: bool,
    /// OnInitReport before a save (`push_init_format`).
    init: bool,
    /// The call depth at the start of the run: a trigger of this run is deeper.
    depth: usize,
    /// The trigger being run is a reportextension's, whichever object's code it calls.
    ext_trigger: bool,
    /// An extension's `OnPostReport` is running. It has no `TrigKind`: the other report builtins keep what they had there.
    ext_post: bool,
}

impl Session {
    /// A run that `Run`, `RunModal`, `Execute` or `Print` starts. `None` is measured for `Run`, `RunModal` and
    /// `Execute` without a request page (corpus:"LT PnH CurrRpt Tests"/Members_Run, corpus:"LT PnH CurrRpt Tests"/Members_RunModal,
    /// corpus:"LT PnH CurrRpt Tests"/Members_Execute, corpus:"LT PnH CurrRpt Tests"/Members_VariableRun).
    pub(super) fn push_run_format(&mut self, inst: &Inst, entry: &Entry, shows_page: bool) {
        let measured = matches!(entry, Entry::Run | Entry::Execute(_)) && !shows_page;
        self.push_format(inst, measured.then_some(NONE));
    }

    /// A save to a stream: the value is its format. Measured for the static `Report.SaveAs`: Xml
    /// (corpus:"LT CI Report Run Leads"/PostReport_ReportRun_ReportRunModal_SaveAs), Word and Excel
    /// (corpus:"LT CI Report Run Leads"/SaveAs_RdlcOnly_WordExcel), Pdf and Html
    /// (corpus:"LT CI Report Run Leads"/TargetFormat_PageNo_WordDefaultLayout, not run here yet: its layout selection),
    /// for a report variable's `SaveAs` with Pdf, and to a stream or a server file where [`Self::every_trigger_read`]
    /// (`report-target-format`).
    pub(super) fn push_save_format(&mut self, inst: &Inst, call: &FailedSave<'_>) {
        let every_trigger = self.every_trigger_read(inst, call);
        let stream = call.stream && (!call.by_variable || call.format == "Pdf");
        let ordinal = al_builtins::sysenum::members("reportformat")
            .and_then(|m| m.iter().position(|m| *m == call.format))
            .and_then(|p| i32::try_from(p).ok());
        let run = self.push_format(inst, ordinal.filter(|_| stream || every_trigger));
        run.assumed_only = call.by_variable || !call.stream;
        run.every_trigger = every_trigger;
    }

    /// The saves whose every trigger the cells read: static, without a parameters string or a RecordRef, of an RDLC-default
    /// report without extensions; as Pdf, Word, Excel and Xml, to a stream and to a server file
    /// (corpus-pr3119:"H8 TargetFormat Tests"/Rdlc_Stream, corpus-pr3119:"H8 TargetFormat Tests"/RdlcWord_ServerFile,
    /// corpus-pr3119:"H8 TargetFormat Tests"/Legacy_ServerFile).
    fn every_trigger_read(&self, inst: &Inst, call: &FailedSave<'_>) -> bool {
        let object = inst.borrow().object as usize;
        let program = &self.engine.program;
        !call.by_variable
            && call.no_parameters
            && !call.record_ref
            && html_layout(program, object) == Some(HtmlLayout::Unsupported)
            && program.objects[object]
                .report
                .as_ref()
                .is_some_and(|r| r.extensions.is_empty())
    }

    /// OnInitReport of a static save reads `None`, whatever the format of the save
    /// (corpus-pr3119:"H8 TargetFormat Tests"/Rdlc_Stream), also with a reportextension before the Html save that the layout
    /// cannot give (corpus-pr3119:"H8 Html Save Tests"/Ext_Stream_Html). Under `report-target-format`.
    pub(super) fn push_init_format(&mut self, inst: &Inst, call: &FailedSave<'_>) {
        let read =
            self.every_trigger_read(inst, call) || self.html_save_layout(inst, call) == Some(HtmlLayout::Unsupported);
        self.push_format(inst, read.then_some(NONE)).init = true;
    }

    fn push_format(&mut self, inst: &Inst, format: Option<i32>) -> &mut RunFormat {
        self.report.target_formats.push(RunFormat {
            inst: Rc::downgrade(inst),
            format,
            assumed_only: false,
            every_trigger: false,
            init: false,
            depth: self.depth,
            ext_trigger: false,
            ext_post: false,
        });
        self.report.target_formats.last_mut().expect("pushed above")
    }

    pub(super) fn pop_format(&mut self) {
        self.report.target_formats.pop();
    }

    /// Notes whose trigger starts in the innermost run. Returns what `leave_trigger` puts back.
    pub(super) fn enter_trigger(&mut self, owner: &Inst) -> bool {
        let extension = owner.borrow().base.is_some();
        self.report
            .target_formats
            .last_mut()
            .is_some_and(|run| std::mem::replace(&mut run.ext_trigger, extension))
    }

    pub(super) fn leave_trigger(&mut self, outer: bool) {
        if let Some(run) = self.report.target_formats.last_mut() {
            run.ext_trigger = outer;
        }
    }

    /// An extension's `OnPostReport`, marked so that `TargetFormat` answers in it.
    pub(super) fn call_ext_post_report(&mut self, object: usize, routine: usize, inst: Inst) -> Result<(), Signal> {
        self.mark_ext_post(true);
        let r = self.call(object, routine, inst, Vec::new());
        self.mark_ext_post(false);
        r.map(drop)
    }

    fn mark_ext_post(&mut self, on: bool) {
        if let Some(run) = self.report.target_formats.last_mut() {
            run.ext_post = on;
        }
    }

    /// `CurrReport.TargetFormat()` in `running`, the code of a report or of a reportextension.
    pub(super) fn report_target_format(&mut self, running: &Inst) -> Result<Value, Signal> {
        let base = running.borrow().base.clone();
        let extension_code = base.is_some();
        let report = match base {
            Some(base) => base.upgrade(),
            None => Some(running.clone()),
        };
        let run = self
            .report
            .target_formats
            .last()
            .filter(|run| run.inst.upgrade().zip(report).is_some_and(|(a, b)| Rc::ptr_eq(&a, &b)));
        // Only a trigger entered inside this run: an outer report's trigger says nothing about this one.
        let kind = self
            .report
            .report_trigger
            .filter(|(depth, _)| self.depth >= *depth && run.is_some_and(|run| *depth > run.depth))
            .map(|(_, kind)| kind);
        // A reportextension's trigger stays one when it calls a procedure of the report.
        let ext_post = run.is_some_and(|run| run.ext_post);
        let extension = extension_code || ext_post || run.is_some_and(|run| run.ext_trigger);
        // The triggers the corpus reads it in: the report's four, and a reportextension's three report triggers.
        let measured = match kind {
            Some(TrigKind::Pre | TrigKind::PreRendering) => true,
            Some(TrigKind::Row | TrigKind::PostReport) => !extension,
            Some(TrigKind::PreItem | TrigKind::PostItem) if run.is_some_and(|run| run.every_trigger) => !extension,
            _ => ext_post || run.is_some_and(|run| run.init),
        };
        // Pinned in the merged corpus: the report's own `OnPreReport`, not under a variable's `SaveAs` or a save to a file.
        let pinned = !extension && kind == Some(TrigKind::Pre) && run.is_some_and(|run| !run.assumed_only);
        let format = run.and_then(|run| run.format).filter(|_| measured);
        let (Some(format), Some(members)) = (format, al_builtins::sysenum::option_members("reportformat")) else {
            return unsupported(
                "CurrReport.TargetFormat() here (measured: in OnPreReport, OnAfterGetRecord, OnPreRendering and OnPostReport of the \
                 report and in OnPreReport, OnPreRendering and OnPostReport of a reportextension, under Report.SaveAs to a stream \
                 and under Run, RunModal and Execute without a request page; in every trigger under a static save of an RDLC \
                 report without extensions)",
            );
        };
        if !pinned {
            assume(Assumption::ReportTargetFormat);
        }
        Ok(Value::Option(format, members.into()))
    }
}
