//! An AL error that leaves the run of a `Report.SaveAs` (moved out of `report_save_core`): whether the SaveAs raises it or
//! answers false, and what the last error holds then. One rule (corpus pull request 1579, issue 8486): SaveAs never swallows
//! the error. The statement form raises it; the Boolean form answers false and holds it as the last error. Each shape it
//! runs for is pinned or under the assumption `saveas-trigger-error-reaches-caller` (one write-free run) or
//! `saveas-onprereport-error-writes` (the cells of corpus pull request 2083: a run that wrote nothing or one Insert, the
//! caller's transaction state at the call, a Commit in the trigger, more layout sets, one extension that adds layouts); [`Session::trigger_error_cover`] is the one place that names them. Every other shape keeps main's answer or main's refusal.

use super::column_source_error::{ColumnSave, SaveLayout};
use super::dataset_limit::is_cancel;
use super::run_request_page::{PageCall, PageForm};
use super::*;
use crate::pages::relation_lookup_close::{CLOSING_ERRORS, closing_error};
use crate::report_placeholder::SaveOutput;
use crate::report_save::html_init::HtmlLayout;
use crate::report_save::{self as save, DataItems, Extensions, Kind, ReadySeen, ReportFacts, Selection, Stored};
use crate::state::{MeasuredPage, TxWrite, TxWriteKind};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::{AlError, ExceptionKind};
use al_builtins::value::WriteLogMark;

/// The SaveAs an error left.
pub(crate) struct FailedSave<'a> {
    pub format: &'a str,
    /// The parameters string is empty.
    pub no_parameters: bool,
    /// The target is a stream, not a server file.
    pub stream: bool,
    pub record_ref: bool,
    /// OnInitReport of the report variable, which this call is the first use of, quit the report.
    pub quit: bool,
    /// `Rep.SaveAs(..)` on a report variable, not the static `Report.SaveAs(Id, ..)`.
    pub by_variable: bool,
    /// The target is a stream, the parameters string is empty and no RecordRef is given.
    pub plain_stream: bool,
    pub result_used: bool,
    /// What the save table planned before the run (`static_or_variable_save`): for Pdf and Word its fact vector.
    pub(super) output: &'a SaveOutput,
    /// Which layout renders the save, as found before the run.
    pub(super) layout: SaveLayout,
    /// The database's write mark when the run started ([`Session::save_run`]).
    pub(super) changes: WriteMark,
    /// The measured RunRequestPage the run made, if any (`request_page_closed`).
    pub(super) page: Option<MeasuredPage>,
    /// The SaveAs ran by number, or on a report variable that was not used before (`SaveRun::fresh`).
    pub(super) fresh: bool,
}

impl<'a> FailedSave<'a> {
    /// The call: `at` 0 is a report variable; the target, the parameters string and the RecordRef.
    pub(super) fn of(
        format: &'a str,
        at: usize,
        (target, parameters, record_ref): (&SaveTarget, &al_builtins::text::Txt, Option<&Value>),
        result_used: bool,
    ) -> Self {
        FailedSave {
            format,
            by_variable: at == 0,
            no_parameters: parameters.is_empty(),
            stream: matches!(target, SaveTarget::Stream(_)),
            record_ref: record_ref.is_some(),
            quit: false,
            plain_stream: matches!(target, SaveTarget::Stream(_)) && parameters.is_empty() && record_ref.is_none(),
            result_used,
            output: &SaveOutput::Dataset,
            layout: SaveLayout::default(),
            changes: WriteMark::default(),
            page: None,
            fresh: false,
        }
    }

    /// With what the save table planned and what the run left ([`Session::save_run`]).
    pub(super) fn after(self, (output, layout): (&'a SaveOutput, SaveLayout), end: SaveRunEnd) -> Self {
        FailedSave {
            output,
            layout,
            changes: end.changes,
            page: end.page,
            fresh: end.fresh,
            ..self
        }
    }
}

/// What a SaveAs run left for the gate: the write mark at its start and the measured RunRequestPage it made.
pub(super) struct SaveRunEnd {
    changes: WriteMark,
    page: Option<MeasuredPage>,
    fresh: bool,
}

/// What a run may change and still be the cells' shape: the write counts of the stores a run can write (the company's
/// store and the store of each CRM table connection, `records.rs` `store_of`; temporary records live in neither and do not
/// count). `MemStore::writes`, not the change counter: a snapshot put back (a failed Isolated subscriber) restores the change
/// counter but not the write count, so a write rolled back still counts. And the count of reports started (`ReportState::reports_started`): the run of the SaveAs itself, and no other.
#[derive(Default)]
pub(super) struct WriteMark {
    store: u64,
    crm: Vec<(u32, u64)>,
    reports: u64,
    /// The errors AL code caught so far (`Session::caught_errors`): the cells catch none inside the run.
    caught: u64,
    /// The end of the open transaction's Record write log (`TxState::write_log_mark`), to tell what a run wrote.
    log: Option<WriteLogMark>,
}

/// What the run of a SaveAs wrote to the database since its start mark ([`Session::run_writes`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum RunWrites {
    Nothing,
    /// One Record Insert into the company's tables, with RunTrigger false and no other write, as the OnPreReport of the
    /// cells of corpus pull request 2083 (`SOW Mode.Fire`, site 6).
    OneInsert,
    Other,
}

/// The write log split at the call ([`Session::write_split`]).
struct WriteSplit<'a> {
    caller: &'a [TxWrite],
    run: &'a [TxWrite],
    /// An AL `Commit()` ran in the run: `caller` and `run` are the writes that Commit made durable.
    committed: bool,
}

/// The transaction state of the cells of `saveas-onprereport-error-writes` ([`Session::cells_tx`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum CellsTx {
    /// No write of the caller pending and no Commit in the run: the cells' NoWrite (DeleteAll, Commit) and Committed (the
    /// caller's row inserted and committed), which the log cannot tell apart, and a guarded `Codeunit.Run` after a Commit.
    Clear,
    /// The caller's own Insert pending, no Commit in the run.
    Pending,
    /// The caller's own Insert pending, and an AL `Commit()` in the run (sites 7 and 8 of the cells).
    PendingCommitted,
}

/// The layout set of the report in the cells ([`Session::measured_onprereport_error_writes`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum CellsSet {
    Word,
    Rdlc,
    Excel,
    Multi,
    Tri,
    Ext,
}

/// How a SaveAs is called ([`Session::call_form`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum CallForm {
    Bool,
    Try,
    Assert,
}

/// One Record Insert into the session company's tables with RunTrigger false (the writes of the cells of
/// `saveas-onprereport-error-writes`: the caller's `Start` and the trigger's site 6).
fn cells_insert(t: &TxWrite) -> bool {
    t.kind == TxWriteKind::Insert && !t.through_recordref && t.company.is_none() && t.by.is_some_and(|b| !b.run_trigger)
}

/// An `Error('literal')`: code Dialog, of the Dialog kind (the error the cells raise in their triggers, handlers and
/// SetupPrinters subscriber).
fn literal_error(e: &AlError) -> bool {
    e.code == "Dialog" && e.exception == ExceptionKind::Dialog
}

/// Whether the answer of a SaveAs whose OnPostReport failed with `e`, once its output was written, is measured
/// ([`Session::false_or_raise`]; assumptions `saveas-init-and-post-report-error`, `report-document-ready-event`).
pub(super) fn answered_after_output(e: &AlError) -> bool {
    is_cancel(&e.code) || literal_error(e)
}

/// Whether the answer is measured for a save whose document the event had before OnPostReport raised `e`: the outputs of
/// [`measured_output`], and Pdf and Word of an RDLC report
/// (corpus-pr3091:"Test Report Ready Triggers"/ExtendedReport_PostReportError_SkipsExtensionPostReport).
pub(super) fn answered_after_event(e: &AlError, schema: &Schema, format: &str) -> bool {
    let rdlc = matches!(format, "Pdf" | "Word") && schema.report().default_layout_kind == "rdlc";
    answered_after_output(e) && (rdlc || measured_output(e, schema, format))
}

/// The outputs of the OnPostReport cells of `saveas-init-and-post-report-error`: the Xml dataset (no layout and an RDLC, a Word
/// and an Excel layout, with and without an extension; corpus PR 2582 MDO_Excel_Xml_Post, MDO_ExcelExt_Xml_Post for Excel),
/// Word, Pdf and Html of a report with a Word layout (Word also
/// with an extension), and after the cancel only (the save without an error did not render there) Pdf of a report with an RDLC
/// layout and no extension.
fn measured_output(e: &AlError, schema: &Schema, format: &str) -> bool {
    let report = schema.report();
    let layout = report.default_layout_kind.as_str();
    match (format, report.extensions.is_empty()) {
        ("Xml", _) => true,
        ("Word", _) | ("Pdf" | "Html", true) if layout == "word" => true,
        ("Pdf", true) => is_cancel(&e.code) && layout == "rdlc",
        _ => false,
    }
}

/// What measures the error of a SaveAs.
#[derive(PartialEq)]
enum Cover {
    /// corpus:"LT PnB SaveAs Xml"/PW_TriggerError_InPreReport_LastError.
    Pinned,
    /// The cells of an open corpus pull request: 1579 (`saveas-trigger-error-reaches-caller`) or 2083
    /// (`saveas-onprereport-error-writes`).
    Assumed(Assumption),
    Not,
}

impl Session {
    /// The run of a SaveAs (`reports.rs` `report_save_core`), its report body in its transaction world (`enters`). Before it
    /// no report trigger has failed yet, and the run is the one the RunRequestPage gate reads (`ReportState::save_run`) until
    /// it ends; then it is cleared, and what it left is returned with the run's result for [`FailedSave::after`].
    pub(super) fn save_run<T>(
        &mut self,
        (report, report_by_number): (usize, bool),
        enters: bool,
        body: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> (SaveRunEnd, Result<T, Signal>) {
        self.clear_trigger_origin();
        self.report.column_error = crate::state::ColumnError::None;
        // The report body the SaveAs is about to start counts one.
        let expected = self.report.reports_started + 1;
        // A SaveAs by number always runs a new instance; one on a report variable, a fresh one only when the variable was not
        // used before (`fresh_receiver`).
        let fresh = report_by_number || self.report.fresh_receiver;
        self.report.save_run = Some(crate::state::SaveRun {
            report,
            expected,
            fresh,
            pending: None,
            page: None,
        });
        let changes = WriteMark {
            reports: expected,
            ..self.save_write_mark()
        };
        let ran = self.report_in_world(enters, body);
        let run = self.report.save_run.take();
        let end = SaveRunEnd {
            changes,
            page: run.and_then(|r| r.page),
            fresh: run.is_some_and(|r| r.fresh),
        };
        (end, ran)
    }

    /// The one method that clears the origin of an error (`failed_trigger`): a catch (`caught_errors.rs`), a SaveAs that answers
    /// false, and the start of a SaveAs run. [`Session::note_trigger_end`] also clears it when a trigger returns (a trigger
    /// that returns caught whatever failed inside it); every write of the origin is in this file.
    pub(crate) fn clear_trigger_origin(&mut self) {
        self.report.failed_trigger = None;
    }

    /// Whether `inst` is used for the first time (`reports.rs` `report_init_by`, which every instance's first use reaches); the
    /// first use of a report instance counts as a report that starts.
    pub(crate) fn first_report_use(&mut self, inst: &Inst) -> bool {
        let first = !inst.borrow().initialized;
        let object = inst.borrow().object as usize;
        if first && self.engine.program.objects[object].is_kind(al_ir::ObjKind::Report) {
            self.report.reports_started += 1;
        }
        first
    }

    /// The start of a report body (`reports.rs` `report_body`): it counts as a report that starts, then a `[ReportHandler]` may
    /// take the run (`report_handler_takes_run`).
    pub(crate) fn report_body_starts(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        shows_page: bool,
        save_as: bool,
    ) -> Result<bool, Signal> {
        self.report.reports_started += 1;
        if shows_page {
            self.runner_log_other_step(crate::storage_checkpoint::NotKept::ReportPage);
        }
        self.report_handler_takes_run(inst, schema, shows_page, save_as)
    }

    /// The start of a `RunRequestPage` call (`reports/run_request_page.rs`), before any AL code it runs (the static form's
    /// SubstituteReport and SetupPrinters, OnInitReport, the request page): it counts as a report that starts, also on an
    /// instance that was first used before.
    pub(crate) fn request_page_call_starts(&mut self) {
        self.report.reports_started += 1;
    }

    /// The request page part of a `RunRequestPage` (`run_request_page.rs` `report_request_only`): a `[ReportHandler]` may
    /// answer it (`report_handler_answers`, only without seed parameters). Otherwise, in a measured shape
    /// (`measured_request_page`), the trigger that runs it waits for the page to close (`request_page_closed`).
    pub(crate) fn request_page_only_starts(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        call: &PageCall,
    ) -> Result<bool, Signal> {
        let answered = call.seed.is_none() && self.report_handler_answers(inst, schema)?;
        // A held SetupPrinters error is not held with a [ReportHandler] bound (`report_page_facts`).
        debug_assert!(!(answered && call.printers_error.is_some()));
        let pending = if answered {
            None
        } else {
            self.measured_request_page(inst, schema, call)
        };
        if let Some(run) = self.report.save_run.as_mut() {
            run.pending = pending;
        }
        Ok(answered)
    }

    /// How the page of a `RunRequestPage` closed (`run_request_page.rs` `report_request_only`).
    ///
    /// An error a SetupPrinters subscriber raised during the static call (held by `report_run_request_page`) comes out now,
    /// after the handler ran (corpus pull request 1687, reports/layouts-saveas/SaveAsTriggerRequestPage.al at d5fd5e3a; handler
    /// calls 1 or 6 in every cell). Only an error of the shape `printers_shape` reads is held, and the call must still be
    /// that shape (the instance's facts, `request_page_facts`, and in a SaveAs run the measured call, `pending`):
    /// - the handler closed the page with OK or Cancel: the subscriber's error comes out wrapped as an error of the page's
    ///   close, `TestWrapped/One or more errors occurred while closing the page.\\P1` (OK: :547-569
    ///   SaveAsReqPage_StaticTopLevel_SetupPrintersError, :647-667 _AssertError, :670-692 _CodeunitRun outside any report,
    ///   :528-544 SaveAsReqPage_OnPreReport_StaticSetupPrintersError_SixCallForms in a SaveAs report's OnPreReport; Cancel:
    ///   :633-644 SaveAsReqPage_StaticTopLevel_SetupPrintersErrorCancel, :600-616
    ///   _OnPreReport_StaticSetupPrintersErrorCancel_SixCallForms);
    /// - the handler raised a literal error of its own: that error comes out as it is, `Dialog/H1`, not wrapped (:620-631
    ///   SaveAsReqPage_StaticTopLevel_SetupPrintersErrorHandlerError, :582-598
    ///   _OnPreReport_StaticSetupPrintersErrorHandlerError_SixCallForms).
    ///
    /// Any other close of a held error (another kind of handler error, another report started meanwhile) is refused: no
    /// cell measures it, and main's answer, the error before the page opened, can no longer be given.
    ///
    /// In a measured shape of a SaveAs run, the call is the RunRequestPage the cells measure: the page closed with OK or
    /// with an error (its handler's, as the page runs no trigger of its own; or the held SetupPrinters error, which a
    /// Cancel also gives), and for the static form only with an error (an error of the trigger after it returned is not
    /// measured), and no other report started meanwhile. Its count is taken back, and the trigger that ran it is the one
    /// the error may leave (`trigger_error_cover`). A Cancel is not measured, except with a held SetupPrinters error.
    pub(crate) fn request_page_closed(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        closed: Result<(RequestClosed, Option<String>), Signal>,
        call: &mut PageCall,
    ) -> Result<(RequestClosed, Option<String>), Signal> {
        let pending = self.report.save_run.as_mut().and_then(|r| r.pending.take());
        let mut closed = closed;
        let mut wrapped = false;
        if let Some(e) = call.printers_error.take() {
            // The facts the hold read (`printers_shape`), now with the instance, the count of a SaveAs run (`pending`) and
            // the close. The handler closed the page with OK or Cancel: the subscriber's error comes out wrapped. The handler
            // raised a literal error of its own: that error comes out, not wrapped, and the subscriber's is dropped. Any other
            // close of a held error is refused: the handler has run, so main's answer, the error before the page opened, can
            // no longer be given, and no cell measures it.
            let shape = (pending.is_some() || self.measured_caller()) && self.request_page_facts(inst, schema);
            match &closed {
                Ok((RequestClosed::Ok | RequestClosed::Cancel, _)) if shape => {
                    closed = Err(closing_error(&e.message));
                    wrapped = true;
                }
                Err(Signal::Error(own)) if shape && literal_error(own) => {}
                _ => {
                    return unsupported(format!(
                        "an error of a SetupPrinters subscriber in a static RunRequestPage whose page closed in a way, or \
                         in a call, that is not measured: {}",
                        e.message
                    ));
                }
            }
            assumptions::assume(Assumption::SaveasTriggerErrorReachesCaller);
        }
        let (own, static_form) = match call.form {
            PageForm::Variable => (1, false),
            _ => (2, true),
        };
        let started = self.report.reports_started;
        let ended = match &closed {
            Ok((RequestClosed::Ok, _)) => !static_form,
            Err(Signal::Error(_)) => true,
            _ => false,
        };
        if let Some(run) = self.report.save_run.as_mut()
            && let Some(trigger) = pending
            && run.expected + own == started
            && ended
        {
            run.page = Some(MeasuredPage { trigger, wrapped });
            self.report.reports_started -= own;
        }
        closed
    }

    /// Whether a report method ran on `inst` since it was made (`report_methods_ran`).
    pub(crate) fn report_method_ran_on(&self, inst: &Inst) -> bool {
        self.report
            .report_methods_ran
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
    }

    /// Whether `inst`, the receiver `receiver` of a report method in frame `f`, is the fresh variable the SaveAs cells save
    /// through: a local the routine declares, holding the instance its declaration made (`Frame::declared_reports`), whose
    /// first use is the SaveAs (corpus pull request 1747, SaveAsTriggerErrorsReportExt.al at f19b3ef7: `SRX Mode` Save and
    /// SaveStatement :85-122, the `_VariableAssigned_Pdf` tests :569-608). Nothing used it (not initialized, no report method
    /// ran on it). A global, a parameter, a local that holds another instance (an assignment) and one handed by reference before
    /// (`Clear`, a `var` argument: `forget_declared_reports`) are not fresh.
    pub(crate) fn report_variable_fresh(&self, inst: &Inst, receiver: Option<&ir::Arg>, f: &crate::Frame) -> bool {
        let declared = match receiver {
            Some(ir::Arg::Ref(ir::Place::Local(slot))) => {
                (f.declared_reports.iter()).any(|(s, w)| s == slot && w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
            }
            _ => false,
        };
        declared && !inst.borrow().initialized && !self.report_method_ran_on(inst)
    }

    /// The report variables the routine of `chunk` declares (`Chunk::report_locals`), by slot, with the instance each
    /// declaration made in `locals`, its slots as the frame starts (`Frame::declared_reports`). None for a routine that runs
    /// without a chunk.
    pub(crate) fn declared_reports(
        chunk: Option<&crate::exec::Chunk>,
        locals: &[Value],
    ) -> Vec<(usize, std::rc::Weak<RefCell<Instance>>)> {
        let Some(c) = chunk.filter(|c| !c.report_locals.is_empty()) else {
            return Vec::new();
        };
        (c.report_locals.iter())
            .filter_map(|&i| match locals.get(i) {
                Some(Value::Codeunit(rc)) => Some((i, Rc::downgrade(rc))),
                _ => None,
            })
            .collect()
    }

    /// A declared report local handed by reference to a builtin (`Clear`) or a procedure (a `var` argument) no longer counts
    /// as declared (`Frame::declared_reports`): no cell passes the variable on before the save, and `Clear` of an unused
    /// instance keeps it.
    pub(crate) fn forget_declared_reports(args: &[ir::Arg], f: &mut crate::Frame) {
        let by_ref = |slot: usize| {
            args.iter()
                .any(|a| matches!(a, ir::Arg::Ref(ir::Place::Local(l)) if *l == slot))
        };
        f.declared_reports.retain(|(s, _)| !by_ref(*s));
    }

    /// Notes that a report method ran on the instance it was called on, or for a `CurrReport` call on the running one
    /// (`reports/excel_sheets.rs` `report_call`): that instance no longer had only procedure calls since it was made.
    pub(crate) fn note_report_method(&mut self, receiver: Option<Value>, running: &Inst) {
        let inst = match receiver {
            Some(Value::Codeunit(rc)) => rc,
            _ => running.clone(),
        };
        let list = &mut self.report.report_methods_ran;
        if !list.iter().any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, &inst))) {
            list.retain(|w| w.strong_count() > 0);
            list.push(Rc::downgrade(&inst));
        }
    }

    /// The trigger of the SaveAs report that runs this RunRequestPage, when the call is a shape corpus pull request 1687
    /// measures (reports/layouts-saveas/SaveAsTriggerRequestPage.al at d5fd5e3a, codeunit 77423): during a SaveAs run
    /// (`save_run`) in which no other report started, with no parameters, the first RunRequestPage of the run, of another
    /// report whose page and report are the cells' (`request_page_facts`), either
    /// - on a report variable, from the SaveAs report's own OnPreReport or OnPostReport (:334-380 the Boolean form as Pdf and
    ///   Word; :402-508 the _SixCallForms tests, Pdf, Word and Xml, each as the statement form inside Codeunit.Run and as the
    ///   Boolean form): the variable was cleared and then had only procedure calls (`UseOtherEarlier` :135-139); or
    /// - as the static `Report.RunRequestPage(Id)` with no SubstituteReport swap, from the SaveAs report's own OnPreReport
    ///   (:510-544 SaveAsReqPage_OnPreReport_StaticHandlerError_SixCallForms and _StaticSetupPrintersError_SixCallForms, and
    ///   :582-616 _StaticSetupPrintersErrorHandlerError_SixCallForms and _StaticSetupPrintersErrorCancel_SixCallForms):
    ///   it counts its call and its new instance's first use, and the other report has no OnInitReport.
    ///
    /// Then the error may only come from the request page handler, the held SetupPrinters error, or for the variable form
    /// from that trigger after the call (`trigger_error_cover`).
    fn measured_request_page(&self, inst: &Inst, schema: &Schema, call: &PageCall) -> Option<TrigKind> {
        let run = self.report.save_run?;
        let (_, kind) = self.report.report_trigger?;
        let (own, form_measured) = match call.form {
            PageForm::Variable => (1, matches!(kind, TrigKind::Pre | TrigKind::PostReport)),
            PageForm::StaticPlain => (2, kind == TrigKind::Pre && schema.report().on_init.is_none()),
            PageForm::Static => (0, false),
        };
        let measured = form_measured
            && call.seed.is_none()
            && run.page.is_none()
            // This call's own counts (`request_page_call_starts`, and the static form's first use) and no other since the
            // run's own report body.
            && run.expected + own == self.report.reports_started
            && schema.object != run.report
            && self.request_page_facts(inst, schema);
        measured.then_some(kind)
    }

    /// Whether the error a SetupPrinters subscriber raised in a static RunRequestPage is held until the page closes
    /// (`report_run_request_page`, before OnInitReport and the page). One predicate, `printers_shape`, over the facts the
    /// cells have, which `request_page_closed` reads again with the close; otherwise the error comes out at once, before the
    /// page opens, as the runtime did before the cells.
    pub(super) fn printers_error_held(
        &self,
        e: Box<AlError>,
        plain: bool,
        schema: &Schema,
    ) -> Result<Box<AlError>, Signal> {
        if !self.printers_shape(&e, plain, schema) {
            return Err(Signal::Error(e));
        }
        // That the page opens and its handler runs is what the cells measure (handler calls 6 and 1, :541 and :566).
        assumptions::assume(Assumption::SaveasTriggerErrorReachesCaller);
        Ok(e)
    }

    /// The shape of a SetupPrinters error the cells measure (SaveAsTriggerRequestPage.al:528-544, :547-569, :582-692,
    /// codeunit 77425 :728-741 `Error('P1')`): a literal error (`literal_error`), a call with no parameters and no swap
    /// (`plain`) of a report with no OnInitReport whose report and page are the cells' (`report_page_facts`), made either
    /// - outside any report, from a procedure that one catcher opened in a test codeunit calls (`measured_caller`), or
    /// - in an OnPreReport during a SaveAs run in which only the run's own report body and this call started
    ///   (`in_save_run_pre_report`; `measured_request_page` then counts the call's first use as well).
    fn printers_shape(&self, e: &AlError, plain: bool, schema: &Schema) -> bool {
        let in_save_run = self.in_save_run_pre_report()
            && self.report.save_run.is_some_and(|run| {
                run.page.is_none() && run.report != schema.object && run.expected + 1 == self.report.reports_started
            });
        literal_error(e)
            && plain
            && schema.report().on_init.is_none()
            && self.report_page_facts(schema)
            && (in_save_run || self.measured_caller())
    }

    /// Outside any report (`outside_reports`), the routine running is a procedure that exactly one catcher calls, and a
    /// routine of a test codeunit opened that catcher (the test method, :547-569, :647-667, :670-692, or a local procedure
    /// of the test codeunit, `TopLevelTry` :694-709 for :620-644). The callers the cells measure, each calling
    /// `RunStaticTopLevel` :95-99:
    /// - a TryFunction whose result is used (`TryStaticTopLevel` :571-578);
    /// - an `asserterror` (:647-667 SaveAsReqPage_StaticTopLevel_SetupPrintersError_AssertError);
    /// - a guarded `Codeunit.Run` whose OnRun calls the procedure (`RPT SaveAsReqPage Top Run` :744-753, :670-692
    ///   SaveAsReqPage_StaticTopLevel_SetupPrintersError_CodeunitRun).
    fn measured_caller(&self) -> bool {
        let tx = &self.tx;
        let depth = self.call_stack.len();
        // The frame the catcher opened, and the call stack depth the call runs at below it.
        let (opened, below) = match (
            tx.used_tries.as_slice(),
            tx.assert_frames.as_slice(),
            tx.guarded_runs.as_slice(),
        ) {
            ([t], [], []) => (t.frame(), 2),
            ([], [a], []) => (*a, 1),
            ([], [], [g]) => (*g, 2),
            _ => return false,
        };
        self.outside_reports()
            && opened > 0
            && depth == opened + below
            && self
                .declared_subtype(self.frames[opened - 1])
                .is_some_and(|t| t.eq_ignore_ascii_case("Test"))
    }

    /// A SaveAs run is in progress and the report trigger that runs is an OnPreReport, where the cells call the static form
    /// (`report_trigger` holds the trigger's call depth, not its report: that it is the SaveAs report's own is left to the
    /// count of `measured_request_page`).
    fn in_save_run_pre_report(&self) -> bool {
        self.report.save_run.is_some() && matches!(self.report.report_trigger, Some((_, TrigKind::Pre)))
    }

    /// No report runs: no SaveAs run, no report run and no report trigger (SaveAsReqPage_StaticTopLevel_SetupPrintersError
    /// calls the static RunRequestPage from a TryFunction of the test).
    fn outside_reports(&self) -> bool {
        self.report.save_run.is_none() && self.report.report_running.is_empty() && self.report.report_trigger.is_none()
    }

    /// The facts of the other report and its instance that the cells have ("RPT SaveAsReqPage Other Rpt" :159-193): the
    /// instance is initialized and no report method ran on it since it was made (`note_report_method`), and the report and
    /// its page are the cells' (`report_page_facts`).
    fn request_page_facts(&self, inst: &Inst, schema: &Schema) -> bool {
        inst.borrow().initialized && !self.report_method_ran_on(inst) && self.report_page_facts(schema)
    }

    /// The other report as the cells have it: processing-only, with no SaveValues, no RequestFilterFields and no extension;
    /// its request page has no SourceTable, no trigger of its own, no control trigger and no extension, and a
    /// `[RequestPageHandler]` is bound to it and no `[ReportHandler]`.
    fn report_page_facts(&self, schema: &Schema) -> bool {
        let o = &self.engine.program.objects[schema.object];
        let report = schema.report();
        let page_plain = o.page.as_ref().is_some_and(|p| {
            p.triggers.is_empty()
                && p.ext_triggers.is_empty()
                && p.extensions.is_empty()
                && p.controls
                    .iter()
                    .all(|c| c.triggers.is_empty() && c.ext_triggers.is_empty())
        });
        let save_values = o
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("SaveValues") && v.trim().eq_ignore_ascii_case("true"));
        report.processing_only
            && !save_values
            && report.items.iter().all(|i| i.request_filter_fields.is_none())
            && report.extensions.is_empty()
            && o.rec_slot.is_none()
            && page_plain
            && self.has_page_handler(UiKind::RequestPage, schema.object as u32)
            && !self.has_page_handler(UiKind::Report, schema.object as u32)
    }

    fn save_write_mark(&self) -> WriteMark {
        WriteMark {
            store: self.store.writes(),
            crm: self.crm_stores.writes(),
            reports: self.report.reports_started,
            caught: self.caught_errors(),
            log: Some(self.tx.write_log_mark()),
        }
    }

    /// What the run wrote since `start` (the mark `save_run` took): nothing in any store, or exactly one Record Insert
    /// into the company's tables (no CRM table connection, no report started), run without triggers, that is the store's last
    /// change (an Insert a failed Isolated subscriber rolled back is not: the rollback restores the change counter).
    fn run_writes(&self, start: &WriteMark) -> RunWrites {
        let now = self.save_write_mark();
        if (now.store, &now.crm, now.reports) == (start.store, &start.crm, start.reports) {
            return RunWrites::Nothing;
        }
        let one = (now.crm == start.crm && now.reports == start.reports && now.store == start.store + 1)
            && self
                .write_split(start)
                .is_some_and(|w| matches!(w.run, [t] if cells_insert(t) && t.after == self.store.change_counter()));
        if one { RunWrites::OneInsert } else { RunWrites::Other }
    }

    /// The Record writes of the open transaction at the call (`caller`: the log up to the run's start mark) and of the run
    /// (`run`). With an AL `Commit()` in the run (exactly one, `TxState::last_commit`, and nothing written after it) the
    /// writes are the log of the transaction that Commit ended, split at the same position. `None` when anything else ended
    /// a transaction since the start (a rollback, an isolated event's or a guarded run's commit, a second Commit).
    fn write_split(&self, start: &WriteMark) -> Option<WriteSplit<'_>> {
        let (ended, pending) = start.log.map(WriteLogMark::parts)?;
        let tx = &self.tx;
        let (log, committed) = match (&tx.last_commit, tx.ended == ended) {
            (_, true) => (tx.writes_since(WriteLogMark::new(ended, 0))?, false),
            (Some(c), false)
                if c.statement && c.ended == tx.ended && tx.ended == ended + 1 && tx.open.writes.is_empty() =>
            {
                (c.writes.as_slice(), true)
            }
            _ => return None,
        };
        let (caller, run) = log.split_at_checked(pending)?;
        Some(WriteSplit { caller, run, committed })
    }

    /// The transaction state the cells of `saveas-onprereport-error-writes` have at the call and in the run (`write_split`):
    /// `Clear`, `Pending` or `PendingCommitted` (the variants say which). A run that inserted a row inserted it into the
    /// table of the caller's row, and `wrote` agrees with the log. Anything else (a pending write that is not one Insert of
    /// the caller's own, a Commit with nothing pending, a Commit in a guarded run) is not the cells' state.
    fn cells_tx(&self, start: &WriteMark, wrote: RunWrites) -> Option<CellsTx> {
        let w = self.write_split(start)?;
        let guarded = !self.tx.guarded_runs.is_empty();
        let same_table = |c: &TxWrite| w.run.iter().all(|r| r.table == c.table);
        let tx = match (guarded, w.caller, w.committed) {
            (_, [], false) => CellsTx::Clear,
            (false, [c], committed) if cells_insert(c) && same_table(c) => {
                if committed {
                    CellsTx::PendingCommitted
                } else {
                    CellsTx::Pending
                }
            }
            _ => return None,
        };
        ((wrote == RunWrites::OneInsert) == (w.run.len() == 1)).then_some(tx)
    }

    /// The form of the call the cells have, read from the catchers the SaveAs runs under: the result used with no catcher
    /// (Boolean), a used TryFunction as the only catcher (Try), an `asserterror` as the only catcher (Assert).
    fn call_form(&self, call: &FailedSave) -> Option<CallForm> {
        let tx = &self.tx;
        match (
            call.result_used,
            tx.used_tries.len(),
            tx.assert_frames.len(),
            tx.guarded_runs.len(),
        ) {
            (true, 0, 0, 0) => Some(CallForm::Bool),
            (false, 1, 0, 0) => Some(CallForm::Try),
            (false, 0, 1, 0) => Some(CallForm::Assert),
            _ => None,
        }
    }

    /// Where a report trigger call ended (`report_trigger_call`): the first trigger an error leaves is its origin, and the
    /// triggers of outer reports it unwinds through keep it (a nested report's OnPostDataItem stays the origin, not the outer
    /// OnPreReport). A trigger that returns leaves no origin: whatever failed inside it was caught.
    pub(super) fn note_trigger_end(&mut self, object: usize, kind: TrigKind, r: &Result<(Value, Vec<Value>), Signal>) {
        self.report.failed_trigger = match r {
            Err(Signal::Error(_)) => self.report.failed_trigger.or(Some((object, kind))),
            _ => None,
        };
    }

    /// OnInitReport of a static SaveAs, which runs before the run of the SaveAs (`save_run`): whether it quit the report, or
    /// the answer of a SaveAs whose result is used and that an error left there. That answer is false, the error stays the
    /// last error and nothing is written, for a `MaximumDatasetSize` cancel of a report the trigger ran and for an
    /// `Error('literal')`, to a stream, whatever the format and the layout (assumption `saveas-init-and-post-report-error`).
    /// The statement form raises it, and so does a SaveAs on a report variable, whose OnInitReport runs before this
    /// (`report_instance`). Any other error, a file target, and a call with parameters or a RecordRef keep main's answer: it
    /// is raised. What the trigger wrote and what the caller has pending are not read: with the result used nothing is rolled
    /// back, as for OnPostReport (corpus PR 2582 MDO_None_Xml_InitIns, MDO_None_Xml_InitPend, MDO_None_Xml_PostPend).
    /// An Html save of the measured layouts answers false after every error, to a stream, to a server file and with a
    /// RecordRef, RDLC (corpus-pr3119:"H8 Html Matrix Tests"/Rdlc_InitInsert, corpus-pr3119:"H8 Html Globals Tests"/Rdlc_ById_InitFailedGet)
    /// and one Word layout (corpus-pr3119:"H8 Html Matrix Tests"/Word_InitError, corpus-pr3119:"H8 Html Globals Tests"/Word_ById_InitFailedGet).
    pub(crate) fn static_save_init(
        &mut self,
        inst: &Inst,
        call: &FailedSave<'_>,
    ) -> Result<Result<bool, Value>, Signal> {
        self.push_init_format(inst, call);
        let ran = self.report_init(inst);
        self.pop_format();
        match ran {
            Err(Signal::Error(e))
                if call.result_used && call.plain_stream && (is_cancel(&e.code) || literal_error(&e)) =>
            {
                assumptions::assume(Assumption::SaveasInitAndPostReportError);
                self.false_or_raise(e, true).map(Err)
            }
            Err(Signal::Error(e)) if call.result_used && self.html_save_layout(inst, call).is_some() => {
                assumptions::assume(Assumption::ReportHtmlSaveInit);
                self.false_or_raise(e, true).map(Err)
            }
            init => init.map(Ok),
        }
    }

    /// `CurrReport.Quit` in OnInitReport of a save that has a layout for its format. The static Html save of a Word layout
    /// answers false, writes nothing and leaves no error (corpus-pr3119:"H8 Html Matrix Tests"/Word_InitQuit).
    pub(super) fn quit_before_save(&mut self, inst: &Inst, call: &FailedSave<'_>) -> Result<Value, Signal> {
        if call.by_variable || self.html_save_layout(inst, call) != Some(HtmlLayout::Renders) {
            return unsupported("CurrReport.Quit in OnInitReport of a SaveAs (what the dataset holds is not pinned)");
        }
        assumptions::assume(Assumption::ReportHtmlSaveInit);
        Ok(Value::Boolean(false))
    }

    /// After the document event, before the OnPostReport of `run` and of its extensions (`end_of_run`). Only a run that writes the dataset of a SaveAs counts, not a
    /// report that a trigger of it runs.
    pub(super) fn save_items_done(&mut self, run: &Run) {
        run.items_done.set(true);
        if let Some(dataset) = self.report.dataset.as_mut().filter(|_| run.dataset) {
            dataset.items_done = true;
        }
    }

    /// The output of a SaveAs that the error `e` left in OnPostReport, of the report or of an extension: the stream holds the
    /// output of the save before the error is answered (assumption `saveas-init-and-post-report-error`: the rows of the Xml, and
    /// that the other formats are not empty). An error
    /// in an earlier trigger or in a column leaves the stream alone. A document the event served went to its subscriber
    /// before OnPostReport ran (`hand_over_document`). `standard`: no Custom layout; `ready`: with a subscriber to
    /// OnDocumentReady the test codeunit names nothing is written, with one it only sees because it is bound the save is
    /// refused where the output would be written (no cell says what BC leaves). Answers whether the output was written:
    /// then the error is answered as those cells
    /// measured it ([`Session::false_or_raise`]). Where the content has no cell, or cannot be written, and for a file, nothing
    /// is written and the error keeps main's answer.
    pub(super) fn save_output_of_post_error(
        &mut self,
        e: &AlError,
        schema: &Schema,
        call: &FailedSave<'_>,
        (target, (standard, ready)): (SaveTarget, (bool, ReadySeen)),
        written: Option<Dataset>,
    ) -> Result<bool, Signal> {
        let Some(dataset) = written.filter(|d| d.items_done) else {
            return Ok(false);
        };
        let measured = standard
            && ready != ReadySeen::Named
            && call.plain_stream
            && measured_output(e, schema, call.format)
            && answered_after_output(e);
        if !measured {
            return Ok(false);
        }
        let output = self
            .dataset_header(schema)
            .and_then(|header| dataset.finish_counted(&header));
        let Ok((bytes, rows, _)) = output else {
            return Ok(false);
        };
        if ready == ReadySeen::BoundOnly {
            return Err(Signal::unsupported(format!(
                "a failed Report.SaveAs of report \"{}\" with a bound subscriber to OnDocumentReady that the test \
                 codeunit does not name (what BC leaves in the stream is not pinned)",
                schema.name()
            )));
        }
        assumptions::assume(Assumption::SaveasInitAndPostReportError);
        self.write_save_output(target, call.output.clone(), schema, &bytes, rows, None)?;
        Ok(true)
    }

    /// The answer the cells measured for an error of a SaveAs: the statement form raises it; with the result used the SaveAs
    /// answers false, the error is the last error and it unwinds no further.
    pub(super) fn false_or_raise(&mut self, e: Box<AlError>, result_used: bool) -> Result<Value, Signal> {
        if !result_used {
            return Err(Signal::Error(e));
        }
        self.clear_trigger_origin();
        self.hold_error(*e)?;
        Ok(Value::Boolean(false))
    }

    pub(super) fn save_trigger_error(
        &mut self,
        e: Box<AlError>,
        schema: &Schema,
        call: FailedSave<'_>,
    ) -> Result<Value, Signal> {
        // The cancel of `MaximumDatasetSize` is answered as the cells measured it (`dataset_limit.rs`).
        if is_cancel(&e.code) {
            return self.false_or_raise(e, call.result_used);
        }
        // Read, not taken: a statement form re-raises the error, and the origin stays for the triggers of an outer report it
        // unwinds through; the Boolean form clears it right after the cover is computed (below).
        let site = self.report.failed_trigger;
        // An error a report column's source left is decided once, whatever the layout: served or refused (`column_source_error.rs`).
        let e = match self.save_column_error(e, schema, &call) {
            ColumnSave::Answer(answer) => return answer,
            ColumnSave::Other(e) => e,
        };
        let cover = self.trigger_error_cover(&e, site, schema, &call);
        // A false answer catches the error: it unwinds no further.
        if call.result_used {
            self.clear_trigger_origin();
        }
        let report = schema.report();
        if al_builtins::json::is_rendering_payload_unreadable(&e) {
            // Whatever the layout, the extensions and the report that raised it (a nested one's statement form passes it on):
            // the statement form raises it (corpus:"LT AB Tests"/RenderSaveAsPdf, RenderSaveAsWord, RenderSaveAsXml); with
            // the answer used SaveAs answers false and holds it (`report-rendering-payload`).
            if !call.result_used {
                // In an Excel or Html save the raise was observed on a local BC only.
                if !matches!(call.format, "Xml" | "Pdf" | "Word") {
                    assumptions::assume(Assumption::ReportRenderingPayload);
                }
                return Err(Signal::Error(e));
            }
            assumptions::assume(Assumption::ReportRenderingPayload);
            self.hold_error(*e)?;
            return Ok(Value::Boolean(false));
        }
        match (report.layout, !report.extensions.is_empty()) {
            // With no layout the error reaches the caller
            // (corpus:"RXT Report Extension Tests"/SaveAsXml_ExtPreReportError_FailsTheSave).
            (ir::ReportLayout::None, _) if !call.result_used => Err(Signal::Error(e)),
            // With the answer used, a report without a layout answers false and raises nothing
            // (corpus:"LT PnB SaveAs Xml"/TriggerError_InPreReport, TriggerError_InPreReport). The error of a DataItemTableView `const(0D)`
            // stays the last error (corpus:"LT CJ Dataset Tests"/ZeroDateView_ConstZeroDate_SaveAsXml: `save err|code` Evaluate), and so does the error of
            // the shape `Cover::Pinned` names. For any other error what the last error holds is not pinned:
            // GetLastErrorText and GetLastErrorCode are refused.
            (ir::ReportLayout::None, false) => {
                if std::mem::take(&mut self.report.zero_date_view_failed) {
                    self.last_error = *e;
                } else if cover == Cover::Pinned {
                    self.hold_error(*e)?;
                } else {
                    self.last_error = al_builtins::native::unpinned_error();
                }
                Ok(Value::Boolean(false))
            }
            // An error of a trigger reaches a SaveAs whose result is not used, also with a layout
            // (corpus:"Test Report CurrReport Lang"/TestReport_SettingCurrReportLanguageToZero_IsRejectedAsInvalid:
            // `asserterror Probe.SaveAs(..)` on a report with an RDLC layout). With the result used SaveAs answers false
            // and leaves the stream alone
            // (corpus:"Test Report SaveAs RecRef Flt"/TestReport_SaveAs_NoRecordRef_LeavesDataItemUnfiltered). That
            // the last error then holds the error is measured by corpus pull request 1579 (the SaveAs_Rdlc_* tests): the
            // shapes of those cells mark the assumption, every other shape keeps this answer unmarked.
            (ir::ReportLayout::Rdlc, false) => {
                if let Cover::Assumed(a) = cover {
                    assumptions::assume(a);
                }
                self.false_or_raise(e, call.result_used)
            }
            _ => match cover {
                Cover::Assumed(a) => {
                    assumptions::assume(a);
                    self.false_or_raise(e, call.result_used)
                }
                _ => unsupported(format!(
                    "an error in a SaveAs of report \"{}\", which has a layout of this kind or an extension \
                     (whether SaveAs raises it or answers false is not pinned): {}",
                    schema.name(),
                    e.message
                )),
            },
        }
    }

    /// Which measurement covers an error that left a SaveAs from the report trigger `site` (`failed_trigger`). Each fact is
    /// read by equality with the cells; anything else is `Cover::Not`. The report's facts come from the save table's owner
    /// (`report_save::report_facts_of`). For Pdf and Word the session's facts (layout selection, stored row, custom layout,
    /// allow-list, company build, the call) come from the fact vector the save table computed before the run. For Xml only
    /// the company build and the allow-list are read: the layout selection, stored row and custom layout facts are not read
    /// and not measured (an Xml save writes no layout).
    ///
    /// Assumed (corpus pull request 1579, reports/layouts-saveas/SaveAsTriggerErrors.al, issue 8486):
    /// - the error and its trigger as the cells pair them (`Mode.Fire` :113-130, called from each trigger): `Error('literal')`
    ///   (E1, E2, E3) in OnPreReport, OnAfterGetRecord or OnPostReport, and the TestField of an empty field in OnPreDataItem;
    ///   the same error raised in the trigger body itself, not through a procedure, is not measured and taken as the same;
    /// - the run wrote no row to the database before the error (`RunWrites::Nothing`; the cells of pull request 2083 also have one Insert and a Commit, `measured_onprereport_error_writes`), and no other report ran during the run;
    /// - the static `Report.SaveAs(Id, '', Format, OutStream)` as Pdf, Word or Xml, as a statement or in the Boolean form
    ///   ("SAE Cells" :377-424), not the company build and not an allow-listed report, and for Pdf and Word with no layout
    ///   selection row and no custom or stored layout;
    /// - the report: not processing-only, one data item, no OnInitReport and no request page trigger (`init_triggers`),
    ///   exactly one layout, in its rendering section and named by DefaultRenderingLayout, and no extension layout.
    ///   Word ("SAE Word Rpt" :132, codeunit 77388 SaveAs_Word_*); RDLC ("SAE Rdlc Rpt", SaveAs_Rdlc_*: that arm keeps
    ///   main's answer and only marks it); Word or RDLC with one report extension that only adds a column ("SAE Word
    ///   Col Ext", "SAE Rdlc Col Ext", codeunit 77395); or, as Xml only, Excel with no extension ("SAE Excel Rpt",
    ///   SaveAs_Excel_*: as Pdf and Word the platform's error comes first, `cells_platform_first`); or, as Xml only, no
    ///   layout of its own and one report extension that only adds a Word layout ("SAE No Layout Rpt",
    ///   SaveAs_NoLayoutExtWord_*).
    ///
    /// Pinned: corpus:"LT PnB SaveAs Xml"/PW_TriggerError_InPreReport_LastError, `Error('literal')` in OnPreReport of "LT PnB
    /// Rep" (errors/PnBObjects.al): no layout and no extension, two top-level data items and one inside the first, the used
    /// `Rep.SaveAs('', Xml, OutStream)` on a variable, no row written. Not read: the pinned report's OnInitReport and request
    /// page, and writes before the report body (the write mark starts at the run); none of them changes what the last
    /// error holds.
    fn trigger_error_cover(
        &self,
        e: &AlError,
        site: Option<(usize, TrigKind)>,
        schema: &Schema,
        call: &FailedSave,
    ) -> Cover {
        // The origin is the report's own trigger, or the OnPreReport of its one report extension
        // (corpus pull request 1747, SaveAsTriggerErrorsReportExt.al at f19b3ef7: "SRX Rdlc Ext" :164-181, "SRX Word Ext"
        // :221-238, "SRX No Layout Ext" :639-656; `Extensions::OneAddingColumnsAndOnPreReport`, read below).
        let Some((origin, kind)) =
            site.filter(|(object, _)| *object == schema.object || schema.report().extensions.as_slice() == [*object])
        else {
            return Cover::Not;
        };
        let from_extension = origin != schema.object;
        // A measured RunRequestPage of another report (`request_page_closed`): the error comes from its handler, the held
        // SetupPrinters error or the trigger that ran it, so it leaves that same trigger; and the cells save a Word report with
        // no extension ("RPT SaveAsReqPage Word Rpt", SaveAsTriggerRequestPage.al:195-234), in the six call forms
        // (`Cell6` :264-279). The SetupPrinters error comes out wrapped (:528-544, :600-616), or the handler's own
        // error comes out (:582-598).
        let page = call.page;
        if page.is_some_and(|p| p.trigger != kind) {
            return Cover::Not;
        }
        let literal = literal_error(e);
        let wrapped =
            page.is_some_and(|p| p.wrapped) && e.code == "TestWrapped" && e.message.starts_with(CLOSING_ERRORS);
        let measured_pair = match kind {
            TrigKind::Pre | TrigKind::Row | TrigKind::PostReport => literal || wrapped,
            TrigKind::PreItem => crate::recmeta::is_empty_field_error(e),
            _ => false,
        };
        // Another report started during the run (a nested report's OnInitReport, OnPostDataItem, a first use of a report
        // variable), or a write other than the cells' (`RunWrites`): not the cells' shape.
        let wrote = self.run_writes(&call.changes);
        if !measured_pair || wrote == RunWrites::Other || !call.plain_stream {
            return Cover::Not;
        }
        let r = save::report_facts_of(&self.engine.program, schema);
        // With an extension that has an OnPreReport of its own, the cells raise in the report's OnPreReport (site 1) or in
        // the extension's (site 5) and nowhere else (SaveAsTriggerErrorsReportExt.al `SRX Mode` :73-83).
        let extension_trigger = r.extensions == Extensions::OneAddingColumnsAndOnPreReport;
        if (from_extension || extension_trigger) && !(extension_trigger && kind == TrigKind::Pre) {
            return Cover::Not;
        }
        if page.is_some() && (r.kind != Kind::Word || r.extensions != Extensions::None) {
            return Cover::Not;
        }
        if wrote == RunWrites::Nothing && self.measured_trigger_error_save(&r, schema, call, (kind, from_extension)) {
            return Cover::Assumed(Assumption::SaveasTriggerErrorReachesCaller);
        }
        if self.measured_onprereport_error_writes(&r, schema, call, (kind, from_extension, literal, wrote)) {
            return Cover::Assumed(Assumption::SaveasOnprereportErrorWrites);
        }
        let report = schema.report();
        let pinned = wrote == RunWrites::Nothing
            && call.by_variable
            && call.format == "Xml"
            && kind == TrigKind::Pre
            && parent_child_and_top(report)
            && report.extensions.is_empty()
            && report.layout == ir::ReportLayout::None
            && report.rendering_layouts.is_empty()
            && report.layout_properties.is_empty()
            && report.extension_layouts.is_empty();
        if pinned { Cover::Pinned } else { Cover::Not }
    }

    /// The session facts of the assumed cells, both entries: for Pdf and Word the fact vector the save table computed
    /// (`variable`: the call may be a fresh report variable's `Rep.SaveAs`), for Xml the company build and the allow-list
    /// ([`Session::plain_session`]).
    fn measured_session(&self, schema: &Schema, call: &FailedSave, variable: bool) -> bool {
        let shape = match call.output {
            SaveOutput::Rendered(plan) if matches!(call.format, "Pdf" | "Word") => {
                let f = plan.facts();
                (f.call == save::Call::StaticPlain || (variable && f.call == save::Call::Other))
                    && f.target == save::Target::Stream
            }
            SaveOutput::Dataset => call.format == "Xml",
            _ => false,
        };
        shape && self.plain_session(schema, call)
    }

    /// The session facts every cell shares, whatever the call: no custom layout, layout selection row or stored layout row,
    /// not the company build, not an allow-listed report. `false` for a save whose output is discarded.
    pub(super) fn plain_session(&self, schema: &Schema, call: &FailedSave) -> bool {
        match call.output {
            SaveOutput::Rendered(plan) => {
                let f = plan.facts();
                !f.custom && !f.company_build && !f.listed && f.selection == Selection::None && f.stored == Stored::None
            }
            SaveOutput::Dataset => !self.company_build && !self.output_is_ignored(schema),
            SaveOutput::Discard => false,
        }
    }

    /// The cells of corpus pull request 2083 (reports/layouts-saveas/SaveAsOnPreReportErrorWrites.al at d0586ab217, codeunit
    /// 74087; assumption `saveas-onprereport-error-writes`): in the report's own OnPreReport, `Error('E1')` (site 1), one Insert
    /// and then `Error('E6')` (site 6), a `Commit()` and then `Error('E7')` (site 7), or one Insert, a `Commit()` and then
    /// `Error('E8')` (site 8), raised through `SOW Mode.Fire` :51-93. Each fact by equality with them:
    /// - the error: a literal Dialog error, from the OnPreReport of the report itself, none of a RunRequestPage (`literal`,
    ///   `kind == Pre`, `!from_extension`, `page` none), no error caught inside the run, and what the run wrote: nothing, or one
    ///   Record Insert with RunTrigger false in the session company (`RunWrites`);
    /// - the transaction (`cells_tx`): with the caller's own Insert pending (`Start` of "SOW Cells" :441-450 and state 3 of "SOW
    ///   Caller Cells") no Commit in the run, in every set and format below (sites 1 and 6), or one AL Commit in the run (sites 7
    ///   and 8, Word and Multi as Pdf, the Boolean and asserterror forms, :2588-2705; site 8 Multi only); with nothing pending (the
    ///   cells' states NoWrite and Committed, which the log cannot tell apart; sites 1 and 6, Word and Multi as Pdf, :2276-2575)
    ///   no Commit in the run, or a guarded Codeunit.Run after a Commit (form 5, any set and format below). A Commit with nothing
    ///   pending is the cells' NoWrite at sites 7 and 8 and their unmeasured Committed state: refused;
    /// - the call: the static `Report.SaveAs(Id, '', Format, OutStream)` as Pdf, Word or Xml (`measured_session`; `SOW Cells`
    ///   :400-458), in any form (Boolean, TryFunction, asserterror, Codeunit.Run after a Commit), except that a Commit in the run
    ///   is measured for the Boolean and asserterror forms only (`call_form`);
    /// - the report (`SOW * Rpt`, :95-372): not processing-only, no OnInitReport or request page trigger, `DefaultRenderingLayout`
    ///   naming the default layout, no layout property, and one of the layout sets Word (one Word layout, one data item; the
    ///   Pdf block starts :467), RDLC (one RDLC; :755), Excel as Xml (one Excel; :1235, as Pdf and Word the platform's error
    ///   comes first), Multi (a Word and an RDLC layout, default Word; :1331), Tri (Word, RDLC and Excel, default RDLC; :1619),
    ///   Multi and Tri with data items `Head` with `Line` inside it and `Tail`, and Ext (a Word layout and one report extension
    ///   that only adds an RDLC and an Excel layout; :1907), with one data item.
    fn measured_onprereport_error_writes(
        &self,
        r: &ReportFacts,
        schema: &Schema,
        call: &FailedSave,
        (kind, from_extension, literal, wrote): (TrigKind, bool, bool, RunWrites),
    ) -> bool {
        let report = schema.report();
        let layouts: Vec<&str> = report.rendering_layouts.iter().map(|l| l.kind.as_str()).collect();
        let own = r.decl == save::Decl::Rendering && report.layout_properties.is_empty();
        let added: Vec<&str> = report.extension_layouts.iter().map(String::as_str).collect();
        let set = match (layouts.as_slice(), r.kind, added.as_slice()) {
            (["word"], Kind::Word, []) if r.data_items == DataItems::One => Some(CellsSet::Word),
            (["rdlc"], Kind::Rdlc, []) if r.data_items == DataItems::One => Some(CellsSet::Rdlc),
            (["excel"], Kind::Excel, []) if r.data_items == DataItems::One && call.format == "Xml" => {
                Some(CellsSet::Excel)
            }
            (["word", "rdlc"], Kind::Word, []) if parent_child_and_top(report) => Some(CellsSet::Multi),
            (["word", "rdlc", "excel"], Kind::Rdlc, []) if parent_child_and_top(report) => Some(CellsSet::Tri),
            (["word"], Kind::Word, ["rdlc", "excel"]) if r.layouts_only_extension && r.data_items == DataItems::One => {
                Some(CellsSet::Ext)
            }
            _ => None,
        };
        // No extension but the one the Ext set has: a second one adds its own layouts and is not measured.
        let extensions = if added.is_empty() {
            r.extensions == Extensions::None
        } else {
            r.layouts_only_extension
        };
        let (Some(set), Some(tx)) = (set, self.cells_tx(&call.changes, wrote)) else {
            return false;
        };
        // The cells with nothing pending and with a Commit in the run exist for Word and Multi as Pdf only.
        let word_or_multi_pdf = matches!(set, CellsSet::Word | CellsSet::Multi) && call.format == "Pdf";
        let transaction = match tx {
            CellsTx::Pending => true,
            CellsTx::Clear => !self.tx.guarded_runs.is_empty() || word_or_multi_pdf,
            CellsTx::PendingCommitted => {
                word_or_multi_pdf
                    && matches!(self.call_form(call), Some(CallForm::Bool | CallForm::Assert))
                    // Site 8 (an Insert, then the Commit) is measured for Multi.
                    && (wrote == RunWrites::Nothing || set == CellsSet::Multi)
            }
        };
        literal
            && kind == TrigKind::Pre
            && !from_extension
            && call.page.is_none()
            && !call.by_variable
            // No error caught inside the run (an Isolated subscriber's, a used TryFunction's): a state the cells do not have.
            && self.caught_errors() == call.changes.caught
            && transaction
            && self.measured_session(schema, call, false)
            && !r.processing_only
            && !r.init_triggers
            && own
            && extensions
    }

    /// The call, session and report facts of the assumed cells (see [`Session::trigger_error_cover`]).
    fn measured_trigger_error_save(
        &self,
        r: &ReportFacts,
        schema: &Schema,
        call: &FailedSave,
        (kind, from_extension): (TrigKind, bool),
    ) -> bool {
        // The variable form `Rep.SaveAs('', Format, OutStream)` on a fresh variable reads as the static form, measured for a
        // report whose extension has an OnPreReport of its own (SaveAsTriggerErrorsReportExt.al at f19b3ef7: the `_Variable_`
        // tests :328-566 and the `_VariableAssigned_Pdf` ones :569-608 of "SRX SaveAs Report Ext Tests"), and for an RDLC or
        // Word report whose extension only adds a column ("SRX Rdlc Col Ext" :703-712, "SRX Word Col Ext" :752-761), with the
        // error in the report's OnPreReport ("SRX Col Ext Tests" :870-942).
        let variable = call.by_variable
            && match r.extensions {
                Extensions::OneAddingColumnsAndOnPreReport => true,
                Extensions::OneAddingColumns => kind == TrigKind::Pre && matches!(r.kind, Kind::Word | Kind::Rdlc),
                _ => false,
            }
            && call.fresh;
        let session = self.measured_session(schema, call, variable);
        let report =
            (!call.by_variable || variable) && !r.processing_only && r.data_items == DataItems::One && !r.init_triggers;
        let one_rendering_layout = r.sole_layout && r.decl == save::Decl::Rendering;
        let shape = match (r.kind, r.extensions) {
            (Kind::Word | Kind::Rdlc, Extensions::None | Extensions::OneAddingColumns) => one_rendering_layout,
            (Kind::Excel, Extensions::None) => one_rendering_layout && call.format == "Xml",
            // No layout of its own; the extension's Word layout is not the default ("SAE No Layout Rpt", SaveAs_NoLayoutExtWord_*:
            // as Pdf and Word ReportNoLayout comes first, `cells_platform_first`).
            (Kind::Other, Extensions::OneAddingWordLayout) => call.format == "Xml",
            // An extension that adds a column and an OnPreReport of its own: RDLC or Word ("SRX Rdlc Rpt", "SRX Word Rpt"),
            // either OnPreReport; with no layout ("SRX No Layout Rpt") only the extension's, as Xml (as Pdf and Word
            // ReportNoLayout comes first).
            (Kind::Word | Kind::Rdlc, Extensions::OneAddingColumnsAndOnPreReport) => one_rendering_layout,
            (Kind::Other, Extensions::OneAddingColumnsAndOnPreReport) => {
                call.format == "Xml" && from_extension && !r.own_layout
            }
            _ => false,
        };
        session && report && shape
    }
}

/// A report with a top-level item that has one item inside it, and a second top-level item (the data items of "SOW Multi Rpt"
/// and "SOW Tri Rpt", `Head` with `Line` and `Tail`, corpus pull request 2083), and the pinned "LT PnB Rep".
fn parent_child_and_top(report: &ir::Report) -> bool {
    matches!(report.items.as_slice(), [a, b, c]
        if a.parent.is_none() && b.parent == Some(0) && c.parent.is_none())
}
