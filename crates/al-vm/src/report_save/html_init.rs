//! The Html save of a report: whether its layouts can give Html ([`HtmlLayout`]), and OnInitReport before the
//! `ReportUnsupportedFormat` error of a report that cannot (assumption `report-html-save-init`, cells
//! corpus-pr3119:"H8 Html Save Tests" and corpus-pr3119:"H8 Html Matrix Tests"). The table's `Answer::FalseAfterInit`
//! rows call [`Session::init_before_format_error`]; `static_save_init` runs OnInitReport and answers its errors for
//! every save. A shape without a cell keeps the answer the table gave before.

use std::rc::Rc;

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, unsupported};
use al_builtins::value::Value;

use crate::reports::save_trigger_error::FailedSave;
use crate::reports::{Inst, Schema};
use crate::state::ReportState;
use crate::{Session, Signal};

use super::fact_report::request_page_code;

/// What the default layout of a report the cells measured does with Html. The default decides, not the other layouts.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum HtmlLayout {
    /// RDLC: the save ends with `ReportUnsupportedFormat` after OnInitReport. The `RDLCLayout` property alone
    /// (corpus-pr3119:"H8 Html Matrix Tests"/Legacy_InitNothing), or a rendering section, whatever Word, Excel and further
    /// RDLC layouts it has (corpus-pr3119:"H8 Html Matrix Tests"/TwoRdlc_InitNothing,
    /// corpus-pr3119:"H8 Html Matrix Tests"/RdlcTwoWord_InitNothing, corpus-pr3119:"H8 Html Matrix Tests"/RdlcExcel_InitNothing).
    Unsupported,
    /// A rendering section with one Word layout: the save writes Html (corpus-pr3119:"H8 Html Matrix Tests"/Word_InitNothing).
    Renders,
}

/// The answer for the report `object`; `None` for a declaration without a cell: ProcessingOnly, a missing layout file,
/// request page code, a layout of a reportextension. A reportextension with report triggers changes nothing
/// (corpus-pr3119:"H8 Html Save Tests"/Ext_Stream_Html).
pub(crate) fn html_layout(program: &al_ir::Program, object: usize) -> Option<HtmlLayout> {
    let report = program.objects[object].report.as_ref()?;
    if report.layout_file_missing
        || report.processing_only
        || !report.extension_layouts.is_empty()
        || request_page_code(program, object)
    {
        return None;
    }
    let kinds: Vec<&str> = report.rendering_layouts.iter().map(|l| l.kind.as_str()).collect();
    let section = report.layout_properties.is_empty() && !kinds.is_empty();
    if report.layout == al_ir::ReportLayout::Rdlc {
        let legacy = report.layout_properties == ["rdlc"] && kinds.is_empty();
        let measured = section && kinds.iter().all(|k| matches!(*k, "rdlc" | "word" | "excel"));
        return (legacy || measured).then_some(HtmlLayout::Unsupported);
    }
    (section && kinds == ["word"]).then_some(HtmlLayout::Renders)
}

impl ReportState {
    /// A new instance of the variable starts: what the last one did is forgotten.
    pub(crate) fn forget_run_marks(&mut self, inst: &Inst) {
        let other = |w: &std::rc::Weak<_>| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst));
        self.init_raised.retain(other);
        self.html_refused.retain(other);
        self.quit_rerun.retain(other);
        self.prepared.retain(other);
        self.rp_init_done.retain(other);
        self.rp_init_by_handler.retain(other);
        let of = Rc::as_ptr(inst);
        self.stored_taken
            .retain(|t| t.inst.strong_count() > 0 && t.inst.as_ptr() != of);
        self.rests_on_stored
            .retain(|w| w.strong_count() > 0 && w.as_ptr() != of);
    }

    /// A use without a cell: the variable whose OnInitReport raised counts as initialized from here on.
    pub(crate) fn keep_raised_init(&mut self, inst: &Inst) {
        self.init_raised
            .retain(|w| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst)));
    }

    /// Whether the Html save of this variable already ended with the format error.
    pub(crate) fn html_refused(&self, inst: &Inst) -> bool {
        marked(&self.html_refused, inst)
    }

    /// Remembers how this run of OnInitReport on `inst` ended: in an error, or with `CurrReport.Quit` in a run made
    /// again after a raised one (`quit_again`).
    pub(crate) fn note_init_run<T>(&mut self, inst: &Inst, run: &Result<T, Signal>, quit_again: bool) {
        self.init_raised
            .retain(|w| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst)));
        if matches!(run, Err(Signal::Error(_))) {
            self.init_raised.push(Rc::downgrade(inst));
        }
        if quit_again {
            assume(Assumption::ReportHtmlSaveInit);
            self.quit_rerun.push(Rc::downgrade(inst));
        }
    }

    pub(crate) fn quit_rerun(&self, inst: &Inst) -> bool {
        marked(&self.quit_rerun, inst)
    }

    pub(crate) fn forget_quit_rerun(&mut self, inst: &Inst) {
        self.quit_rerun
            .retain(|w| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst)));
    }

    pub(crate) fn init_raised(&self, inst: &Inst) -> bool {
        marked(&self.init_raised, inst)
    }
}

fn marked(list: &[std::rc::Weak<std::cell::RefCell<crate::Instance>>], inst: &Inst) -> bool {
    list.iter().any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
}

impl Session {
    /// A report variable whose OnInitReport raised is not initialized: every later use runs it again on fresh globals and
    /// raises again, and after a run without error the globals live on (corpus-pr3119:"H8 Html Globals Tests"/Variable_InitError,
    /// corpus-pr3119:"H8 Html Globals Tests"/Variable_InitErrorThenSucceeds; assumption `report-html-save-init`). Served
    /// for the uses the cells make after a raised one, whichever use raised
    /// (corpus-pr3119:"H8 Init State Tests"/Rdlc_RaiseThenReturns): a procedure call, `UseRequestPage(false)`,
    /// `SetTableView`, an Html save, `Run`, `Execute('')` and an Xml save statement. A `CurrReport.Quit` in that run
    /// ends initialization too (corpus-pr3119:"H8 Init State Tests"/Rdlc_RaiseThenQuits, `report_instance_after_quit`).
    /// Every other use keeps the instance as it is (`report_instance`).
    pub(crate) fn rerun_raised_init(&mut self, inst: &Inst) {
        // With the rerun flag set (a Run or CLEAR, also a RunModal that raised) the variable starts again anyway.
        if !inst.borrow().rerun && self.raised_before(inst) {
            assume(Assumption::ReportHtmlSaveInit);
            inst.borrow_mut().initialized = false;
        }
    }

    /// Whether the last OnInitReport of `inst` raised, for a declaration the rerun is measured on.
    pub(crate) fn raised_before(&self, inst: &Inst) -> bool {
        let object = inst.borrow().object as usize;
        self.report.init_raised(inst) && html_layout(&self.engine.program, object) == Some(HtmlLayout::Unsupported)
    }

    /// [`Session::rerun_raised_init`] of a report method on the variable `receiver`, when `measured`.
    pub(crate) fn rerun_at_method(&mut self, receiver: &Option<Value>, measured: bool) {
        if let (true, Some(Value::Codeunit(inst))) = (measured, receiver) {
            self.rerun_raised_init(inst);
        }
    }
    /// [`html_layout`] of an Html save without a parameters string, the calls the cells make.
    pub(crate) fn html_save_layout(&self, inst: &Inst, call: &FailedSave<'_>) -> Option<HtmlLayout> {
        (call.format == "Html" && call.no_parameters)
            .then(|| html_layout(&self.engine.program, inst.borrow().object as usize))
            .flatten()
    }

    /// The answer of a save whose layout cannot give Html. OnInitReport runs first; a report variable ran it at its first
    /// use (`rerun_raised_init`). Its error ends the save in place of `error` (corpus-pr3119:"H8 Html Matrix Tests"/Rdlc_InitError), and after
    /// `CurrReport.Quit` the save answers false and leaves no error, also as a statement and on a variable
    /// (corpus-pr3119:"H8 Html Matrix Tests"/Rdlc_InitQuit). A call without a cell keeps the table's answer.
    pub(super) fn init_before_format_error(
        &mut self,
        (schema, inst): (&Schema, &Inst),
        call: &FailedSave<'_>,
        error: Box<AlError>,
    ) -> Result<Value, Signal> {
        if self.html_save_layout(inst, call) == Some(HtmlLayout::Unsupported) {
            let runs_init = !call.by_variable && schema.report().on_init.is_some();
            // Marked before the run: what the trigger wrote stays also when it raises or quits.
            if !call.result_used || runs_init || call.quit {
                assume(Assumption::ReportHtmlSaveInit);
            }
            let quit = if runs_init {
                match self.static_save_init(inst, call)? {
                    Ok(quit) => quit,
                    Err(answer) => return Ok(answer),
                }
            } else {
                call.quit
            };
            if quit {
                self.clear_trigger_origin();
                return Ok(Value::Boolean(false));
            }
            if call.by_variable {
                self.report.html_refused.push(Rc::downgrade(inst));
            }
        } else if !call.result_used {
            // The text of the table's refusal (`refuse_statement`).
            return unsupported(format!(
                "Report.SaveAs as {} of report \"{}\", {}",
                call.format,
                schema.name(),
                super::cells::STATEMENT_UNSUPPORTED
            ));
        }
        self.format_error(error, call.result_used)
    }

    /// The error of a save that wrote nothing: a statement raises it, a used result is false with it as the last error.
    pub(super) fn format_error(&mut self, error: Box<AlError>, result_used: bool) -> Result<Value, Signal> {
        if !result_used {
            return Err(Signal::Error(error));
        }
        self.last_error = *error;
        Ok(Value::Boolean(false))
    }
}
