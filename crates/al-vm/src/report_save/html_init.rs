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

/// The report has columns and no layout at all, and opens the request page every report has: no `requestpage` section, no
/// `UseRequestPage` property, no request page code. Not ProcessingOnly, no layout of a reportextension
/// (corpus-pr3119:"H8 Init State Tests"/Table_Page_Returned).
pub(crate) fn no_layout_with_page(program: &al_ir::Program, object: usize) -> bool {
    program.objects[object].report.as_ref().is_some_and(|r| {
        r.use_request_page.is_none()
            && !r.has_request_page
            && r.items.iter().any(|i| !i.columns.is_empty())
            && r.layout == al_ir::ReportLayout::None
            && r.layout_properties.is_empty()
            && r.rendering_layouts.is_empty()
            && r.extension_layouts.is_empty()
            && !r.layout_file_missing
            && !r.processing_only
    }) && !request_page_code(program, object)
}

impl ReportState {
    /// A new instance of the variable starts: what the last one did is forgotten.
    pub(crate) fn forget_run_marks(&mut self, inst: &Inst) {
        let other = |w: &std::rc::Weak<_>| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst));
        self.restart_variable_state(inst);
        self.prepared.retain(other);
        self.rp_init_done.retain(other);
        self.rp_init_by_handler.retain(other);
        let of = Rc::as_ptr(inst);
        self.stored_taken
            .retain(|t| t.inst.strong_count() > 0 && t.inst.as_ptr() != of);
        self.rests_on_stored
            .retain(|w| w.strong_count() > 0 && w.as_ptr() != of);
    }
}

impl Session {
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
