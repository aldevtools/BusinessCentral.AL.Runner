//! An error raised while a report column's source expression runs, as `Report.SaveAs` leaves it. The platform wraps the
//! error: "The SourceExpr for report control '<column>' is not valid. The following error occurred: <message>", code
//! ReportSourceExpression. A conversion error is pinned (corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_IntegerOrDecimal,
//! `Session::dataset_column`). Every other kind and every call form below runs only through the assumption
//! `report-column-source-error` (the cells of corpus pull request 2404, ColumnSourceErrors.al at c8930eaec: 26 cells, the
//! same on the three supported majors); this file is the one place that decides it.
//!
//! The cells: report 82742 (the column calls a procedure of the report itself) and 82743 (the column calls a table procedure
//! on a global Record of the report, which calls a codeunit, under an Integer data item nested in the first one), both with
//! `DefaultLayout = RDLC`, no layout block, no extension, no request page. The error kind (TestField of a blank field, Error
//! with a label and an argument, FieldError with a text, Get of a missing row, Integer div 0, `Error('')`), raised in
//! `RPT ColErr Row` / `RPT ColErr Meth` or in the report (:46-98). The call: the static
//! `Report.SaveAs(Id, '', ReportFormat::Xml, OutStream)` (:171-182), as a statement (:231 `Try`) or as `Ok := Report.SaveAs(..)`
//! (:241 `TryOk`), inside one TryFunction that an `if` reads, with no write in the run. Where a cell's step differs from
//! another shape, that shape keeps main's refusal ("only a conversion error is pinned").

use super::save_trigger_error::{FailedSave, RunWrites};
use super::*;
use crate::report_save::{self as save, DataItems, Extensions};
use al_builtins::native::{AlError, ExceptionKind};

/// The text of the empty message of `Error('')` once the platform wraps it (ColumnSourceErrors.al:376, :389).
const EMPTY_MESSAGE: &str =
    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.";

/// Whether `e` is of a kind the cells raise (ColumnSourceErrors.al:46-73, :104-124): TestField of a blank field
/// (`TestField`, its message form), Error with a label and an argument (`Dialog` of the computed kind, not of a global Text
/// variable) or `Error('')` (`Dialog` with no message), FieldError with a text (`NCLCSRTS:TableErrorStr`), Get of a missing
/// row (`DB:RecordNotFound`), Integer div 0 (`AL:DivideByZero`).
fn measured_kind(e: &AlError) -> bool {
    match e.code.as_str() {
        "TestField" => crate::recmeta::is_empty_field_error(e),
        "Dialog" => !e.global_text && (e.exception == ExceptionKind::DialogComputed || e.message.is_empty()),
        "NCLCSRTS:TableErrorStr" | "DB:RecordNotFound" | "AL:DivideByZero" => true,
        _ => false,
    }
}

impl Session {
    /// What a failed column source leaves: the conversion error wrapped as pinned, an error of a measured kind from a source
    /// that is a call of a procedure (the cells' sources) wrapped and held for [`Session::column_error_measured`], any other
    /// error refused.
    pub(super) fn column_source_error(&mut self, c: &ir::ReportColumn, name: &str, mut e: Box<AlError>) -> Signal {
        let wrap = |message: &str| {
            format!("The SourceExpr for report control '{name}' is not valid. The following error occurred: {message}")
        };
        if e.code == "ConversionCast" {
            e.message = wrap(&e.message);
            e.code = "ReportSourceExpression".into();
            return Signal::Error(e);
        }
        if c.source_syntax != ir::SourceSyntax::Call || !measured_kind(&e) {
            return Signal::unsupported(format!(
                "report column {}: an error in its source expression ({}): only a conversion error is pinned",
                c.name, e.code
            ));
        }
        self.report.column_error = Some(format!(
            "report column {}: an error in its source expression ({}) in a SaveAs that is not the cells' call (not pinned)",
            c.name, e.code
        ));
        let message = if e.message.is_empty() {
            EMPTY_MESSAGE
        } else {
            &e.message
        };
        // Only the text and the code are measured: the exception, the origin and the frames of the wrapped error are not.
        Signal::Error(Box::new(AlError {
            message: wrap(message),
            code: "ReportSourceExpression".into(),
            ..Default::default()
        }))
    }

    /// The SaveAs a failed column left: serves the wrapped error where the call is the cells' and marks the assumption;
    /// every other call refuses with the column's text.
    pub(super) fn check_column_error(&mut self, schema: &Schema, call: &FailedSave) -> Result<(), Signal> {
        let Some(refusal) = self.report.column_error.take() else {
            return Ok(());
        };
        if !self.column_error_measured(schema, call) {
            return Err(Signal::unsupported(refusal));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportColumnSourceError);
        Ok(())
    }

    /// Each fact of the cells by equality (see the file header): the call, the one TryFunction that catches, the run, the
    /// session and the report.
    fn column_error_measured(&self, schema: &Schema, call: &FailedSave) -> bool {
        let report = schema.report();
        let r = save::report_facts_of(&self.engine.program, schema);
        let tx = &self.tx;
        !call.by_variable
            && call.plain_stream
            && call.format == "Xml"
            && call.page.is_none()
            && tx.used_tries.len() == 1
            && tx.assert_frames.is_empty()
            && tx.guarded_runs.is_empty()
            && self.run_writes(&call.changes) == RunWrites::Nothing
            && self.caught_errors() == call.changes.caught
            && self.measured_session(schema, call, false)
            && report.layout == ir::ReportLayout::Rdlc
            && report.rendering_layouts.is_empty()
            && report.layout_properties.is_empty()
            && report.extension_layouts.is_empty()
            && r.extensions == Extensions::None
            && !r.processing_only
            && !r.init_triggers
            && matches!(r.data_items, DataItems::One | DataItems::ParentAndChild)
    }
}
