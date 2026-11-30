//! An AL error that leaves the run of a `Report.SaveAs` (moved out of `report_save_core`): whether the SaveAs raises it or
//! answers false, and what the last error holds then. One rule (corpus pull request 1579, issue 8486): SaveAs never swallows
//! the error. The statement form raises it; the Boolean form answers false and holds it as the last error. Each shape it
//! runs for is pinned or under the assumption `saveas-trigger-error-reaches-caller`; [`Session::trigger_error_cover`] is the
//! one place that names them. Every other shape keeps main's answer or main's refusal.

use super::*;
use crate::report_placeholder::SaveOutput;
use crate::report_save::{self as save, DataItems, Extensions, Kind, ReportFacts, Selection, Stored};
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
    /// The database's write mark when the run started ([`Session::start_save_run`]).
    pub changes: WriteMark,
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
        }
    }

    /// With what the save table planned and the write mark at the start of the run.
    pub(super) fn after(self, output: &'a SaveOutput, changes: WriteMark) -> Self {
        FailedSave {
            output,
            changes,
            ..self
        }
    }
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
    /// Called before the run of a SaveAs: no report trigger has failed yet. Returns the write mark, which
    /// [`FailedSave::changes`] carries.
    pub(super) fn start_save_run(&mut self, report: usize, report_by_number: bool) -> WriteMark {
        self.clear_trigger_origin();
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
            page_trigger: None,
        });
        WriteMark {
            reports: expected,
            ..self.save_write_mark()
        }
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

    /// The request page part of a `RunRequestPage` (`reports.rs` `report_request_only`): a `[ReportHandler]` may answer it
    /// (`report_handler_answers`, only without seed parameters). Otherwise, in the one measured shape
    /// (`measured_request_page`), the trigger that runs it waits for the page to close (`request_page_closed`).
    pub(crate) fn request_page_only_starts(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        seed: Option<&str>,
    ) -> Result<bool, Signal> {
        let answered = seed.is_none() && self.report_handler_answers(inst, schema)?;
        let pending = if answered {
            None
        } else {
            self.measured_request_page(inst, schema, seed)
        };
        if let Some(run) = self.report.save_run.as_mut() {
            run.pending = pending;
        }
        Ok(answered)
    }

    /// How the page of a `RunRequestPage` closed (`reports.rs` `report_request_only`), handed on unchanged. In the measured
    /// shape, a page that its request page handler closed with OK or left with an error (the handler's: the page runs no
    /// trigger of its own) is the RunRequestPage the cells measure: its count is taken back, and the trigger that ran it
    /// is the one the error may leave (`trigger_error_cover`). A Cancel, or another report started meanwhile, is not.
    pub(crate) fn request_page_closed(
        &mut self,
        closed: Result<(RequestClosed, Option<String>), Signal>,
    ) -> Result<(RequestClosed, Option<String>), Signal> {
        let started = self.report.reports_started;
        if let Some(run) = self.report.save_run.as_mut()
            && let Some(kind) = run.pending.take()
            && run.expected + 1 == started
            && matches!(closed, Ok((RequestClosed::Ok, _)) | Err(Signal::Error(_)))
        {
            run.page_trigger = Some(kind);
            self.report.reports_started -= 1;
        }
        closed
    }

    /// Notes that a report method ran on the instance it was called on, or for a `CurrReport` call on the running one
    /// (`reports/excel_sheets.rs` `report_call`): that instance no longer had only procedure calls since it was made.
    /// Whether a report method ran on `inst` since it was made (`report_methods_ran`).
    pub(crate) fn report_method_ran_on(&self, inst: &Inst) -> bool {
        self.report
            .report_methods_ran
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
    }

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

    /// The trigger of the SaveAs report that runs this RunRequestPage, when the call is the shape corpus pull request 1687
    /// measures (reports/layouts-saveas/SaveAsTriggerRequestPage.al, codeunit 77423 SaveAsReqPage_OnPreReport_HandlerError,
    /// _OnPreReport_TriggerError, _OnPostReport_HandlerError, _OnPostReport_TriggerError): during a SaveAs run in which no
    /// other report started, from the SaveAs report's own OnPreReport or OnPostReport, with no parameters, the first
    /// RunRequestPage of the run, on a variable of another report ("RPT SaveAsReqPage Other Rpt" :64-98) that was cleared
    /// and then had only procedure calls (`UseOtherEarlier` :46-50): its instance is initialized, and no report method ran
    /// on it since it was made (`note_report_method`). The static form and a variable used first here start their
    /// report's first use, which the count check sees. The other report as the cells have it: processing-only, no
    /// SaveValues, no RequestFilterFields, no extension, and a request page bound to a `[RequestPageHandler]` with no
    /// SourceTable, no trigger of its own, no control trigger and no extension. Then the error may only come from that
    /// handler or from that trigger (`trigger_error_cover`).
    fn measured_request_page(&self, inst: &Inst, schema: &Schema, seed: Option<&str>) -> Option<TrigKind> {
        let run = self.report.save_run?;
        let (_, kind) = self.report.report_trigger?;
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
        let methods_ran = self
            .report
            .report_methods_ran
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)));
        let measured = seed.is_none()
            && run.page_trigger.is_none()
            // This call's own count (`request_page_call_starts`) and no other since the run's own report body.
            && run.expected + 1 == self.report.reports_started
            && schema.object != run.report
            && matches!(kind, TrigKind::Pre | TrigKind::PostReport)
            && inst.borrow().initialized
            && !methods_ran
            && report.processing_only
            && !save_values
            && report.items.iter().all(|i| i.request_filter_fields.is_none())
            && report.extensions.is_empty()
            && o.rec_slot.is_none()
            && page_plain
            && self.has_page_handler(UiKind::RequestPage, schema.object as u32);
        measured.then_some(kind)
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
        // The origin is the report's own trigger, or the OnPreReport of its one report extension
        // (corpus pull request 1747, SaveAsTriggerErrorsReportExt.al at 04b9e4df: "SRX Rdlc Ext" :151-168, "SRX Word Ext"
        // :208-225, "SRX No Layout Ext" :626-643; `Extensions::OneAddingColumnsAndOnPreReport`, read below).
        let Some((origin, kind)) =
            site.filter(|(object, _)| *object == schema.object || schema.report().extensions.as_slice() == [*object])
        else {
            return Cover::Not;
        };
        let from_extension = origin != schema.object;
        // A measured RunRequestPage of another report's variable (`request_page_closed`): the error comes from its handler or
        // from the trigger that ran it, so it leaves that same trigger; and the cells save in the Boolean form, as Pdf or
        // Word, a Word report with no extension (SaveAsTriggerRequestPage.al `BooleanForm` :153-167, "RPT SaveAsReqPage
        // Word Rpt" :100).
        let page_trigger = self.report.save_run.and_then(|r| r.page_trigger);
        if page_trigger
            .is_some_and(|page_kind| page_kind != kind || !call.result_used || !matches!(call.format, "Pdf" | "Word"))
        {
            return Cover::Not;
        }
        let literal = e.code == "Dialog" && e.exception == ExceptionKind::Dialog;
        let measured_pair = match kind {
            TrigKind::Pre | TrigKind::Row | TrigKind::PostReport => literal,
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
        // With an extension that has an OnPreReport of its own, the cells raise in the report's OnPreReport (site 1) or in
        // the extension's (site 5) and nowhere else (SaveAsTriggerErrorsReportExt.al `SRX Mode` :60-70).
        let extension_trigger = r.extensions == Extensions::OneAddingColumnsAndOnPreReport;
        if (from_extension || extension_trigger) && !(extension_trigger && kind == TrigKind::Pre) {
            return Cover::Not;
        }
        if page_trigger.is_some() && (r.kind != Kind::Word || r.extensions != Extensions::None) {
            return Cover::Not;
        }
        if self.measured_trigger_error_save(&r, schema, call, (kind, from_extension)) {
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
    fn measured_trigger_error_save(
        &self,
        r: &ReportFacts,
        schema: &Schema,
        call: &FailedSave,
        (kind, from_extension): (TrigKind, bool),
    ) -> bool {
        // The variable form `Rep.SaveAs('', Format, OutStream)` on a fresh variable reads as the static form, measured for a
        // report whose extension has an OnPreReport of its own (SaveAsTriggerErrorsReportExt.al at 04b9e4df: the `_Variable_`
        // tests :315-553 and the `_VariableAssigned_Pdf` ones :556-595 of "SRX SaveAs Report Ext Tests"), and for an RDLC or
        // Word report whose extension only adds a column ("SRX Rdlc Col Ext" :690-699, "SRX Word Col Ext" :739-748), with the
        // error in the report's OnPreReport ("SRX Col Ext Tests" :857-929).
        let variable = call.by_variable
            && match r.extensions {
                Extensions::OneAddingColumnsAndOnPreReport => true,
                Extensions::OneAddingColumns => kind == TrigKind::Pre && matches!(r.kind, Kind::Word | Kind::Rdlc),
                _ => false,
            }
            && self.report.save_run.is_some_and(|run| run.fresh);
        let session = match call.output {
            SaveOutput::Rendered(plan) if matches!(call.format, "Pdf" | "Word") => {
                let f = plan.facts();
                (f.call == save::Call::StaticPlain || (variable && f.call == save::Call::Other))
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
