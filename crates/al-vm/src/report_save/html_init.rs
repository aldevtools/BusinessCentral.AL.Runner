//! The Html save of a report whose RDLC layout cannot give Html: BC runs OnInitReport and then answers
//! `ReportUnsupportedFormat`, which the statement form raises (assumption `report-html-save-init`, cells
//! corpus-pr3119:"H8 Html Save Tests"). The table's `Answer::FalseAfterInit` rows call
//! [`Session::init_before_format_error`]; a shape without a cell keeps the answer the table gave before.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, unsupported};

use super::fact_report::request_page_code;
use crate::reports::save_trigger_error::FailedSave;
use crate::reports::{Inst, Schema};
use crate::{Session, Signal};

/// The reports of the cells: one RDLC layout (a rendering layout or the `RDLCLayout` property), or a rendering section
/// with an RDLC default and a Word layout (corpus-pr3119:"H8 Html Save Tests"/RdlcWord_Stream_Html). A reportextension
/// with report triggers changes nothing (corpus-pr3119:"H8 Html Save Tests"/Ext_Stream_Html). No request page trigger.
fn measured_report(program: &al_ir::Program, object: usize) -> bool {
    let Some(report) = program.objects[object].report.as_ref() else {
        return false;
    };
    let kinds: Vec<&str> = report.rendering_layouts.iter().map(|l| l.kind.as_str()).collect();
    let rdlc_only = (report.layout_properties == ["rdlc"] && kinds.is_empty())
        || (report.layout_properties.is_empty() && kinds == ["rdlc"]);
    let rdlc_and_word =
        report.layout_properties.is_empty() && matches!(kinds.as_slice(), ["rdlc", "word"] | ["word", "rdlc"]);
    report.layout == al_ir::ReportLayout::Rdlc
        && !report.layout_file_missing
        && !report.processing_only
        && report.extension_layouts.is_empty()
        && !request_page_code(program, object)
        && (rdlc_only || rdlc_and_word)
}

impl Session {
    /// Runs OnInitReport of `inst` before the save `call`, which fails with `error`, ends. Returns the error the save
    /// ends with: `error`, or the one OnInitReport raised (corpus-pr3119:"H8 Html Save Tests"/InitError_Stream_Html),
    /// or `None` after `CurrReport.Quit`, where the save answers false with no error and a statement goes on
    /// (corpus-pr3119:"H8 Html Save Tests"/InitQuit_TryFunction_Html). A report variable ran OnInitReport at its first
    /// use. A call with a parameters string is not measured: its statement form stays refused.
    pub(super) fn init_before_format_error(
        &mut self,
        schema: &Schema,
        inst: &Inst,
        call: &FailedSave<'_>,
        error: Box<AlError>,
    ) -> Result<Option<Box<AlError>>, Signal> {
        if !call.no_parameters || !measured_report(&self.engine.program, schema.object) {
            if call.result_used {
                return Ok(Some(error));
            }
            // The text of the table's refusal (`refuse_statement`).
            unsupported(format!(
                "Report.SaveAs as {} of report \"{}\", {}",
                call.format,
                schema.name(),
                super::cells::STATEMENT_UNSUPPORTED
            ))?;
        }
        let runs_init = !call.by_variable && schema.report().on_init.is_some();
        // A served statement rests on the cells, and so does a run of OnInitReport: marked before it, since what the
        // trigger wrote stays also when it raises or quits.
        if !call.result_used || runs_init {
            assume(Assumption::ReportHtmlSaveInit);
        }
        if !runs_init {
            return Ok(Some(error));
        }
        self.push_html_init_format(inst);
        let ran = self.report_init(inst);
        self.pop_format();
        match ran {
            Ok(false) => Ok(Some(error)),
            Ok(true) => {
                self.report.failed_trigger = None;
                Ok(None)
            }
            Err(Signal::Error(raised)) => {
                self.report.failed_trigger = None;
                Ok(Some(raised))
            }
            Err(other) => Err(other),
        }
    }
}
