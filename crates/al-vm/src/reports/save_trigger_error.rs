//! An AL error that leaves the run of a `Report.SaveAs` (moved out of `report_save_core`): whether the SaveAs raises it or
//! answers false, and what the last error holds then. One rule (corpus pull request 1579, issue 8486): SaveAs never swallows
//! the error. The statement form raises it; the Boolean form answers false and holds it as the last error. Each shape it
//! runs for is pinned or under the assumption `saveas-trigger-error-reaches-caller`; [`Session::trigger_error_cover`] is the
//! one place that names them. Every other shape keeps main's answer or main's refusal.

use super::run_request_page::{PageCall, PageForm};
use super::*;
use crate::pages::relation_lookup_close::{CLOSING_ERRORS, closing_error};
use crate::report_placeholder::SaveOutput;
use crate::report_save::{self as save, DataItems, Extensions, Kind, ReportFacts, Selection, Stored};
use crate::state::MeasuredPage;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::{AlError, ExceptionKind};

/// The SaveAs an error left.
pub(super) struct FailedSave<'a> {
    pub format: &'a str,
    /// `Rep.SaveAs(..)` on a report variable, not the static `Report.SaveAs(Id, ..)`.
    pub by_variable: bool,
    /// The target is a stream, the parameters string is empty and no RecordRef is given.
    pub plain_stream: bool,
    pub result_used: bool,
    /// What the save table planned before the run (`static_or_variable_save`): for Pdf and Word its fact vector.
    pub output: &'a SaveOutput,
    /// The database's write mark when the run started ([`Session::save_run`]).
    pub changes: WriteMark,
    /// The measured RunRequestPage the run made, if any (`request_page_closed`).
    pub page: Option<MeasuredPage>,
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
            plain_stream: matches!(target, SaveTarget::Stream(_)) && parameters.is_empty() && record_ref.is_none(),
            result_used,
            output: &SaveOutput::Dataset,
            changes: WriteMark::default(),
            page: None,
        }
    }

    /// With what the save table planned and what the run left ([`Session::save_run`]).
    pub(super) fn after(self, output: &'a SaveOutput, end: SaveRunEnd) -> Self {
        FailedSave {
            output,
            changes: end.changes,
            page: end.page,
            ..self
        }
    }
}

/// What a SaveAs run left for the gate: the write mark at its start and the measured RunRequestPage it made.
pub(super) struct SaveRunEnd {
    changes: WriteMark,
    page: Option<MeasuredPage>,
}

/// What a run may change and still be the cells' shape: the write counts of the stores a run can write (the company's
/// store and the store of each CRM table connection, `records.rs` `store_of`; temporary records live in neither and do not
/// count). `MemStore::writes`, not the change counter: a snapshot put back (a failed Isolated subscriber) restores the change
/// counter but not the write count, so a write rolled back still counts. And the count of reports started (`ReportState::reports_started`): the run of the SaveAs itself, and no other.
#[derive(Default, PartialEq)]
pub(super) struct WriteMark {
    store: u64,
    crm: Vec<(String, u64)>,
    reports: u64,
}

/// What measures the error of a SaveAs.
#[derive(PartialEq)]
enum Cover {
    /// text/PnBReportSaveAs.al:698 PW_TriggerError_InPreReport_LastError.
    Pinned,
    /// The cells of corpus pull request 1579 (`saveas-trigger-error-reaches-caller`).
    Assumed,
    Not,
}

impl Session {
    /// The run of a SaveAs (`reports.rs` `report_save_core`), its report body in its transaction world (`enters`). Before it
    /// no report trigger has failed yet, and the run is the one the RunRequestPage gate reads (`ReportState::save_run`) until
    /// it ends; then it is cleared, and what it left is returned with the run's result for [`FailedSave::after`].
    pub(super) fn save_run<T>(
        &mut self,
        report: usize,
        enters: bool,
        body: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> (SaveRunEnd, Result<T, Signal>) {
        self.clear_trigger_origin();
        // The report body the SaveAs is about to start counts one.
        let expected = self.report.reports_started + 1;
        self.report.save_run = Some(crate::state::SaveRun {
            report,
            expected,
            pending: None,
            page: None,
        });
        let changes = WriteMark {
            reports: expected,
            ..self.save_write_mark()
        };
        let ran = self.report_in_world(enters, body);
        let page = self.report.save_run.take().and_then(|r| r.page);
        (SaveRunEnd { changes, page }, ran)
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
        // A held SetupPrinters error with a [ReportHandler]: not measured, it comes out as it is.
        if answered && let Some(e) = &call.printers_error {
            return Err(Signal::Error(e.clone()));
        }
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
    /// wrapped as an error of the page's close, after the handler ran (corpus pull request 1687,
    /// reports/layouts-saveas/SaveAsTriggerRequestPage.al:536-556 SaveAsReqPage_StaticTopLevel_SetupPrintersError, outside
    /// any report: `TestWrapped/One or more errors occurred while closing the page.\\P1`, handler calls 1; :517-531
    /// SaveAsReqPage_OnPreReport_StaticSetupPrintersError_SixCallForms, from a SaveAs report's OnPreReport). Measured only
    /// when the handler closes the page with OK, the page and its report are the cells' (`request_page_facts`), and the call
    /// is outside any report (`outside_reports`) or the measured one of a SaveAs run. In every other shape the error comes
    /// out as it is, the answer the runtime gave before the cells (not measured: a handler error, a Cancel).
    ///
    /// In a measured shape of a SaveAs run, the call is the RunRequestPage the cells measure: the page closed with OK or
    /// with an error (its handler's, as the page runs no trigger of its own; or the held SetupPrinters error), and for the
    /// static form only with an error (an error of the trigger after it returned is not measured), and no other report
    /// started meanwhile. Its count is taken back, and the trigger that ran it is the one the error may leave
    /// (`trigger_error_cover`). A Cancel is not measured.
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
            let measured = matches!(closed, Ok((RequestClosed::Ok, _)))
                && (pending.is_some() || self.outside_reports())
                && self.request_page_facts(inst, schema);
            if !measured {
                return Err(Signal::Error(e));
            }
            assumptions::assume(Assumption::SaveasTriggerErrorReachesCaller);
            closed = Err(closing_error(&e.message));
            wrapped = true;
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
    /// measures (reports/layouts-saveas/SaveAsTriggerRequestPage.al at 5d0774d3, codeunit 77423): during a SaveAs run
    /// (`save_run`) in which no other report started, with no parameters, the first RunRequestPage of the run, of another
    /// report whose page and report are the cells' (`request_page_facts`), either
    /// - on a report variable, from the SaveAs report's own OnPreReport or OnPostReport (:321-367 the Boolean form as Pdf and
    ///   Word; :389-495 the _SixCallForms tests, Pdf, Word and Xml, each as the statement form inside Codeunit.Run and as the
    ///   Boolean form): the variable was cleared and then had only procedure calls (`UseOtherEarlier` :127-131); or
    /// - as the static `Report.RunRequestPage(Id)` with no SubstituteReport swap, from the SaveAs report's own OnPreReport
    ///   (:497-531 SaveAsReqPage_OnPreReport_StaticHandlerError_SixCallForms and _StaticSetupPrintersError_SixCallForms):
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
    /// (`report_run_request_page`, before OnInitReport and the page): only when the call has no parameters and no swap
    /// (`plain`), the report has no OnInitReport, its report and page are the cells' (`report_page_facts`), and the call is
    /// outside any report or in an OnPreReport during a SaveAs run (`request_page_closed` decides the rest). Otherwise the error comes out at once,
    /// before the page opens, as the runtime did before the cells. A held error runs the handler also when the handler then
    /// raises or cancels; the error that comes out then is the unwrapped one the runtime gave before.
    pub(super) fn printers_error_held(
        &self,
        e: Box<AlError>,
        plain: bool,
        schema: &Schema,
    ) -> Result<Box<AlError>, Signal> {
        let held = plain
            && schema.report().on_init.is_none()
            && self.report_page_facts(schema)
            && (self.outside_reports() || self.in_save_run_pre_report());
        if !held {
            return Err(Signal::Error(e));
        }
        // That the page opens and its handler runs is what the cells measure (handler calls 1 and 6, :528 and :553),
        // whatever the handler then does.
        assumptions::assume(Assumption::SaveasTriggerErrorReachesCaller);
        Ok(e)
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

    /// The facts of the other report and its instance that the cells have ("RPT SaveAsReqPage Other Rpt" :151-185): the
    /// instance is initialized and no report method ran on it since it was made (`note_report_method`), and the report and
    /// its page are the cells' (`report_page_facts`).
    fn request_page_facts(&self, inst: &Inst, schema: &Schema) -> bool {
        let methods_ran = self
            .report
            .report_methods_ran
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)));
        inst.borrow().initialized && !methods_ran && self.report_page_facts(schema)
    }

    /// The other report as the cells have it: processing-only, with no SaveValues, no RequestFilterFields and no extension;
    /// its request page has no SourceTable, no trigger of its own, no control trigger and no extension, and a
    /// `[RequestPageHandler]` is bound to it.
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
    }

    fn save_write_mark(&self) -> WriteMark {
        let mut crm: Vec<(String, u64)> = self
            .crm_stores
            .iter()
            .map(|(name, s)| (name.clone(), s.store.writes()))
            .collect();
        crm.sort();
        WriteMark {
            store: self.store.writes(),
            crm,
            reports: self.report.reports_started,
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

    pub(super) fn save_trigger_error(
        &mut self,
        e: Box<AlError>,
        schema: &Schema,
        call: FailedSave<'_>,
    ) -> Result<Value, Signal> {
        // Read, not taken: a statement form re-raises the error, and the origin stays for the triggers of an outer report it
        // unwinds through; the Boolean form clears it right after the cover is computed (below).
        let site = self.report.failed_trigger;
        let cover = self.trigger_error_cover(&e, site, schema, &call);
        // A false answer catches the error: it unwinds no further.
        if call.result_used {
            self.clear_trigger_origin();
        }
        let report = schema.report();
        match (report.layout, !report.extensions.is_empty()) {
            // With no layout the error reaches the caller
            // (reportextension/TestReportExtensionTriggers.al:SaveAsXml_ExtPreReportError_FailsTheSave).
            (ir::ReportLayout::None, _) if !call.result_used => Err(Signal::Error(e)),
            // With the answer used, a report without a layout answers false and raises nothing
            // (text/PnBReportSaveAs.al:412-413, TriggerError_InPreReport). The error of a DataItemTableView `const(0D)`
            // stays the last error (streams/CjDataset.al:190-211: `save err|code` Evaluate), and so does the error of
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
            // (streams/TestReportCurrReportLanguage.al:TestReport_SettingCurrReportLanguageToZero_IsRejectedAsInvalid:
            // `asserterror Probe.SaveAs(..)` on a report with an RDLC layout). With the result used SaveAs answers false
            // and leaves the stream alone
            // (streams/TestReportSaveAsRecordRefFilter.al:TestReport_SaveAs_NoRecordRef_LeavesDataItemUnfiltered). That
            // the last error then holds the error is measured by corpus pull request 1579 (the SaveAs_Rdlc_* tests): the
            // shapes of those cells mark the assumption, every other shape keeps this answer unmarked.
            (ir::ReportLayout::Rdlc, false) => {
                if cover == Cover::Assumed {
                    assumptions::assume(Assumption::SaveasTriggerErrorReachesCaller);
                }
                if !call.result_used {
                    return Err(Signal::Error(e));
                }
                self.hold_error(*e)?;
                Ok(Value::Boolean(false))
            }
            _ if cover == Cover::Assumed => {
                assumptions::assume(Assumption::SaveasTriggerErrorReachesCaller);
                if !call.result_used {
                    return Err(Signal::Error(e));
                }
                self.hold_error(*e)?;
                Ok(Value::Boolean(false))
            }
            _ => unsupported(format!(
                "an error in a SaveAs of report \"{}\", which has a layout of this kind or an extension \
                 (whether SaveAs raises it or answers false is not pinned): {}",
                schema.name(),
                e.message
            )),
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
    /// - the run wrote no row to the database before the error, and no other report ran during the run;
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
    /// Pinned: text/PnBReportSaveAs.al:698 PW_TriggerError_InPreReport_LastError, `Error('literal')` in OnPreReport of "LT PnB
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
        let Some((_, kind)) = site.filter(|(object, _)| *object == schema.object) else {
            return Cover::Not;
        };
        // A measured RunRequestPage of another report (`request_page_closed`): the error comes from its handler, the held
        // SetupPrinters error or the trigger that ran it, so it leaves that same trigger; and the cells save a Word report with
        // no extension ("RPT SaveAsReqPage Word Rpt", SaveAsTriggerRequestPage.al:187-226), in the six call forms
        // (`Cell6` :256-270). The SetupPrinters error comes out wrapped (:517-531).
        let page = call.page;
        if page.is_some_and(|p| p.trigger != kind) {
            return Cover::Not;
        }
        let literal = e.code == "Dialog" && e.exception == ExceptionKind::Dialog;
        let wrapped =
            page.is_some_and(|p| p.wrapped) && e.code == "TestWrapped" && e.message.starts_with(CLOSING_ERRORS);
        let measured_pair = match kind {
            TrigKind::Pre | TrigKind::Row | TrigKind::PostReport => literal || wrapped,
            TrigKind::PreItem => crate::recmeta::is_empty_field_error(e),
            _ => false,
        };
        // A row written, or another report started during the run (a nested report's OnInitReport, OnPostDataItem, a first
        // use of a report variable): not the cells' shape.
        let changed = self.save_write_mark() != call.changes;
        if !measured_pair || changed || !call.plain_stream {
            return Cover::Not;
        }
        let r = save::report_facts_of(&self.engine.program, schema);
        if page.is_some() && (r.kind != Kind::Word || r.extensions != Extensions::None) {
            return Cover::Not;
        }
        if self.measured_trigger_error_save(&r, schema, call) {
            return Cover::Assumed;
        }
        let report = schema.report();
        let pin_items = matches!(report.items.as_slice(), [a, b, c]
            if a.parent.is_none() && b.parent == Some(0) && c.parent.is_none());
        let pinned = call.by_variable
            && call.format == "Xml"
            && kind == TrigKind::Pre
            && pin_items
            && report.extensions.is_empty()
            && report.layout == ir::ReportLayout::None
            && report.rendering_layouts.is_empty()
            && report.layout_properties.is_empty()
            && report.extension_layouts.is_empty();
        if pinned { Cover::Pinned } else { Cover::Not }
    }

    /// The call, session and report facts of the assumed cells (see [`Session::trigger_error_cover`]).
    fn measured_trigger_error_save(&self, r: &ReportFacts, schema: &Schema, call: &FailedSave) -> bool {
        let session = match call.output {
            SaveOutput::Rendered(plan) if matches!(call.format, "Pdf" | "Word") => {
                let f = plan.facts();
                f.call == save::Call::StaticPlain
                    && f.target == save::Target::Stream
                    && !f.custom
                    && !f.company_build
                    && !f.listed
                    && f.selection == Selection::None
                    && f.stored == Stored::None
            }
            SaveOutput::Dataset if call.format == "Xml" => !self.company_build && !self.output_is_ignored(schema),
            _ => false,
        };
        let report = !call.by_variable && !r.processing_only && r.data_items == DataItems::One && !r.init_triggers;
        let one_rendering_layout = r.sole_layout && r.decl == save::Decl::Rendering;
        let shape = match (r.kind, r.extensions) {
            (Kind::Word | Kind::Rdlc, Extensions::None | Extensions::OneAddingColumns) => one_rendering_layout,
            (Kind::Excel, Extensions::None) => one_rendering_layout && call.format == "Xml",
            // No layout of its own; the extension's Word layout is not the default ("SAE No Layout Rpt", SaveAs_NoLayoutExtWord_*:
            // as Pdf and Word ReportNoLayout comes first, `cells_platform_first`).
            (Kind::Other, Extensions::OneAddingWordLayout) => call.format == "Xml",
            _ => false,
        };
        session && report && shape
    }
}
