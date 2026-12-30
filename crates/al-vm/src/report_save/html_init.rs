//! The Html save of a report whose RDLC layout cannot give Html: BC runs OnInitReport and then answers
//! `ReportUnsupportedFormat`, which the statement form raises (assumption `report-html-save-init`). The table's
//! `Answer::FalseAfterInit` rows call [`Session::init_before_format_error`]; what the reporter did not measure keeps
//! the answer the table gave before.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;

use super::fact_report::request_page_code;
use crate::reports::save_trigger_error::FailedSave;
use crate::reports::{Inst, Schema};
use crate::{Session, Signal};

/// The reports of the cells: one RDLC layout (a rendering layout or the `RDLCLayout` property), or a rendering section
/// with an RDLC default and a Word layout, where only a report without OnInitReport was measured. No reportextension,
/// no request page trigger.
fn measured_report(program: &al_ir::Program, object: usize) -> bool {
    let Some(report) = program.objects[object].report.as_ref() else {
        return false;
    };
    let kinds: Vec<&str> = report.rendering_layouts.iter().map(|l| l.kind.as_str()).collect();
    let rdlc_only = (report.layout_properties == ["rdlc"] && kinds.is_empty())
        || (report.layout_properties.is_empty() && kinds == ["rdlc"]);
    let rdlc_and_word = report.layout_properties.is_empty()
        && matches!(kinds.as_slice(), ["rdlc", "word"] | ["word", "rdlc"])
        && report.on_init.is_none();
    report.layout == al_ir::ReportLayout::Rdlc
        && !report.layout_file_missing
        && !report.processing_only
        && report.extensions.is_empty()
        && report.extension_layouts.is_empty()
        && !request_page_code(program, object)
        && (rdlc_only || rdlc_and_word)
}

impl Session {
    /// Runs OnInitReport of `inst` before the format error of the save `call` is answered or raised. The calls of the
    /// cells: a static save without a parameters string, its answer used; as a statement only `Report.SaveAs` to a
    /// stream without a RecordRef. A report variable ran OnInitReport at its first use.
    ///
    /// An OnInitReport that raises an error or calls `CurrReport.Quit` is not measured: the used form answers the format
    /// error all the same, and the statement form stays refused. Every other statement shape stays refused too.
    pub(super) fn init_before_format_error(
        &mut self,
        schema: &Schema,
        inst: &Inst,
        call: &FailedSave<'_>,
    ) -> Result<(), Signal> {
        let measured = !call.by_variable
            && call.no_parameters
            && (call.result_used || call.plain_stream)
            && measured_report(&self.engine.program, schema.object);
        if measured {
            // A served statement rests on the cells, and so does a run of OnInitReport: marked before it, since what the
            // trigger wrote stays also when it raises or quits.
            if !call.result_used || schema.report().on_init.is_some() {
                assume(Assumption::ReportHtmlSaveInit);
            }
            match self.report_init(inst) {
                Ok(false) => return Ok(()),
                Ok(true) | Err(Signal::Error(_)) => self.report.failed_trigger = None,
                Err(other) => return Err(other),
            }
        }
        if call.result_used {
            return Ok(());
        }
        // The text of the table's refusal (`refuse_statement`).
        unsupported(format!(
            "Report.SaveAs as {} of report \"{}\", {}",
            call.format,
            schema.name(),
            super::cells::STATEMENT_UNSUPPORTED
        ))
    }
}
