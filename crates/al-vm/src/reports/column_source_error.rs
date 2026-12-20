//! An error raised while a report column's source expression runs, as the platform leaves it: "The SourceExpr for report
//! control '<column>' is not valid. The following error occurred: <message>", code ReportSourceExpression. A conversion error
//! is pinned (corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_IntegerOrDecimal, `Session::dataset_column`). Every other
//! error runs through the assumption `report-column-source-error` (corpus cells: pull request 2404, ColumnSourceErrors.al,
//! ColumnSourceErrorsMore.al, and the probe branch p1220-column-errors-rest, ColumnSourceErrorsArgs.al,
//! ColumnSourceErrorsFormats.al and ColumnSourceErrorsFiles.al, on BC 27.5, 28.5 and 29.0); this file is the one place that
//! decides it, in two steps.
//!
//! 1. The wrap ([`Session::column_source_error`]): the source is a call of a procedure of the report or of a global Record or
//!    Codeunit variable, with an argument list or without (`ir::ReportColumn::source_calls_procedure`). An error with a message
//!    that leaves it is wrapped, whoever raised it: the procedure the column calls, a procedure that one calls, or the column's
//!    own arguments (an operator, a builtin, a parameter that is too short, a nested call). The one exception is BC 27: an
//!    operator error of the arguments (Integer div 0) stays unwrapped there (`al_version::report_column_operator_error_wrapped`).
//!    Only an error from a raise site the cells measure is wrapped ([`measured_source`]: the table [`MEASURED_SOURCES`], Integer
//!    div by a zero Integer, a text too long for a parameter, `Error(ErrorInfo)`): an error raised anywhere else (mod, a Decimal,
//!    BigInteger or Duration division, an overflow, TestField or FieldError with an ErrorInfo, Modify, Insert, FindFirst, Error
//!    with a local Text variable, a collectible ErrorInfo with a message, an error that left an ErrorBehavior(Collect)
//!    procedure) keeps main's refusal, so a raise site nobody listed is never served by accident.
//!    The error is built fresh (its text and code are measured, its exception, its origin and its call stack are not copied):
//!    the call stack the caller reads holds the frames outside the SaveAs only, as BC's does.
//! 2. What the SaveAs does with it ([`Session::save_column_error`], once, before the layout arms of `save_trigger_error`): the
//!    cells of format and report below serve it as the call's normal error handling (the statement raises it, a used result
//!    answers false and leaves it as the last error, a TryFunction or asserterror catches it as for any error); every other cell
//!    refuses, whatever the layout. No output is written.
//!
//! The cells (Report.SaveAs static or on a variable, to a stream or, OnPrem, SaveAsPdf, SaveAsXml, SaveAsExcel and SaveAsWord to
//! a file; with or without a parameters text or a RecordRef):
//! - Xml: a report with no layout, an RDLC layout file or `DefaultLayout = RDLC` without one, alone or with one report extension
//!   that adds columns, a trigger or an RDLC layout; a Word layout alone. Not a processing-only report.
//! - Pdf, Excel and Word: the column error only where the platform reaches the dataset: a report with an RDLC layout file, alone
//!   or with such an extension, or one without a layout whose extension adds an RDLC layout. A report without a layout (with
//!   an extension that adds a trigger or columns), `DefaultLayout = RDLC` without a file, a processing-only report and the format
//!   Html get an error before the dataset (ReportNoLayout, ReportUnsupportedFormat, ReportProcessingOnly), which is the save
//!   table's and not this file's.
//! - Not measured, so refused: a real Word or Excel layout in any other format than Xml, a successful RDLC render, an extension
//!   with a layout of another kind or several extensions, a layout selection row or a stored layout, the company build, an
//!   allow-listed report, `Report.Run` and `Report.Execute` (their runs do not evaluate the dataset here).

use super::save_trigger_error::FailedSave;
use super::*;
use crate::report_save::{self as save, Extensions};
use crate::state::ColumnError;
use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_builtins::builtin_id::BuiltinId;
use al_builtins::native::{AlError, Collection, RaisedBy, UNTRACKED_CALL_STACK};

/// The text of the empty message of `Error('')` once the platform wraps it (ColumnSourceErrors.al, `ColumnSource_*_ErrorEmpty_*`;
/// ColumnSourceErrorsArgs.al, `Info_*`: an `Error(ErrorInfo)` with no Message, with whatever else is set, gives the same text).
const EMPTY_MESSAGE: &str =
    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.";

/// The raise sites whose error the cells measure, as the platform leaves it from a column's source: the error's code and the
/// builtin calls that raise it (`AlError::raised_by`; the call id names the overload, so `TestField(Field, ErrorInfo)` and
/// `FieldError(Field, ErrorInfo)` are not among them). A Record call counts on a record of a stored table in the session's
/// company only. Besides these: Integer `div` by a zero Integer (`RaisedBy::int_div_by_zero`), a text too long for the Text
/// parameter of the call (no builtin raises it), and `Error(ErrorInfo)` ([`MEASURED_ERROR_INFO`]). An error from any other
/// raise site keeps main's refusal, whatever its code and text.
const MEASURED_SOURCES: &[(&str, &[BuiltinId])] = &[
    // ColumnSourceErrors.al `*_ErrorLabel_*`, `*_ErrorLiteral_*`, `*_ErrorGlobalText_*`, `*_ErrorEmpty_*`: `Error(Label)`, `Error('..')`
    // and `Error(<global Text>)`; a local Text variable (`Dialog.ErrorComputed#1`) is not measured.
    (
        "Dialog",
        &[
            BuiltinId::must("Dialog.Error#2"),
            BuiltinId::must("Dialog.ErrorConstant#1"),
            BuiltinId::must("Dialog.ErrorGlobalText#1"),
        ],
    ),
    // `*_TestField_*`, `*_TestFieldWithValue_*`: `TestField(Field)` and `TestField(Field, Value)`.
    (
        "TestField",
        &[
            BuiltinId::must("Record.TestField#1"),
            BuiltinId::must("Record.TestField#3"),
        ],
    ),
    // `*_FieldError_*`, `*_FieldErrorNoText_*`: `FieldError(Field)` and `FieldError(Field, <text>)`.
    (
        "NCLCSRTS:TableErrorStr",
        &[
            BuiltinId::must("Record.FieldError#1"),
            BuiltinId::must("Record.FieldErrorComputed#1"),
        ],
    ),
    // `*_GetNotFound_*`.
    ("DB:RecordNotFound", &[BuiltinId::must("Record.Get#1")]),
    // ColumnSourceErrorsArgs.al `Arg_*_Substring`, `Arg_*_NestEval`.
    ("ArgumentOutOfRange", &[BuiltinId::must("Text.Substring#1")]),
    ("Evaluate", &[BuiltinId::must("System.Evaluate#1")]),
];

/// The one builtin whose error of an ErrorInfo is measured: `Error(ErrorInfo)` of a Client ErrorInfo, not collectible (with a
/// Message or none) or collectible with no Message (ColumnSourceErrorsMore.al `*_ErrorInfo_Try`; ColumnSourceErrorsArgs.al `Info_*`).
const MEASURED_ERROR_INFO: BuiltinId = BuiltinId::must("Dialog.Error#1");

/// What [`Session::save_column_error`] makes of the error a SaveAs run left.
pub(super) enum ColumnSave {
    /// Not an error of a column's source: the caller handles it.
    Other(Box<AlError>),
    /// The SaveAs's answer: the error raised, the answer false, or a refusal.
    Answer(Result<Value, Signal>),
}

/// The layout facts of a report, by equality with the cells that were measured (`Base`, `Ext`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Base {
    /// No layout property, no rendering section, no default layout.
    NoLayout,
    /// `DefaultLayout = RDLC` and no layout file (`ir::Report::layout_file_missing`).
    RdlcNoFile,
    /// An `RDLCLayout` property.
    RdlcFile,
    /// A `WordLayout` property.
    Word,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Ext {
    None,
    /// One extension that only adds columns.
    Columns,
    /// One extension whose only content is a `modify` block with `OnAfterAfterGetRecord`.
    Trigger,
    /// One extension that only adds one RDLC layout.
    RdlcLayout,
}

/// Whether the error was raised where the cells measure it ([`MEASURED_SOURCES`] and the three marks): the one test that
/// decides what a column serves, by equality with each fact of the cells. A field that is added to `RaisedBy` must be decided here.
fn measured_source(e: &AlError) -> bool {
    let RaisedBy {
        call,
        record,
        relation: None,
        int_div_by_zero,
        info_internal: false,
        collection,
    } = e.raised_by
    else {
        return false;
    };
    let Some(call) = call else {
        // No builtin raised it: Integer div by a zero Integer, or the text of an argument that is too long for the parameter
        // (ColumnSourceErrorsArgs.al `Arg_*_TextLen`, raised while the arguments are evaluated: the column routine's frame alone).
        return collection == Collection::None
            && match int_div_by_zero {
                true => e.code == "AL:DivideByZero",
                false => e.code == "StringLengthExceeded" && e.frames().len() == 1,
            };
    };
    if int_div_by_zero {
        return false;
    }
    let on_record = call.name().starts_with("Record.");
    let record_measured = match record {
        Some(r) => on_record && !r.temporary && !r.other_company,
        None => !on_record,
    };
    let collection_measured = match collection {
        Collection::None => true,
        // `Error(ErrorInfo)` of a collectible ErrorInfo with no Message.
        Collection::Collectible => call == MEASURED_ERROR_INFO && e.message.is_empty(),
        Collection::Scope => false,
    };
    record_measured
        && collection_measured
        && (call == MEASURED_ERROR_INFO && e.code == "Dialog"
            || MEASURED_SOURCES
                .iter()
                .any(|&(code, calls)| e.code == code && calls.contains(&call)))
}

impl Session {
    /// What a failed column source leaves: the conversion error wrapped as pinned, any other error of a source that calls a
    /// procedure wrapped under the assumption (a fresh error: only the text and the code are measured, not the exception, the
    /// origin or the frames of the wrapped error), the error of an operator of the arguments left as it is on a BC major that does not wrap it, and
    /// an error with no message other than `Error('')` refused.
    pub(super) fn column_source_error(&mut self, c: &ir::ReportColumn, name: &str, mut e: Box<AlError>) -> Signal {
        let wrap = |message: &str| {
            format!("The SourceExpr for report control '{name}' is not valid. The following error occurred: {message}")
        };
        if e.code == "ConversionCast" {
            e.message = wrap(&e.message);
            e.code = "ReportSourceExpression".into();
            return Signal::Error(e);
        }
        if !c.source_calls_procedure {
            return Signal::unsupported(format!(
                "report column {}: an error in its source expression ({}): only a conversion error and the error of a source that \
                 calls a procedure are pinned",
                c.name, e.code
            ));
        }
        if !measured_source(&e) {
            return Signal::unsupported(format!(
                "report column {name}: an error in its source expression ({}) raised where no cell measures it (the raising call, \
                 an operator other than Integer div by zero, an ErrorInfo or the error collection): not pinned",
                e.code
            ));
        }
        // An error raised while an argument is evaluated has the column routine's frame alone: the procedures the call runs add
        // their own. BC 27 leaves the Integer div by zero of the arguments unwrapped.
        if e.raised_by.int_div_by_zero && e.frames().len() == 1 {
            let major = self.engine.target.as_ref().map_or(29, |t| t.bc.major);
            if !inherited_in(
                self.engine.target.as_ref(),
                al_version::report_column_operator_error_wrapped(major),
            ) {
                return self.unwrapped_operator_error(e);
            }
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
        self.report.column_error = ColumnError::Wrapped;
        Signal::Error(Box::new(AlError {
            message: wrap(message),
            code: "ReportSourceExpression".into(),
            ..Default::default()
        }))
    }

    /// The Integer div by zero of a column's arguments on a BC major that does not wrap it (ColumnSourceErrorsArgs.al
    /// `Arg_*_Op`): raised as it is. Its call stack is not measured: it reads as untracked.
    fn unwrapped_operator_error(&mut self, e: Box<AlError>) -> Signal {
        self.report.column_error = ColumnError::Unwrapped;
        Signal::Error(Box::new(AlError {
            message: e.message,
            code: e.code,
            call_stack: UNTRACKED_CALL_STACK.into(),
            ..Default::default()
        }))
    }

    /// What a SaveAs makes of the error its run left, when a column's source raised it (set by [`Session::column_source_error`],
    /// cleared at the start of each run): served as the call's normal error handling in the cells of [`Session::column_cell_served`],
    /// refused in every other. Any other error is [`ColumnSave::Other`].
    pub(super) fn save_column_error(&mut self, e: Box<AlError>, schema: &Schema, call: &FailedSave) -> ColumnSave {
        let (kind, code) = match std::mem::take(&mut self.report.column_error) {
            ColumnError::Wrapped => (ColumnError::Wrapped, "ReportSourceExpression"),
            ColumnError::Unwrapped => (ColumnError::Unwrapped, "AL:DivideByZero"),
            ColumnError::None => return ColumnSave::Other(e),
        };
        if e.code != code {
            return ColumnSave::Other(e);
        }
        let served = match kind {
            ColumnError::Wrapped => self.column_cell_served(schema, call),
            _ => self.operator_cell_served(schema, call),
        };
        if !served {
            return ColumnSave::Answer(Err(Signal::unsupported(format!(
                "an error in the source of a column of report \"{}\" in a SaveAs as {} (the report, the layout or the call is not one \
                 the cells measure): {}",
                schema.name(),
                call.format,
                e.message
            ))));
        }
        assume(Assumption::ReportColumnSourceError);
        // BC 27 raises the unwrapped operator error out of `Ok := Report.SaveAs(..)` too.
        if kind == ColumnError::Unwrapped || !call.result_used {
            return ColumnSave::Answer(Err(Signal::Error(e)));
        }
        ColumnSave::Answer(self.hold_error(*e).map(|()| Value::Boolean(false)))
    }

    /// Whether the cells measure a wrapped column error for this SaveAs (the table in the file header): the session facts the
    /// cells share, the format, and the report's layout and extension.
    fn column_cell_served(&self, schema: &Schema, call: &FailedSave) -> bool {
        let report = schema.report();
        let (Some(base), Some(ext)) = (self.column_base(schema), self.column_ext(schema)) else {
            return false;
        };
        if report.processing_only || !self.plain_session(schema, call) {
            return false;
        }
        matches!(
            (call.format, base, ext),
            ("Xml", Base::NoLayout | Base::RdlcFile, _)
                | ("Xml", Base::RdlcNoFile, Ext::None | Ext::Columns)
                | ("Xml", Base::Word, Ext::None)
                | ("Pdf" | "Excel" | "Word", Base::RdlcFile, _)
                | ("Pdf" | "Excel" | "Word", Base::NoLayout, Ext::RdlcLayout)
        )
    }

    /// Whether the cells measure the unwrapped operator error (BC 27): Report.SaveAs of the plain static call as Xml, of a report with
    /// no layout and no extension (ColumnSourceErrorsArgs.al).
    fn operator_cell_served(&self, schema: &Schema, call: &FailedSave) -> bool {
        call.format == "Xml"
            && !call.by_variable
            && call.plain_stream
            && !schema.report().processing_only
            && self.plain_session(schema, call)
            && self.column_base(schema) == Some(Base::NoLayout)
            && self.column_ext(schema) == Some(Ext::None)
    }

    /// The report's own layout declaration as one of the measured [`Base`]s.
    fn column_base(&self, schema: &Schema) -> Option<Base> {
        let r = schema.report();
        let none = r.rendering_layouts.is_empty() && r.default_rendering_layout.is_none();
        match (r.layout, r.layout_properties.as_slice()) {
            (ir::ReportLayout::None, []) if none => Some(Base::NoLayout),
            (ir::ReportLayout::Rdlc, []) if none && r.layout_file_missing => Some(Base::RdlcNoFile),
            // A layout property alone is a layout "of another kind" to `ir::Report::layout`: the property names the kind.
            (ir::ReportLayout::Other, [p]) if none && p == "rdlc" && !r.layout_file_missing => Some(Base::RdlcFile),
            (ir::ReportLayout::Other, [p]) if none && p == "word" && !r.layout_file_missing => Some(Base::Word),
            _ => None,
        }
    }

    /// The report's extensions as one of the measured [`Ext`]s.
    fn column_ext(&self, schema: &Schema) -> Option<Ext> {
        let r = schema.report();
        let facts = save::report_facts_of(&self.engine.program, schema);
        match (r.extensions.as_slice(), r.extension_layouts.as_slice()) {
            ([], []) => Some(Ext::None),
            ([_], []) if facts.extensions == Extensions::OneAddingColumns => Some(Ext::Columns),
            ([e], []) if self.adds_only_after_get_record(*e) => Some(Ext::Trigger),
            ([_], [kind]) if facts.layouts_only_extension && kind == "rdlc" => Some(Ext::RdlcLayout),
            _ => None,
        }
    }

    /// The reportextension (object index) has nothing but one `modify` block with an `OnAfterAfterGetRecord` trigger.
    fn adds_only_after_get_record(&self, ext: usize) -> bool {
        self.engine.program.objects[ext].report_ext.as_ref().is_some_and(|x| {
            x.on_pre.is_none()
                && x.on_post.is_none()
                && x.added.is_empty()
                && x.adds.is_empty()
                && x.labels.is_empty()
                && matches!(x.modifies.as_slice(), [m] if m.request_filter_fields.is_none()
                    && m.before.is_none() && m.after.is_some() && m.before_pre.is_none() && m.after_pre.is_none()
                    && m.before_post.is_none() && m.after_post.is_none())
        })
    }
}
