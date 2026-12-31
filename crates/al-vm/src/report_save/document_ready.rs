//! `ReportManagement.OnAfterDocumentReady`: which documents raise it, and what its subscriber does to the output. The one
//! owner of the rule: BC raises it once for every document it produces, whatever the format or layout, as the first step of
//! the end of a run (`reports/end_of_run.rs` holds the order), inside the region and language of the report. Base Application
//! raises it from the platform's `OnDocumentReady`, so this module raises that one (`Session::raise_document_ready`).
//! Assumption `report-document-ready-event`; a shape its entry does not list keeps the older answer (`events`).

use super::Format;
use super::facts::{Facts, Kind, Target};
use crate::dispatch::BoundAt;
use crate::report_placeholder::SaveOutput;
use crate::report_save::Since;
use crate::reports::end_of_run::has_on_post;
use crate::reports::{Run, SaveTarget, Schema};
use crate::{Session, Signal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;
use al_builtins::stream::BlobRef;
use al_builtins::stream_borrowed::{Route, write_routed};
use al_builtins::value::Value;
use std::cell::RefCell;
use std::rc::Rc;

/// The event of ReportManagement this module serves, as `events` spells it.
pub(super) const SERVED: &str = "onafterdocumentready";

/// Whether BC produces a document for a rendering save of these facts, and raises the event for it.
pub(super) fn renders_a_document(facts: &Facts) -> bool {
    facts.target == Target::Stream
        && matches!(
            (facts.kind, facts.format),
            (Kind::Rdlc, Format::Pdf | Format::Word | Format::Excel)
                | (Kind::Word, Format::Pdf | Format::Word | Format::Html)
                | (Kind::Excel, Format::Excel)
        )
}

/// Whether BC produces a document for this save, and raises the event for it.
fn save_makes_a_document(schema: &Schema, save: &SaveDocument) -> bool {
    match &save.output {
        SaveOutput::Dataset => save.plain && !schema.report().processing_only,
        SaveOutput::Rendered(plan) => renders_a_document(&plan.facts),
        SaveOutput::Discard => false,
    }
}

impl SaveOutput {
    /// How `Session::write_save_output` writes this output to a stream, and the `documenttype` of its document
    /// (`Discard` makes none).
    pub(crate) fn delivery(&self) -> (Route, &'static str) {
        match self {
            SaveOutput::Dataset => (Route::Stays, XML_CONTENT_TYPE),
            SaveOutput::Rendered(plan) => (Route::Unmeasured, plan.facts.format.content_type()),
            SaveOutput::Discard => (Route::Unmeasured, ""),
        }
    }
}

/// The `documenttype` of an Xml save (corpus-pr3091:"Test Report Document Ready").
const XML_CONTENT_TYPE: &str = "text/xml";

/// The ObjectPayload of `OnDocumentReady`, which `ReportManagement` passes on: of a document this module serves, its
/// `documenttype` (corpus-pr3091:"Test Report Document Ready"); every other key is refused.
pub(crate) fn object_payload(documenttype: Option<&str>) -> Value {
    let known = documenttype.map(|t| ("documenttype", t, Assumption::ReportDocumentReadyEvent));
    al_builtins::json::partial_object("the ObjectPayload of OnDocumentReady is not pinned", known.as_slice())
}

/// The "report was empty" error of a run that renders and gave no dataset row.
pub(crate) fn empty_run() -> Signal {
    let empty = super::errors::error_of(super::cell::ErrorId::ResultEmpty, 0, Format::Pdf);
    Signal::Error(Box::new(empty))
}

/// The document of a run that renders: a PDF placeholder whose content is refused. `kind`: the placeholder kind of the
/// event it is handed to, which says what a read answers (`placeholder_output::pdf_read`).
pub(crate) fn run_document(schema: &Schema, kind: &str) -> Result<BlobRef, Signal> {
    let document = al_builtins::stream::new_blob();
    write_routed(&document, &Format::Pdf.bytes(), Route::Unmeasured)?;
    let mark = al_builtins::placeholder_output::mark(kind, schema.name());
    document.borrow_mut().put_mark(mark.clone());
    document.borrow_mut().saved_output = Some(mark);
    Ok(document)
}

/// The save to a stream of the dataset that holds it, for the event before OnPostReport.
#[derive(Clone)]
pub(crate) struct SaveDocument {
    pub(crate) output: SaveOutput,
    pub(crate) target: BlobRef,
    pub(crate) call: Option<crate::report_render::SaveCall>,
    /// No parameters and no record.
    pub(crate) plain: bool,
    /// An Xml save that raises `OnDocumentReady` whoever subscribes (`Session::save_as_raises_events`).
    pub(crate) platform_event: bool,
    /// The event had the document, so the save writes nothing after the run.
    pub(crate) handed: bool,
    /// `OnDocumentReady` is still to raise, after the run.
    pub(crate) after_run: bool,
    /// What `target` held before the run.
    before: al_builtins::stream::BlobBuf,
}

impl SaveDocument {
    /// For an error whose answer after the event is not measured (`save_trigger_error::answered_after_event`): the save
    /// goes on as without the event, so the target holds what it held before.
    pub(crate) fn restore_target(&self) {
        *self.target.borrow_mut() = self.before.clone();
    }
}

impl crate::dataset::Dataset {
    /// The `OnDocumentReady` of this save that is still to raise (`SaveDocument::after_run`).
    pub(crate) fn raises_after_run(&self) -> bool {
        self.document.as_ref().is_some_and(|d| d.after_run)
    }
}

/// A document the event is raised for.
#[derive(Clone, Copy)]
pub(crate) struct Document<'a> {
    pub(crate) blob: &'a BlobRef,
    /// `None`: not measured, so a read of it is refused.
    pub(crate) documenttype: Option<&'a str>,
}

impl Session {
    /// Whether a Run, RunModal or Execute of the report raises the event for its PDF.
    pub(super) fn run_makes_a_document(&self, schema: &Schema) -> bool {
        let report = schema.report();
        matches!(report.default_layout_kind.as_str(), "rdlc" | "word") && report.use_request_page == Some(false)
    }

    /// Puts the plan of a save on the dataset of its run, and the document of one to a stream without a Custom layout
    /// (`standard`), for [`Session::hand_over_document`].
    pub(crate) fn attach_document(
        &mut self,
        standard: bool,
        target: &SaveTarget,
        output: &SaveOutput,
        call: Option<crate::report_render::SaveCall>,
        plain: bool,
        platform_event: bool,
    ) {
        self.keep_render_plan(Some(output));
        if let (true, Some(dataset), SaveTarget::Stream(blob)) = (standard, &mut self.report.dataset, target) {
            dataset.document = Some(SaveDocument {
                output: output.clone(),
                target: blob.clone(),
                call,
                plain,
                platform_event,
                handed: false,
                after_run: platform_event && !plain,
                before: blob.borrow().clone(),
            });
        }
    }

    /// The `OnDocumentReady` of an Xml save that was not raised in the run (`SaveDocument::after_run`): no cell measures its
    /// place, so who is bound then is called. `true`: a subscriber set Success, and what it wrote is the output.
    pub(crate) fn raise_document_ready_after_run(
        &mut self,
        schema: &Schema,
        target: &SaveTarget,
        late: bool,
    ) -> Result<bool, Signal> {
        if !late {
            return Ok(false);
        }
        let SaveTarget::Stream(blob) = target else {
            unreachable!("only a stream target raises the events")
        };
        let Some(written) = self.raise_document_ready(schema, None)? else {
            return Ok(false);
        };
        write_routed(blob, &written, Route::Unmeasured)?;
        Ok(true)
    }

    /// The `OnDocumentReady` of an Xml save whose document no subscriber of ReportManagement gets: what a subscriber that set
    /// Success wrote goes to the stream instead of the dataset. Only in the run when OnPostReport follows: a subscriber the
    /// test can see shows the order, which only the assumption measures; so is the false answer of its error.
    fn raise_platform_event(&mut self, schema: &Schema, save: &mut SaveDocument, at: BoundAt) -> Result<(), Signal> {
        if self.document_ready_is_seen(at) {
            assume(Assumption::ReportDocumentReadyEvent);
        }
        let replaced = self.raise_document_ready(schema, None);
        if matches!(replaced, Err(Signal::Error(_))) {
            assume(Assumption::ReportDocumentReadyEvent);
            save.handed = true;
        }
        if let Some(written) = replaced? {
            write_routed(&save.target, &written, Route::Unmeasured)?;
            save.handed = true;
        }
        Ok(())
    }

    /// Whether the document of the save goes to a subscriber ([`Session::hand_over_save`]).
    fn save_goes_to_subscriber(&self, schema: &Schema, save: &SaveDocument, at: BoundAt) -> Result<bool, Signal> {
        if !save_makes_a_document(schema, save) || !self.after_document_ready_is_seen(at) {
            return Ok(false);
        }
        if !save.plain {
            return unsupported(format!(
                "Report.SaveAs of report \"{}\" with parameters or a record and a subscriber to ReportManagement's \
                 {SERVED} (not pinned)",
                schema.name()
            ));
        }
        Ok(true)
    }

    /// Whether this run has a document for the event and no subscriber for it yet. One that is bound later (in
    /// OnPostReport) is not called (corpus-pr3091:"Test Report Ready Matrix"/BoundInOnPostReport_IsNotCalled), except by
    /// the raise after the run ([`Session::hand_over_document`]).
    pub(crate) fn document_without_subscriber(&self, run: &Run, schema: &Schema, at: BoundAt) -> bool {
        let made = if run.dataset {
            let save = self.report.dataset.as_ref().and_then(|d| d.document.as_ref());
            save.is_some_and(|save| save.plain && save_makes_a_document(schema, save))
        } else {
            run.wrote_row.get() && self.run_makes_a_document(schema)
        };
        made && !self.after_document_ready_is_seen(at)
    }

    /// The one place of the event, called by `Session::end_of_run`: who is bound now is called, a later binding not
    /// (corpus-pr3091:"Test Report Ready Matrix"/BoundInOnPostReport_IsNotCalled). The exception is an Xml save whose
    /// platform raise waits for the end of the run (`SaveDocument::after_run`): it calls who is bound then, as main does;
    /// issue 12627 tracks the difference from BC. A run that renders without a dataset row makes no document
    /// ([`Session::run_without_a_row`]). `since`: the start of the run, for its bindings and for the state seen since then.
    pub(crate) fn hand_over_document(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        let at = since.at;
        if run.dataset {
            let Some(mut save) = self.report.dataset.as_mut().and_then(|d| d.document.take()) else {
                return Ok(());
            };
            let handed = match self.save_goes_to_subscriber(schema, &save, at) {
                Ok(true) => self.hand_over_save(schema, &mut save),
                Ok(false) if save.platform_event && save.plain => {
                    // In the run only where the order can show and the subscriber can Format in the report's language
                    // (`region_unpinned`); else after the run.
                    if has_on_post(run, schema) && al_builtins::format::FormatCtx::region_unpinned(self).is_none() {
                        self.raise_platform_event(schema, &mut save, at)
                    } else {
                        save.after_run = true;
                        Ok(())
                    }
                }
                other => other.map(drop),
            };
            if let Some(dataset) = self.report.dataset.as_mut() {
                dataset.document = Some(save);
            }
            return handed;
        }
        if run.facts.served() {
            return self.raise_run_events_after(run, schema, since);
        }
        if run.wrote_row.get() && self.run_document_is_seen(schema, at) {
            // `since` is the start of the run: a selection row a trigger has removed again still counts.
            self.refuse_rebound_run_events(schema, since)?;
            assume(Assumption::ReportDocumentReadyEvent);
            self.raise_run_document(schema, Format::Pdf.name())?;
        }
        Ok(())
    }

    /// Hands the document of a save to the subscriber and writes the target. A save of an RDLC layout without a dataset row
    /// makes none: nothing is written, no event. A save that cannot write its output is left alone: it gives that answer
    /// after OnPostReport, as without a subscriber (a Word layout without a row: `cells_items`).
    fn hand_over_save(&mut self, schema: &Schema, save: &mut SaveDocument) -> Result<(), Signal> {
        let Some(dataset) = self.report.dataset.clone() else {
            return Ok(());
        };
        let made = self
            .dataset_header(schema)
            .and_then(|header| dataset.finish_counted(&header));
        let Ok((bytes, rows, kinds)) = made else {
            return Ok(());
        };
        let blob = al_builtins::stream::new_blob();
        let render = save
            .call
            .map(|call| crate::report_render::RenderInputs { call, kinds: &kinds });
        let target = SaveTarget::Stream(blob.clone());
        match self.write_save_output(target, save.output.clone(), schema, &bytes, rows, render) {
            Ok(true) => {}
            Ok(false) | Err(Signal::Error(_)) => return Ok(()),
            Err(refused) => return Err(refused),
        }
        assume(Assumption::ReportDocumentReadyEvent);
        save.handed = true;
        if rows == 0 && matches!(&save.output, SaveOutput::Rendered(plan) if plan.facts.kind == Kind::Rdlc) {
            return Ok(());
        }
        let (route, documenttype) = save.output.delivery();
        let document = Document {
            blob: &blob,
            documenttype: Some(documenttype),
        };
        self.deliver_document(schema, document, &save.target, route)
    }

    /// Raises the event for `document` and writes to `target` what the save then gives: the subscriber's text when it set
    /// Success, else the document with its placeholder mark.
    fn deliver_document(
        &mut self,
        schema: &Schema,
        document: Document<'_>,
        target: &BlobRef,
        route: Route,
    ) -> Result<(), Signal> {
        if let Some(replaced) = self.raise_document_ready(schema, Some(document))? {
            write_routed(target, &replaced, Route::Unmeasured)?;
            return Ok(());
        }
        let made = document.blob.borrow();
        write_routed(target, &made.bytes, route)?;
        if let Some(mark) = made.saved_output.clone() {
            let mut buf = target.borrow_mut();
            buf.put_mark(mark.clone());
            buf.saved_output = (!buf.file).then_some(mark);
        }
        Ok(())
    }

    fn run_document_is_seen(&self, schema: &Schema, at: BoundAt) -> bool {
        self.run_makes_a_document(schema) && self.after_document_ready_is_seen(at)
    }

    /// The end of a run that renders and gave no dataset row: no document, no event, and the "report was empty" error
    /// (assumption `report-document-ready-event`). `failed`: OnPostReport raised an error; which of the two errors BC gives
    /// is not measured, so that is refused, and so is a Word layout.
    pub(crate) fn run_without_a_row(&self, schema: &Schema, failed: bool, at: BoundAt) -> Result<(), Signal> {
        if !self.run_document_is_seen(schema, at) {
            return Ok(());
        }
        if failed || schema.report().default_layout_kind != "rdlc" {
            return unsupported(format!(
                "a run of report \"{}\" without a dataset row, with a Word layout or an error in OnPostReport, and a \
                 subscriber to ReportManagement's {SERVED} (not pinned)",
                schema.name()
            ));
        }
        assume(Assumption::ReportDocumentReadyEvent);
        Err(empty_run())
    }

    /// The event of a run that renders: the document is a PDF placeholder whose content is refused, and the run writes no
    /// output, so a subscriber's Success (the answer) changes nothing here. The caller names the assumption.
    pub(crate) fn raise_run_document(&mut self, schema: &Schema, kind: &str) -> Result<bool, Signal> {
        let document = run_document(schema, kind)?;
        let made = Document {
            blob: &document,
            documenttype: (schema.report().default_layout_kind == "rdlc").then(|| Format::Pdf.content_type()),
        };
        Ok(self.raise_document_ready(schema, Some(made))?.is_some())
    }

    /// Raises `OnDocumentReady(ObjectId, ObjectPayload, DocumentStream, var TargetStream, var Success)` once the Xml
    /// dataset is made, and answers what a subscriber that set Success wrote to TargetStream: SaveAs saves that instead of
    /// the dataset (corpus:"LT V Platform Event Tests"/ChangeVarArguments_XmlSaveAs_Second). ObjectId is the report that ran (corpus:"LT V Platform Event Tests"/SubstituteReport_SubscriberChangesTheReport) and Success is false on entry
    /// (corpus:"LT V Platform Event Tests"/SaveAs_Xml_RaisedEvents). Not pinned, and refused: a use of ObjectPayload, a read of DocumentStream, and a TargetStream written
    /// without Success.
    /// `made`: a document this module serves. Then DocumentStream, `documenttype` of ObjectPayload and a TargetStream
    /// written without Success are answered.
    pub(crate) fn raise_document_ready(
        &mut self,
        schema: &Schema,
        made: Option<Document<'_>>,
    ) -> Result<Option<Vec<u8>>, Signal> {
        use al_builtins::stream::{Encoding, InState};
        use al_builtins::value::LibraryValue;
        let stream = |name: &str, v: LibraryValue| Value::Library(name.into(), Rc::new(RefCell::new(v)));
        let document = made.map(|d| d.blob.clone()).unwrap_or_else(|| {
            let unread = al_builtins::stream::new_blob();
            unread.borrow_mut().put_mark(schema.name().into());
            unread
        });
        let output = al_builtins::stream::new_blob();
        let names: Vec<String> = ["ObjectId", "ObjectPayload", "DocumentStream", "TargetStream", "Success"]
            .iter()
            .map(|n| n.to_string())
            .collect();
        let source = LibraryValue::InStream(InState::live(document, Encoding::Utf8));
        let target = LibraryValue::report_event_stream(output.clone());
        let mut args = vec![
            Value::Integer(self.object_id_of(schema.object as u32)? as i32),
            object_payload(made.and_then(|d| d.documenttype)),
            stream("InStream", source),
            stream("OutStream", target),
            Value::Boolean(false),
        ];
        let call = crate::dispatch::EventCall {
            object: crate::events::REPORTING_TRIGGERS,
            event: "ondocumentready",
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise(&call, &mut args)?;
        let written = output.borrow().written;
        match args[4] {
            Value::Boolean(true) => Ok(Some(output.borrow().bytes.clone())),
            Value::Boolean(false) if !written || made.is_some() => Ok(None),
            _ => unsupported(format!(
                "OnDocumentReady of report \"{}\": a subscriber wrote TargetStream without setting Success (not pinned)",
                schema.name()
            )),
        }
    }

    /// Whether a subscriber the test can see listens to the event (`at`: the bindings when the run started).
    pub(crate) fn after_document_ready_is_seen(&self, at: BoundAt) -> bool {
        self.unraised_subscriber_since("reportmanagement", Some(SERVED), None, at)
            .is_some()
    }
}
