//! An error raised while a report column's source expression runs, as the platform leaves it: "The SourceExpr for report
//! control '<column>' is not valid. The following error occurred: <message>", code ReportSourceExpression. A conversion error
//! is pinned (corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_IntegerOrDecimal, `Session::dataset_column`). Every other
//! error runs through the assumption `report-column-source-error` (corpus pull request 2404, ColumnSourceErrors.al, 26
//! cells on BC 27.5, 28.5 and 29.0, and ColumnSourceErrorsMore.al); this file is the one place that decides it.
//!
//! The step the cells measure is the wrap: an error with a message that leaves a column's source leaves the report run as the
//! wrapped text and code, whatever raised it (TestField, Error with a label or a literal or an ErrorInfo, FieldError with and
//! without a text, Get of a missing row, a division by zero; a procedure of the report, of a table or of a codeunit variable,
//! not an operator in the source: BC 27.5 leaves that one unwrapped; a column of the report or of its extension; the first row or a later one). What the call does
//! with the error afterwards is the normal error handling of the call (a TryFunction, asserterror, a used result, the
//! statement), pinned for the conversion error and measured again by the cells for `Report.SaveAs` (static or by variable,
//! Xml or Pdf, with a RecordRef), `Report.Run` and `Report.Execute`. Writes before the error stay (TryFunction, used result)
//! or roll back (asserterror), as for any error.

use super::save_trigger_error::FailedSave;
use super::*;
use crate::report_save::{self as save, Extensions, Kind};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::AlError;

/// The text of the empty message of `Error('')` once the platform wraps it (ColumnSourceErrors.al, `ColumnSource_*_ErrorEmpty_*`).
const EMPTY_MESSAGE: &str =
    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.";

impl Session {
    /// What a failed column source leaves: the conversion error wrapped as pinned, any other error with a message wrapped
    /// under the assumption (a fresh error: only the text and the code are measured, not the exception, the origin or the
    /// frames of the wrapped error), an error with no message other than `Error('')` refused.
    pub(super) fn column_source_error(&mut self, c: &ir::ReportColumn, name: &str, mut e: Box<AlError>) -> Signal {
        let wrap = |message: &str| {
            format!("The SourceExpr for report control '{name}' is not valid. The following error occurred: {message}")
        };
        if e.code == "ConversionCast" {
            e.message = wrap(&e.message);
            e.code = "ReportSourceExpression".into();
            return Signal::Error(e);
        }
        // BC 27.5 leaves an error of an operator or a builtin in the source unwrapped (code AL:DivideByZero, ColumnSourceErrorsMore.al
        // Inline_DivZero_*), 28.5 and 29.0 wrap it: only the error of a called procedure is the same on the three majors.
        if c.source_syntax != ir::SourceSyntax::Call {
            return Signal::unsupported(format!(
                "report column {}: an error in its source expression ({}): only a conversion error and the error of a called \
                 procedure are pinned",
                c.name, e.code
            ));
        }
        let message = match (e.message.is_empty(), e.code.as_str()) {
            (false, _) => e.message.as_str(),
            (true, "Dialog") => EMPTY_MESSAGE,
            (true, code) => {
                return Signal::unsupported(format!(
                    "report column {name}: an error in its source expression ({code}) with no message is not pinned"
                ));
            }
        };
        assume(Assumption::ReportColumnSourceError);
        self.report.column_error = true;
        Signal::Error(Box::new(AlError {
            message: wrap(message),
            code: "ReportSourceExpression".into(),
            ..Default::default()
        }))
    }

    /// Whether the error a SaveAs left is a column source error of the assumption (set by [`Session::column_source_error`],
    /// cleared at the start of each run), and the call and report are ones the cells measure: the format Xml or Pdf, a report
    /// with an RDLC or no layout, or a Word layout saved as Xml, with no extension or one that only adds columns.
    /// Anything else keeps main's answer.
    pub(super) fn column_error_served(&mut self, e: &AlError, schema: &Schema, call: &FailedSave) -> bool {
        if !std::mem::take(&mut self.report.column_error) || e.code != "ReportSourceExpression" {
            return false;
        }
        let r = save::report_facts_of(&self.engine.program, schema);
        let layout = match schema.report().layout {
            ir::ReportLayout::None | ir::ReportLayout::Rdlc => matches!(call.format, "Xml" | "Pdf"),
            ir::ReportLayout::Other => r.kind == Kind::Word && call.format == "Xml",
        };
        layout && matches!(r.extensions, Extensions::None | Extensions::OneAddingColumns)
    }
}
