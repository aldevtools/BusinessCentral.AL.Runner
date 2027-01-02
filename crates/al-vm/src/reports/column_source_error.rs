//! An error raised while a report column's source expression runs, as the platform leaves it: "The SourceExpr for report
//! control '<column>' is not valid. The following error occurred: <message>", code ReportSourceExpression. A conversion error
//! is pinned (corpus:"LT QW Tern Column Tests"/QW_TernaryColumn_IntegerOrDecimal, `Session::dataset_column`). Every other
//! error runs through the assumption `report-column-source-error` (corpus cells: pull request 2460, ColumnSourceErrorsRaise.al,
//! ColumnSourceErrorsMore.al, ColumnSourceErrorsArgs.al, ColumnSourceErrorsFormats.al and ColumnSourceErrorsFiles.al, and pull
//! request 2404, ColumnSourceErrors.al, on BC 27.5, 28.5 and 29.0); this file is the one place that decides it, in two steps.
//!
//! 1. The wrap ([`Session::column_source_error`], [`SourceError`]): the source of a column of a data item whose late read
//!    is measured calls no procedure of its own (assumption `report-parent-columns-read-late`, the measured codes), or it is a
//!    call of a procedure of the report or of a global Record or Codeunit variable, with an argument list or without (`ir::ReportColumn::source_calls_procedure`). An error with a message
//!    that leaves it is wrapped, whoever raised it: the procedure the column calls, a procedure that one calls, or the column's
//!    own arguments (an operator, a builtin, a parameter that is too short, a nested call). The exceptions are [`column_error_wrapped`]'s
//!    (a code the cells do not measure, a TableRelation check, a record in another company, an error that left an
//!    `ErrorBehavior(Collect)` procedure): they keep main's refusal. On BC 27 an operator or overflow error of the arguments stays
//!    unwrapped (`al_version::report_column_operator_error_wrapped`).
//!    The error is built fresh (its text and code are measured, its exception, its origin and its call stack are not copied):
//!    the call stack the caller reads holds the frames outside the SaveAs only, as BC's does.
//! 2. What the SaveAs does with it ([`Session::save_column_error`], once, before the layout arms of `save_trigger_error`): the
//!    cells of format and report below serve it as the call's normal error handling (the statement raises it, a used result
//!    answers false and leaves it as the last error, a TryFunction or asserterror catches it as for any error); every other cell
//!    refuses, whatever the layout. No output is written.
//!
//! The served set. `Report.SaveAs` static or on a variable, to a stream or a file, with or without a parameters text or a
//! RecordRef. Never: a processing-only report, the company build, an allow-listed report. The default layout decides, not how
//! many layouts the report declares or in which order. The "RXE" codeunits are in corpus pull request 2670, measured on the 28
//! series, minor 5.
//!
//! | Report | Format | Selection | Evidence |
//! |---|---|---|---|
//! | no extension, any layouts | Xml | any (an Xml save reads none) | corpus PR 2460; with a selection: corpus PR 2670, the "RXE" codeunits |
//! | no extension, an RDLC layout file | Pdf, Excel, Word | none | corpus-pr2460:"RPT ColErr Fmt Tests" |
//! | no extension, an RDLC and a Word layout (properties or a rendering section) and a default that names the RDLC one | Pdf, Excel, Word | none | corpus-pr2752:"RPT ColErr Layouts Tests" |
//! | no extension, the same with a default that names the Word one, or `WordLayout` alone with `DefaultLayout = Word` | Pdf, Word, Html | none | corpus-pr2752:"RPT ColErr Layouts Tests" |
//! | no extension, any other RDLC, Word or Excel default layout | Pdf, Word, Excel, Html where the save table runs the report | none, company row, tenant row | corpus PR 2670: "RXE Property Tests", "RXE Rendering Tests", "RXE All Rdlc Tests", "RXE All Word Tests", "RXE All Excel Tests" (an `ExcelLayout` property: "RXE Property Tests", `EP_*`) |
//! | no extension, a Custom default layout | Pdf, Word, Excel, Html | none, a tenant row of a Custom layout | corpus PR 2670: "RXE Rendering Tests" (no tenant row), "RXE All Custom Tests" |
//! | one extension that adds columns, a trigger or an RDLC layout ([`Session::extended_column_cell_served`]) | Xml, Pdf, Excel, Word | none | corpus-pr2460:"RPT ColErr Fmt Tests" |
//!
//! Every other save refuses, as before the assumption:
//! - a format other than Xml while "Design-time Report Selection" holds a name (the measuring app held the name for the first
//!   save of a state only, and the save uses it up);
//! - a Custom default layout under a row of another layout, a company "Custom Layout" row with a code is one
//!   ([`Session::custom_layout_renders`]);
//! - any other extension, `Report.Run` and `Report.Execute` (their runs do not evaluate the dataset here).
//!
//! A format that BC refuses before the dataset (ReportNoLayout, ReportUnsupportedFormat, ReportProcessingOnly) is the save
//! table's answer, not this file's. So is a report with an RDLC and a Word layout and no default: BC takes the RDLC one
//! (corpus PR 2752, `BothNoDefault_*`), the save table refuses every format but Xml. A request page save serves the same rows for a failing format expression only
//! ([`Session::request_page_save_error`]); a failing source is refused there (issue 11594).

use super::save_trigger_error::FailedSave;
use super::*;
use crate::report_placeholder::SaveOutput;
use crate::report_save::{self as save, Declares, Extensions, Selection, Stored};
use crate::state::ColumnError;
use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_builtins::native::{AlError, Collection, RaisedBy};

/// The text of the empty message of `Error('')` once the platform wraps it (ColumnSourceErrors.al, `ColumnSource_*_ErrorEmpty_*`;
/// ColumnSourceErrorsArgs.al, `Info_*`: an `Error(ErrorInfo)` with no Message, with whatever else is set, gives the same text).
const EMPTY_MESSAGE: &str =
    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.";

/// The error codes the cells measure as wrapped when they leave a column's source call (ColumnSourceErrorsRaise.al: 74 raise sites
/// in a procedure of the report, of a table and of a codeunit, 16 in the arguments; BC 27.5, 28.5 and 29.0), and the two index and
/// range codes, which corpus-pr2670:"RX Cnt Tests" measures in a source and in a format expression (BC 28.5, open). Each code is
/// the code of the error the runner gives the raise site the cell names, and each is served only by equality with it; a code
/// that is not here keeps main's refusal until a cell measures it (the test framework's `MissingUIHandler`, a
/// `DB:RecordExists`, every other `DB:` code, ...).
const WRAPPED_CODES: &[&str] = &[
    "Dialog", // Error with every form of text and of ErrorInfo, a Validate trigger or a Codeunit.Run that raises it, Error('')
    "TestField", // Rec.TestField, every overload
    "NCLCSRTS:TableErrorStr", // Rec.FieldError, every overload
    "Evaluate", // Evaluate into another type
    "InvalidOptionString", // Evaluate into an Option
    "ArgumentOutOfRange", // Substring out of range
    "StringLengthExceeded", // a text too long for a Text[5] or Code[3] parameter
    "AL:DivideByZero", // an operator in the body or in the arguments
    "AL:Overflow", // an overflow in the body or in the arguments
    "IndexOutOfBounds", // an array index out of range
    "OutsidePermittedRange", // CopyStr at position 0, DMY2Date with an invalid part
    "DB:RecordNotFound", // Get, Modify, Delete, Rename and GetBySystemId of a missing row
    "DB:NothingInsideFilter", // FindFirst and FindSet of a missing row
];

/// The codes a source that calls no procedure of its own raised wrapped in the cells, beyond [`WRAPPED_CODES`]
/// (corpus-pr3142:"PColE Tests"): a JsonValue conversion, an unknown FieldRef number, a SelectStr index, and the Modify of a
/// stale record inside `1 + Fn()` or `Row.Method()` (corpus-pr3142:"PColS Tests").
const EXPRESSION_CODES: &[&str] = &["Conversion", "FieldNotFound", "InvalidStringFormat", "DB:RecordChanged"];

/// Whether the cells measure an error that leaves a column's source call as wrapped: its code is one of [`WRAPPED_CODES`], read
/// by equality, and the facts the cells keep fixed hold: no error of a handler function (no cell runs one, and a `StrMenu` or
/// page handler's error keeps a listed code), no TableRelation check, no record in another company, no error that left
/// an `ErrorBehavior(Collect)` procedure (its call stack holds a frame of the target, `Scoped_*` cells `target=Yes`, the fresh
/// error here has none). The platform wraps what AL code raises inside the call, whoever raised it, on a temporary record too.
/// The one error that leaves the call unwrapped in the cells is the Insert of an existing row: BC queues the Insert and raises
/// its duplicate key when the queue is sent, after the column's call (`records/insert_buffer.rs`); its code `DB:RecordExists`
/// is not listed. A field that is added to `RaisedBy` must be decided here.
fn column_error_wrapped(source: SourceError, e: &AlError) -> bool {
    let RaisedBy {
        call: _,
        record,
        relation: None,
        collection: Collection::None,
        handler: false,
        // Not read: the code decides, as for every other error.
        interface_use: _,
        // Not read: its code, MissingUIHandler, is not listed either.
        query_message: _,
        // Not read: an uncatchable error does not become a column's error.
        uncatchable: _,
        // Not read: the codes of a chain end, 19@1439 and the unpinned mark, are not listed either.
        chain_end: _,
    } = e.raised_by
    else {
        return false;
    };
    record.is_none_or(|r| !r.other_company)
        && match source {
            SourceError::ProcedureOrFormat => WRAPPED_CODES.contains(&e.code.as_str()),
            SourceError::Expression => {
                WRAPPED_CODES.contains(&e.code.as_str()) || EXPRESSION_CODES.contains(&e.code.as_str())
            }
            SourceError::Unmeasured => false,
        }
}

/// Which measurements cover an error of a column.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum SourceError {
    /// Of a source that is a call of a procedure, or of a format expression.
    ProcedureOrFormat,
    /// Of another source, at a data item whose late read is measured (`late_columns.rs`).
    Expression,
    /// Of another source anywhere else: only a conversion error is pinned.
    Unmeasured,
}

impl SourceError {
    pub(super) fn of(c: &ir::ReportColumn, errors_measured: bool) -> Self {
        match (c.source_calls_procedure, errors_measured) {
            (true, _) => SourceError::ProcedureOrFormat,
            (false, true) => SourceError::Expression,
            (false, false) => SourceError::Unmeasured,
        }
    }
}

/// The errors a column's arguments raise on a BC major that leaves them unwrapped (ColumnSourceErrorsRaise.al `Arg_*`, 27.5): an
/// operator or an overflow, raised while the arguments are evaluated (no builtin call, the column routine's frame alone).
fn argument_operator_error(e: &AlError) -> bool {
    e.raised_by.call.is_none() && e.frames().len() == 1 && argument_operator_error_code(&e.code)
}

fn argument_operator_error_code(code: &str) -> bool {
    matches!(code, "AL:DivideByZero" | "AL:Overflow")
}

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

/// Whether evaluating `e` only reads constants and places, so that no test can see whether it ran.
/// Narrower than [`crate::effects::reads_only`]: an operator or a builtin can raise an error.
pub(super) fn constant_or_place(e: &ir::Expr) -> bool {
    match e.unconverted() {
        ir::Expr::Const(_) => true,
        ir::Expr::Load(p) => crate::effects::place_reads_only(p, constant_or_place),
        _ => false,
    }
}

/// The table of save routes: how often a save evaluates a column's format expression per Decimal value. `xml`: the save writes
/// the dataset as Xml. `renders_once`: a Word or Custom layout renders the save ([`Session::layout_evaluates_once`]). Cells (BC
/// 28.5, corpus-pr2670:"RX AFP Tests", open):
/// - Xml: Report.SaveAs once, `TestRequestPage.SaveAsXml` twice, whatever the layout.
/// - any other format, Report.SaveAs and request page alike: once when a Word or Custom layout renders, twice for an RDLC
///   or Excel layout, one a reportextension adds too (Word, Pdf, Excel). Which layout renders decides, not how it was selected.
/// - `None`: not evaluated, the answer from before the assumption.
pub(crate) fn format_evaluations(request_page: bool, xml: bool, renders_once: Option<bool>) -> u8 {
    match renders_once {
        _ if xml => 1 + u8::from(request_page),
        Some(once) => 2 - u8::from(once),
        None => 0,
    }
}

/// Which layout renders one save: found once before the run and kept for what fails after it, so that one save raises
/// SelectReportLayoutCode at most once.
#[derive(Clone, Copy, Default)]
pub(crate) struct SaveLayout {
    /// [`format_evaluations`]'s `renders_once`.
    pub(crate) once: Option<bool>,
    /// Under a Custom default layout, whether a Custom layout renders; `None`: the selection was not read.
    custom: Option<bool>,
}

impl SaveLayout {
    fn once(once: bool) -> Self {
        SaveLayout {
            once: Some(once),
            custom: None,
        }
    }
}

impl Session {
    /// Whether a Word or Custom layout renders the save of `schema` that `output` plans: the layout the selection facts name (a
    /// temporary selection's user-defined Word layout, the company's RDLC row, the built-in layout of the other kind), else the
    /// default layout. `None`: a Custom default layout under a selection of another layout ([`Session::custom_layout_renders`]),
    /// and every Xml save (`xml`), where BC reads no layout selection
    /// (corpus:"LT V Platform Event Tests"/ChangeVarArguments_XmlSaveAs_First, PW_RaisedEvents_SaveAsForms).
    pub(crate) fn layout_evaluates_once(
        &mut self,
        output: Option<&SaveOutput>,
        schema: &Schema,
        xml: bool,
    ) -> Result<SaveLayout, Signal> {
        if xml {
            return Ok(SaveLayout::default());
        }
        let report = schema.report();
        let default_kind = report.default_layout_kind.as_str();
        // Reading the selection raises ReportManagement's event: only where a format expression can run.
        let formats = !report.extensions.is_empty()
            || (report.items.iter()).any(|i| i.columns.iter().any(|c| c.format_routine.is_some()));
        if default_kind == "custom" && formats {
            let custom = self.custom_layout_renders(output, schema)?;
            return Ok(SaveLayout {
                once: custom.then_some(true),
                custom: Some(custom),
            });
        }
        if let Some(SaveOutput::Rendered(plan)) = output {
            let facts = plan.facts();
            if facts.selection == Selection::TempWord {
                return Ok(SaveLayout::once(true));
            }
            if facts.stored == Stored::RdlcBuiltin {
                return Ok(SaveLayout::once(false));
            }
            if facts.selection == Selection::RowOnExcel {
                return Ok(SaveLayout::once(plan.row_kind() == Some("word")));
            }
            if facts.selection == Selection::OtherKind {
                return Ok(SaveLayout::once(default_kind == "rdlc"));
            }
        }
        Ok(SaveLayout::once(matches!(default_kind, "word" | "custom")))
    }

    /// Whether a report whose default layout is Custom is rendered by a Custom layout: nothing selects a layout, or the one
    /// tenant row names a Custom layout. A company "Custom Layout" row with a code is a row of another layout:
    /// SelectReportLayoutCode answers the code, while SelectedBuiltinLayoutType answers None as without a row (cells
    /// `MC_RowCustom*` of corpus pull request 2670; with an empty code the save is as without a row). The runner merges
    /// every save of such a report with the Custom layout, and BC renders the layout a row or a held name selects: those
    /// saves keep main's answer (no format expression runs, a failing column refuses).
    fn custom_layout_renders(&mut self, output: Option<&SaveOutput>, schema: &Schema) -> Result<bool, Signal> {
        if self.design_time_selection().is_some() {
            return Ok(false);
        }
        let renders = |selection, row_kind: Option<&str>| selection == Selection::None || row_kind == Some("custom");
        match output {
            // A request page save the ADR-040 allow-list discards: its plan read the selection and is gone.
            None => return Ok(false),
            Some(SaveOutput::Rendered(plan)) => {
                if let Some((selection, row_kind)) = plan.read_selection() {
                    return Ok(renders(selection, row_kind));
                }
            }
            Some(_) => {}
        }
        let facts = self.selection_fact(schema, Some(Declares::Other))?;
        Ok(renders(facts.selection, facts.row_kind.as_deref()))
    }

    /// An error that leaves the run of a request page save: the error of a column's format expression leaves the handler as
    /// it is; every other one is [`Session::page_save_error`]'s. That refuses the error of a column's source: BC raises it
    /// only after the handler has ended, and the runner runs the report at the save call (issue 11594).
    pub(crate) fn request_page_save_error(
        &mut self,
        e: Box<AlError>,
        schema: &Schema,
        xml: bool,
        (output, layout): (Option<&SaveOutput>, SaveLayout),
    ) -> Signal {
        let wrapped = std::mem::take(&mut self.report.column_error) == ColumnError::WrappedFormat
            && e.code == "ReportSourceExpression";
        let served = wrapped && self.column_session(schema);
        match served.then(|| self.column_selection_served(schema, xml, output, layout)) {
            Some(Ok(true)) => {}
            Some(Err(signal)) => return signal,
            Some(Ok(false)) | None => return self.page_save_error(e),
        }
        assume(Assumption::ReportColumnSourceError);
        self.report.page_save_raised = Some(e.code.clone());
        Signal::Error(e)
    }

    /// Evaluates the AutoFormatExpression of column `c` for a Decimal value, right after the column's source: BC does it once per
    /// value or twice ([`format_evaluations`]), whatever the expression calls; a failing
    /// call ends it, and its error is the column's, whatever the source is (corpus-pr2670:"RX AFP Tests", open: the assumption). An expression that only reads leaves nothing to see, so it is assumed only when it fails.
    /// What it answers is not used yet (`column_formatter.rs`).
    pub(super) fn evaluate_column_format(
        &mut self,
        c: &ir::ReportColumn,
        name: &str,
        object: usize,
        format: usize,
        owner: &Inst,
    ) -> Result<(), Signal> {
        let times = self.report.dataset.as_ref().map_or(1, |d| d.format_evaluations);
        if times == 0 {
            return Ok(());
        }
        let silent = self.engine.program.objects[object].routines[format]
            .body
            .read(|stmts| matches!(stmts, [ir::Stmt::Exit(Some(e))] if constant_or_place(e)));
        if !silent {
            assume(Assumption::ReportColumnFormatProcedure);
        }
        for _ in 0..times {
            match self.call(object, format, owner.clone(), Vec::new()) {
                Ok(_) => {}
                Err(Signal::Error(e)) => {
                    assume(Assumption::ReportColumnFormatProcedure);
                    let signal = self.column_source_error(c, name, SourceError::ProcedureOrFormat, e);
                    if self.report.column_error == ColumnError::Wrapped {
                        self.report.column_error = ColumnError::WrappedFormat;
                    }
                    return Err(signal);
                }
                Err(other) => return Err(other),
            }
        }
        Ok(())
    }

    /// What a failed column source leaves: the conversion error wrapped as pinned, any other error of a source that calls a
    /// procedure wrapped under the assumption (a fresh error: only the text and the code are measured, not the exception, the
    /// origin or the frames of the wrapped error), the error of an operator of the arguments left as it is on a BC major that does not wrap it, and
    /// an error with no message other than `Error('')` refused.
    /// `source`: which measurements cover the expression that failed, a column source or a format expression
    /// (`evaluate_column_format`).
    pub(super) fn column_source_error(
        &mut self,
        c: &ir::ReportColumn,
        name: &str,
        source: SourceError,
        mut e: Box<AlError>,
    ) -> Signal {
        let wrap = |message: &str| {
            format!("The SourceExpr for report control '{name}' is not valid. The following error occurred: {message}")
        };
        if e.code == "ConversionCast" {
            e.message = wrap(&e.message);
            e.code = "ReportSourceExpression".into();
            return Signal::Error(e);
        }
        if source == SourceError::Unmeasured {
            return Signal::unsupported(format!(
                "report column {}: an error in its source expression ({}): only a conversion error, the error of a source that \
                 calls a procedure and the errors of a data item's columns in an Xml dataset are pinned",
                c.name, e.code
            ));
        }
        if !column_error_wrapped(source, &e) {
            return Signal::unsupported(format!(
                "report column {name}: an error in its source expression ({}) whose code, raise site or record no cell measures (the \
                 test framework's unhandled dialog or handler error, a database error other than the cells', a TableRelation, a record in \
                 another company or an error collection scope): not pinned",
                e.code
            ));
        }
        // BC 27 leaves an operator error of the arguments unwrapped.
        if argument_operator_error(&e) {
            let major = self.engine.target.as_ref().map_or(29, |t| t.bc.major);
            if !inherited_in(
                self.engine.target.as_ref(),
                al_version::report_column_operator_error_wrapped(major),
            ) {
                // Unwrapped is measured for the arguments of a procedure call only.
                if source != SourceError::ProcedureOrFormat {
                    return Signal::unsupported(format!(
                        "report column {name}: an operator error in its source expression ({}) is not pinned on this version",
                        e.code
                    ));
                }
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
        Signal::Error(Box::new(
            AlError {
                message: wrap(message),
                code: "ReportSourceExpression".into(),
                ..Default::default()
            }
            .with_marks_of(&e),
        ))
    }

    /// The operator or overflow error of a column's arguments on a BC major that does not wrap it (ColumnSourceErrorsRaise.al
    /// `Rep_Arg_*`, `Tab_Arg_*`, `Cu_Arg_*`, BC 27.5): raised as it is; its call stack holds the frames outside the SaveAs only
    /// (`stmt|stack = own=3 target=No`), as the wrapped error's.
    fn unwrapped_operator_error(&mut self, e: Box<AlError>) -> Signal {
        self.report.column_error = ColumnError::Unwrapped;
        Signal::Error(Box::new(
            AlError {
                message: e.message.clone(),
                code: e.code.clone(),
                ..Default::default()
            }
            .with_marks_of(&e),
        ))
    }

    /// What a SaveAs makes of the error its run left, when a column's source raised it (set by [`Session::column_source_error`],
    /// cleared at the start of each run): served as the call's normal error handling in the cells of [`Session::column_cell_served`],
    /// refused in every other. Any other error is [`ColumnSave::Other`].
    pub(super) fn save_column_error(&mut self, e: Box<AlError>, schema: &Schema, call: &FailedSave) -> ColumnSave {
        let kind = std::mem::take(&mut self.report.column_error);
        let left = match kind {
            ColumnError::Wrapped | ColumnError::WrappedFormat => e.code == "ReportSourceExpression",
            ColumnError::Unwrapped => argument_operator_error_code(&e.code),
            ColumnError::None => false,
        };
        if !left {
            return ColumnSave::Other(e);
        }
        let served = match kind {
            ColumnError::Wrapped | ColumnError::WrappedFormat => match self.column_cell_served(schema, call) {
                Ok(served) => served,
                Err(signal) => return ColumnSave::Answer(Err(signal)),
            },
            _ => self.operator_cell_served(schema, call),
        };
        if !served {
            // The one refusal whose shape the layout alone does not show.
            let shape = if schema.report().default_layout_kind == "custom" {
                "the report, the layout, a held design-time name or a selection row of another layout (a company \"Custom Layout\" \
                 row with a code is one) or the call"
            } else {
                "the report, the layout or the call"
            };
            return ColumnSave::Answer(Err(Signal::unsupported(format!(
                "an error in the source of a column of report \"{}\" in a SaveAs as {} ({shape} is not one the cells measure): {}",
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

    /// The facts every served save of a report without an extension shares (the table in the file header).
    fn column_session(&self, schema: &Schema) -> bool {
        !schema.report().processing_only
            && !self.company_build
            && !self.output_is_ignored(schema)
            && self.column_ext(schema) == Some(Ext::None)
    }

    /// Whether the selection of a save of a report without an extension is a row of the table in the file header.
    fn column_selection_served(
        &mut self,
        schema: &Schema,
        xml: bool,
        output: Option<&SaveOutput>,
        layout: SaveLayout,
    ) -> Result<bool, Signal> {
        if xml {
            return Ok(true);
        }
        if schema.report().default_layout_kind == "custom" {
            return match layout.custom {
                Some(renders) => Ok(renders),
                None => self.custom_layout_renders(output, schema),
            };
        }
        Ok(matches!(output, Some(SaveOutput::Rendered(plan)) if matches!(
            plan.facts().selection,
            Selection::None | Selection::SameKind | Selection::OtherKind | Selection::RowOnExcel
        )))
    }

    /// Whether a wrapped column error is served for this SaveAs: a row of the table in the file header.
    fn column_cell_served(&mut self, schema: &Schema, call: &FailedSave) -> Result<bool, Signal> {
        if !matches!(call.output, SaveOutput::Discard) && self.column_session(schema) {
            return self.column_selection_served(schema, call.format == "Xml", Some(call.output), call.layout);
        }
        Ok(self.extended_column_cell_served(schema, call))
    }

    fn extended_column_cell_served(&self, schema: &Schema, call: &FailedSave) -> bool {
        let report = schema.report();
        let (Some(base), Some(ext)) = (self.column_base(schema), self.column_ext(schema)) else {
            return false;
        };
        if report.processing_only || !self.plain_session(schema, call) {
            return false;
        }
        ext != Ext::None
            && matches!(
                (call.format, base, ext),
                ("Xml", Base::NoLayout | Base::RdlcFile, _)
                    | ("Xml", Base::RdlcNoFile, Ext::None | Ext::Columns)
                    | ("Xml", Base::Word, Ext::None)
                    | ("Pdf" | "Excel" | "Word", Base::RdlcFile, _)
                    | ("Pdf" | "Excel" | "Word", Base::NoLayout, Ext::RdlcLayout)
            )
    }

    /// Whether the cells measure the unwrapped operator error (BC 27): Report.SaveAs of the plain static call as Xml, of a report with
    /// no layout and no extension (ColumnSourceErrorsRaise.al `Arg_*`).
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
                && x.on_pre_rendering.is_none()
                && x.added.is_empty()
                && x.adds.is_empty()
                && x.labels.is_empty()
                && matches!(x.modifies.as_slice(), [m] if m.request_filter_fields.is_none()
                    && m.before.is_none() && m.after.is_some() && m.before_pre.is_none() && m.after_pre.is_none()
                    && m.before_post.is_none() && m.after_post.is_none())
        })
    }
}
