//! The events of a run after GetPaperTrayForReport: which of them a run raises and where
//! (corpus-pr3196:"Test PNT Forward"/All_D_run_1, assumption `report-run-without-output`):
//! - before OnPreReport: ApplicationReportMergeStrategy, SetupPrinters, GetFilename;
//! - after the data items of a run with a dataset row, before OnPostReport: OnDocumentReady, OnDocumentDownload.
//!
//! An event is served while the test sees a listener and what BC passes to each listener is measured ([`Session::serves`]).
//! For every other one the checks of `run_events` and `report_save::events` answer.

use super::run_events::{DOWNLOAD, FILE_NAME, RunEvent, SETUP};
use crate::report_save::Since;
use crate::reports::{Run, Schema};
use crate::{Session, Signal, Value};
use al_builtins::builtin_id::ids;
use al_builtins::stream::{Encoding, InState};
use al_builtins::value::LibraryValue;
use al_ir::BuiltinId;
use std::cell::RefCell;
use std::rc::Rc;

/// An instance of a report object.
type Inst = Rc<RefCell<crate::Instance>>;

/// The record a run was handed, for GetFilename's `ReportRecordRef`.
#[derive(Default, Clone)]
pub(crate) enum RunRecord {
    #[default]
    NotGiven,
    /// A measured record run: the RecordRef on Rec as it was at the call.
    Given(Value),
    /// Any other run with a record: a listener that takes parameters is not called.
    Unmeasured,
}

const STRATEGY: RunEvent = RunEvent {
    platform: "applicationreportmergestrategy",
    forward: "",
};
const READY: RunEvent = RunEvent {
    platform: "ondocumentready",
    forward: "onafterdocumentready",
};

/// The events [`Session::served_later`] answers for.
const LATER: &[RunEvent] = &[STRATEGY, SETUP, FILE_NAME, READY, DOWNLOAD];

/// Over once GetFilename was raised: who is bound then is not called for them
/// (corpus-pr3196:"Test PNT Forward"/fileOF_pAll, corpus-pr3196:"Test PNT Forward"/fileOF_fAll).
pub(super) const BEFORE_PRE_REPORT: &[&str] = &[STRATEGY.platform, SETUP.platform, SETUP.forward];

fn library(kind: &str, value: LibraryValue) -> Value {
    Value::Library(kind.into(), Rc::new(RefCell::new(value)))
}

impl Session {
    /// Whether an active subscriber that `counts`, other than ReportManagement's own, listens to `event` or its forward.
    fn run_event_heard(&self, event: &RunEvent, counts: &dyn Fn(&crate::events::Unraised) -> bool) -> bool {
        let now = self.bound_at();
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let own = self.report_management_object();
        [
            (reporting.as_str(), event.platform, own),
            ("reportmanagement", event.forward, None),
        ]
        .into_iter()
        .any(|(publisher, name, but)| {
            (self.engine.events)
                .unraised_subscriber(publisher, Some(name), but, &|u| {
                    self.unraised_active(u, now) && counts(u)
                })
                .is_some()
        })
    }

    /// Whether the test sees a listener to `event`, each one has code, and no listener takes a parameter BC's value of which
    /// is not measured for the run.
    fn serves(&self, event: &RunEvent, run: &Run, schema: &Schema) -> bool {
        let objects = &self.engine.program.objects;
        let missing = |object: usize, name| !self.engine.events.missing_at(object, name).is_empty();
        self.run_event_heard(event, &|u| self.unraised_seen(u))
            && (self.arguments_measured(event, run, schema)
                || !self.run_event_heard(event, &|u| objects[u.object].routines[u.routine].params != 0))
            && !missing(crate::events::REPORTING_TRIGGERS, event.platform)
            && !self
                .report_management_object()
                .is_some_and(|own| missing(own, event.forward))
    }

    /// Whether the arguments of `event` are measured: the empty dictionary of SetupPrinters, and those of GetFilename where
    /// [`Self::file_name_texts`] answers and the run's record is known.
    fn arguments_measured(&self, event: &RunEvent, run: &Run, schema: &Schema) -> bool {
        event.platform == SETUP.platform
            || event.platform == FILE_NAME.platform
                && !matches!(run.facts.record, RunRecord::Unmeasured)
                && self.file_name_texts(schema).is_some()
    }

    /// GetFilename's `Caption` and `FileName`; `None` where not measured. The Caption is the report's `Caption`, else the
    /// entry of `CaptionML` for the session language, else its ENU entry, else the object name
    /// (corpus-pr3196:"Test PNT Forward"/Name_Cap_R, corpus-pr3196:"Test PNT Forward"/Name_ML2_R_deu,
    /// corpus-pr3196:"Test PNT Forward"/Name_CapNone_R). The FileName is the Caption with `/` as `_` and the text from its
    /// last dot on replaced by `.pdf`, empty for an empty Caption (corpus-pr3196:"Test PNT Forward"/Name_Slash_R,
    /// corpus-pr3196:"Test PNT Forward"/Name_Dot_R, corpus-pr3196:"Test PNT Forward"/Name_CapBad_R). Not measured: a
    /// translation file's caption, CaptionML under a language the report set, another language than 1033 and 1031, over
    /// 250 characters, a backslash after the last dot.
    fn file_name_texts(&self, schema: &Schema) -> Option<(String, String)> {
        let o = &self.engine.program.objects[schema.object()];
        let prop = |name: &str| {
            (o.properties.iter())
                .find(|(k, _)| k.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.as_str())
        };
        let language = || match al_builtins::format::FormatCtx::language(self) {
            1033 => Some("ENU"),
            1031 => Some("DEU"),
            _ => None,
        };
        let caption = match (prop("Caption"), prop("CaptionML")) {
            (None, None) => o.name.clone(),
            (Some(written), None) => {
                language()?;
                let text = crate::recmeta::string_literal(written)?;
                self.caption_untranslated(o, &text).then_some(text)?
            }
            (None, Some(ml)) if self.report.curr_report_language.is_none() => {
                let entry = |code| crate::platform::objects::ml_entry(ml, code).ok();
                entry(language()?)?.or(entry("ENU")?)?
            }
            _ => return None,
        };
        if caption.chars().count() > 250 {
            return None;
        }
        if caption.is_empty() {
            return Some((caption, String::new()));
        }
        let flat = caption.replace('/', "_");
        let stem = match flat.rfind('.') {
            Some(dot) if flat[dot..].contains('\\') => return None,
            Some(dot) => &flat[..dot],
            None => &flat,
        };
        let file = format!("{stem}.pdf");
        Some((caption, file))
    }

    /// Whether no translation file gives the `Caption` `source` of `o` another text.
    fn caption_untranslated(&self, o: &al_ir::Object, source: &str) -> bool {
        let Some(unit) = crate::caption_in_force::object_caption_unit(o) else {
            return false;
        };
        let app = o.app as usize;
        al_builtins::assumptions::with_marks_apart(|| {
            matches!(self.app_translation(app, &unit, &|| o.name.clone()), Ok(None))
                && self.enu_unit(app, &unit, source).is_none_or(|text| text == source)
        })
        .0
    }

    /// Takes `view`, the record of the static `Report.Run` or `RunModal` `id`, as `report_set_view` does, and keeps what
    /// GetFilename gets of it. Measured: `Report.Run(id, false, false, Rec)` of a report with one data item, over Rec's
    /// table, that nothing filtered before, Rec with filters only (corpus-pr3196:"Test PNT Forward"/View_Rec_0,
    /// corpus-pr3196:"Test PNT Forward"/View_RecOpen_1, corpus-pr3196:"Test PNT Forward"/View_RecNone_1).
    pub(crate) fn report_set_run_view(
        &mut self,
        id: BuiltinId,
        args: &[Value],
        inst: &Inst,
        schema: &Schema,
        view: &Value,
    ) -> Result<(), Signal> {
        let record = match view {
            Value::Record(rec) if self.is_measured_run_record(id, args, inst, schema, rec)? => {
                RunRecord::Given(crate::refs::record_ref_value(rec))
            }
            _ => RunRecord::Unmeasured,
        };
        self.report_set_view(inst, schema, Some(view))?;
        self.report.run_record = Some((Rc::downgrade(inst), record));
        Ok(())
    }

    fn is_measured_run_record(
        &self,
        id: BuiltinId,
        args: &[Value],
        inst: &Inst,
        schema: &Schema,
        rec: &crate::records::Rec,
    ) -> Result<bool, Signal> {
        let report = schema.report();
        let hidden = matches!(args, [_, Value::Boolean(false), Value::Boolean(false), _]);
        let [item] = report.items.as_slice() else {
            return Ok(false);
        };
        let plain = {
            let r = rec.borrow();
            item.table == Some(r.table as usize)
                && !r.temporary
                && !r.change_company_called
                && !r.marked_only
                && r.marks.is_empty()
                && r.ascending
                && r.field_descending == 0
                && r.key == 0
                && r.adhoc.is_none()
                && r.filter_group == 0
                && r.filters.iter().all(|f| f.group == 0)
        };
        if !(id == ids::REPORT_RUN_3 && hidden && plain && report.extensions.is_empty()) {
            return Ok(false);
        }
        let target = self.base_item_record(inst, item)?;
        Ok(!(self.report.set_view_filters.iter())
            .any(|(record, _)| record.upgrade().is_some_and(|r| Rc::ptr_eq(&r, &target))))
    }

    /// The record of a run that shows no `Report.Run` record of its own: an `Execute` with a RecordRef.
    pub(crate) fn note_unmeasured_run_record(&mut self, inst: &Inst) {
        self.report.run_record = Some((Rc::downgrade(inst), RunRecord::Unmeasured));
    }

    /// The record of the run of `inst` that starts now.
    pub(crate) fn take_run_record(&mut self, inst: &Inst) -> RunRecord {
        match self.report.run_record.take() {
            Some((of, record)) if of.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)) => record,
            _ => RunRecord::NotGiven,
        }
    }

    /// Whether the run raises SetupPrinters: BC does not in an Execute of a Word layout
    /// (corpus-pr3196:"Test PNT Forward"/All_W_exec_1).
    fn sets_up_printers(run: &Run, schema: &Schema) -> bool {
        !(run.facts.executed && schema.report().default_layout_kind == "word")
    }

    /// Whether a listener to GetFilename is there that the run does not call.
    pub(super) fn leaves_out_file_name(&self, run: &Run, schema: &Schema) -> bool {
        self.run_event_heard(&FILE_NAME, &|u| self.unraised_seen(u)) && !self.serves(&FILE_NAME, run, schema)
    }

    /// The names, platform event and forward, of the later events the run raises with the bindings as they are. None once a
    /// trigger of the report changed the bindings or the layout state of `since`.
    pub(crate) fn served_later(&self, run: &Run, schema: &Schema, since: Since) -> Result<Vec<&'static str>, Signal> {
        if self.bound_at() != since.at {
            return Ok(Vec::new());
        }
        // No listener is called for an event BC does not raise in the run, so it refuses nothing.
        let none = |e: &RunEvent| e.platform == SETUP.platform && !Self::sets_up_printers(run, schema);
        let served: Vec<&RunEvent> = LATER
            .iter()
            .filter(|e| none(e) || self.serves(e, run, schema))
            .collect();
        if served.is_empty() || !self.printer_events_measured(run, schema)? {
            return Ok(Vec::new());
        }
        Ok(served.into_iter().flat_map(|e| [e.platform, e.forward]).collect())
    }

    /// Who listens to a later event that the run serves only because of this module.
    pub(super) fn later_event_seen(&self, run: &Run, schema: &Schema, since: Since) -> Result<Option<String>, Signal> {
        for event in LATER {
            // `report_save::document_ready` serves the forward of this one by its own rule.
            if event.platform == READY.platform && self.run_document_is_seen(run, schema, since.at) {
                continue;
            }
            // Nothing refuses a run for a GetFilename listener alone, so one the run does not call leaves it as it was.
            if event.platform == FILE_NAME.platform && !self.serves(event, run, schema) {
                continue;
            }
            if let Some(who) = self.run_event_seen(schema, event, since)? {
                return Ok(Some(who));
            }
        }
        Ok(None)
    }

    /// The later events before OnPreReport. Who is bound at each raise is called, one bound by an earlier event included.
    /// `since`: before the events of the run.
    pub(super) fn raise_before_pre_report(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        if self.serves(&STRATEGY, run, schema) {
            let report = Value::Integer(self.report_id(schema)?);
            let layout = Value::Text(String::new().into());
            let mut args = [report, layout, Value::Boolean(false)];
            self.raise_reporting(
                STRATEGY.platform,
                &["ObjectId", "LayoutCode", "InApplication"],
                &mut args,
            )?;
        }
        if Self::sets_up_printers(run, schema) && self.serves(&SETUP, run, schema) {
            // A printer a subscriber adds changes nothing in a run (corpus-pr3196:"Test PNT Forward"/Add_Printer_1).
            self.raise_setup_printers()?;
        }
        self.refuse_bound_during(run, schema, since, &[])?;
        if self.serves(&FILE_NAME, run, schema) {
            self.raise_file_name(run, schema)?;
        }
        Ok(())
    }

    /// `GetFilename(ReportID, Caption, ObjectPayload, FileExtension, ReportRecordRef, var FileName, var Success)`, the last
    /// event before OnPreReport. What a subscriber sets changes nothing in a run
    /// (corpus-pr3196:"Test PNT Forward"/Set_File_1). A read of the payload is refused: its values are not measured.
    fn raise_file_name(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        let Some((caption, file)) = self.file_name_texts(schema) else {
            // A listener without parameters: nobody reads them.
            return self.raise_reporting(FILE_NAME.platform, &[], &mut []);
        };
        let record = match &run.facts.record {
            RunRecord::Given(record) => record.clone(),
            _ => library("RecordRef", LibraryValue::Empty),
        };
        let mut args = [
            Value::Integer(self.report_id(schema)?),
            Value::Text(caption.into()),
            crate::report_save::document_ready::object_payload("GetFilename", None),
            Value::Text(".pdf".into()),
            record,
            Value::Text(file.into()),
            Value::Boolean(false),
        ];
        let names = [
            "ReportID",
            "Caption",
            "ObjectPayload",
            "FileExtension",
            "ReportRecordRef",
            "FileName",
            "Success",
        ];
        self.raise_reporting(FILE_NAME.platform, &names, &mut args)
    }

    /// The document events of a run with a dataset row, where BC raises them: before OnPostReport. A change of the bindings
    /// by a trigger of the report gives the answer of the checks.
    pub(crate) fn raise_run_document_events(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        let own = self.run_document_is_seen(run, schema, since.at);
        if own || run.facts.is_seen() {
            self.refuse_rebound_run_events(run, schema, since)?;
        }
        let as_left = self.bound_at() == since.at && self.printer_events_measured(run, schema)?;
        let ready = as_left && self.serves(&READY, run, schema);
        if own || ready {
            self.raise_run_document(schema)?;
        }
        let download = as_left && self.serves(&DOWNLOAD, run, schema);
        if download {
            let unread = al_builtins::stream::new_blob();
            unread.borrow_mut().put_mark(schema.name().into());
            let mut args = [
                Value::Integer(self.report_id(schema)?),
                crate::report_save::document_ready::object_payload("OnDocumentDownload", None),
                library(
                    "InStream",
                    LibraryValue::InStream(InState::live(unread, Encoding::Utf8)),
                ),
                Value::Boolean(false),
            ];
            let names = ["ObjectId", "ObjectPayload", "DocumentStream", "Success"];
            self.raise_reporting(DOWNLOAD.platform, &names, &mut args)?;
        }
        if !own && (ready || download) {
            self.refuse_bound_during(run, schema, since, BEFORE_PRE_REPORT)?;
            run.facts.events_end_at(self.bound_at());
        }
        Ok(())
    }

    /// Whether a run that ended without the place of the document events leaves out one it serves.
    pub(super) fn leaves_out_document_events(&self, run: &Run, schema: &Schema) -> bool {
        self.serves(&READY, run, schema) || self.serves(&DOWNLOAD, run, schema)
    }

    /// Raises `event` of codeunit "Reporting Triggers" to every subscriber.
    pub(crate) fn raise_reporting(&mut self, event: &str, names: &[&str], args: &mut [Value]) -> Result<(), Signal> {
        let names: Vec<String> = names.iter().map(|n| n.to_string()).collect();
        let call = crate::dispatch::EventCall {
            object: crate::events::REPORTING_TRIGGERS,
            event,
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise(&call, args)?;
        Ok(())
    }
}
