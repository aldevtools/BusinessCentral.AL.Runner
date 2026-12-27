//! `CurrReport.TargetFormat()`: the output format of the running report. Each run that a start method opens
//! pushes its value here and pops it when it ends, so a nested run has its own value and the outer one is back
//! afterwards. Only the start paths and triggers that a corpus test or an assumption covers answer; everything else
//! is refused.

use std::cell::RefCell;
use std::rc::{Rc, Weak};

use al_builtins::value::{Instance, Value};

use super::{Entry, SaveTarget, Session, Signal, TrigKind, unsupported};
use crate::reports::Inst;

/// The ordinal of `ReportFormat` member `None`.
const NONE: i32 = 0;

/// The value of one run of a report.
pub(crate) struct RunFormat {
    inst: Weak<RefCell<Instance>>,
    /// The `ReportFormat` ordinal, `None` for a start path that nothing measured.
    format: Option<i32>,
}

impl Session {
    /// A run that `Run`, `RunModal`, `Execute` or `Print` starts. `None` is measured for `Run`, `RunModal` and
    /// `Execute` without a request page (corpus:"LT PnH CurrRpt Tests"/Members_Run, corpus:"LT PnH CurrRpt Tests"/Members_RunModal,
    /// corpus:"LT PnH CurrRpt Tests"/Members_Execute, corpus:"LT PnH CurrRpt Tests"/Members_VariableRun).
    pub(super) fn push_run_format(&mut self, inst: &Inst, entry: &Entry, shows_page: bool) {
        let measured = matches!(entry, Entry::Run | Entry::Execute(_)) && !shows_page;
        self.push_format(inst, measured.then_some(NONE));
    }

    /// A save. Measured for the static `Report.SaveAs` to a stream: the value is its format
    /// (corpus:"LT CI Report Run Leads"/TargetFormat_PageNo_WordDefaultLayout, corpus:"LT CI Report Run Leads"/TargetFormat_PageNo_NoLayout,
    /// corpus:"LT CI Report Run Leads"/SaveAs_RdlcOnly_WordExcel, corpus:"LT CI Report Run Leads"/ExcelOnly_Run_RunModal_Execute_Print_SaveAs).
    pub(super) fn push_save_format(&mut self, inst: &Inst, format: &str, target: &SaveTarget, is_static: bool) {
        let measured = is_static && matches!(target, SaveTarget::Stream(_));
        let ordinal = al_builtins::sysenum::members("reportformat")
            .and_then(|m| m.iter().position(|m| *m == format))
            .and_then(|p| i32::try_from(p).ok());
        self.push_format(inst, ordinal.filter(|_| measured));
    }

    fn push_format(&mut self, inst: &Inst, format: Option<i32>) {
        self.report.target_formats.push(RunFormat {
            inst: Rc::downgrade(inst),
            format,
        });
    }

    pub(super) fn pop_format(&mut self) {
        self.report.target_formats.pop();
    }

    /// `CurrReport.TargetFormat()` in `running`, the code of a report or of a reportextension.
    pub(super) fn report_target_format(&mut self, running: &Inst) -> Result<Value, Signal> {
        let kind = match self.report.report_trigger {
            Some((depth, kind)) if self.depth >= depth => Some(kind),
            _ => None,
        };
        // `OnPreReport` of the report itself (the corpus cases above read it there).
        let own_report = running.borrow().base.is_none();
        let format = self
            .report
            .target_formats
            .last()
            .filter(|run| run.inst.upgrade().is_some_and(|i| Rc::ptr_eq(&i, running)))
            .and_then(|run| run.format)
            .filter(|_| own_report && kind == Some(TrigKind::Pre));
        let (Some(format), Some(members)) = (format, al_builtins::sysenum::members("reportformat")) else {
            return unsupported(
                "CurrReport.TargetFormat() here (measured: in OnPreReport of the report, under Report.SaveAs to a stream and under Run, RunModal and Execute without a request page)",
            );
        };
        let members: std::sync::Arc<[String]> = members.iter().map(|m| m.to_string()).collect();
        Ok(Value::Option(format, members))
    }
}
