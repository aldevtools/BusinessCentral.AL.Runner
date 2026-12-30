//! `ReportManagement.OnAfterDocumentReady`: which documents raise it, and what its subscriber does to the output. The one
//! owner of the rule: BC raises it once for every document it produces, whatever the format or layout. Base Application
//! raises it from the platform's `OnDocumentReady`, so this module raises that one (`Session::raise_document_ready`).
//! Assumption `report-document-ready-event`; a shape its entry does not list keeps the older answer (`events`).

use super::Format;
use super::facts::{Facts, Kind, Target};
use crate::dispatch::BoundAt;
use crate::report_placeholder::SaveOutput;
use crate::reports::{SaveTarget, Schema, literal_error};
use crate::{Session, Signal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, unsupported};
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

/// A document the event is raised for.
#[derive(Clone, Copy)]
pub(crate) struct Document<'a> {
    pub(crate) blob: &'a BlobRef,
    pub(crate) documenttype: &'a str,
}

impl Session {
    /// Whether a Run, RunModal or Execute of the report raises the event for its PDF.
    pub(super) fn run_makes_a_document(&self, schema: &Schema) -> bool {
        let report = schema.report();
        report.default_layout_kind == "rdlc" && report.use_request_page == Some(false)
    }

    /// Whether the document of the save goes to a subscriber before it goes to `target` ([`Session::save_to_subscriber`]).
    /// `at`: the bindings when the run started; `plain`: no parameters and no record.
    pub(crate) fn save_goes_to_subscriber(
        &self,
        schema: &Schema,
        (target, output): (&SaveTarget, &SaveOutput),
        plain: bool,
        at: BoundAt,
    ) -> Result<bool, Signal> {
        let raised = match output {
            SaveOutput::Dataset => plain && !schema.report().processing_only,
            SaveOutput::Rendered(plan) => renders_a_document(&plan.facts),
            SaveOutput::Discard => false,
        };
        if !raised || !matches!(target, SaveTarget::Stream(_)) || !self.after_document_ready_is_seen(at) {
            return Ok(false);
        }
        if !plain {
            return unsupported(format!(
                "Report.SaveAs of report \"{}\" with parameters or a record and a subscriber to ReportManagement's \
                 {SERVED} (not pinned)",
                schema.name()
            ));
        }
        Ok(true)
    }

    /// Writes the output of a save [`Session::save_goes_to_subscriber`] names and gives the save's answer. A document
    /// goes to the subscriber first; a save of an RDLC layout without a dataset row makes none: nothing is written, no
    /// event.
    pub(crate) fn save_to_subscriber(
        &mut self,
        schema: &Schema,
        target: &BlobRef,
        output: SaveOutput,
        (dataset, rows, render): (&[u8], usize, Option<crate::report_render::RenderInputs>),
    ) -> Result<bool, Signal> {
        let (route, documenttype) = output.delivery();
        let rendered = match &output {
            SaveOutput::Rendered(plan) => Some(plan.facts.kind),
            SaveOutput::Dataset | SaveOutput::Discard => None,
        };
        let blob = al_builtins::stream::new_blob();
        if !self.write_save_output(SaveTarget::Stream(blob.clone()), output, schema, dataset, rows, render)? {
            return Ok(false);
        }
        assume(Assumption::ReportDocumentReadyEvent);
        // Without a dataset row: an RDLC layout makes no document, an Excel layout saved as Excel one as with rows; a
        // Word layout answers false or raises before this (`cells_items`).
        if rows == 0 && rendered == Some(Kind::Rdlc) {
            return Ok(true);
        }
        let document = Document {
            blob: &blob,
            documenttype,
        };
        self.deliver_document(schema, document, target, route)?;
        Ok(true)
    }

    /// The answer for a save whose OnPostReport failed with an error, or in an output, no cell measures: an Xml save keeps
    /// the answer without the event, a rendering one is refused.
    pub(crate) fn unmeasured_post_error_document(&self, schema: &Schema, output: &SaveOutput) -> Result<bool, Signal> {
        match output {
            SaveOutput::Rendered(plan) => unsupported(format!(
                "Report.SaveAs as {} of report \"{}\" with this error in OnPostReport and a subscriber to \
                 ReportManagement's {SERVED} (not pinned)",
                plan.facts.format.name(),
                schema.name()
            )),
            SaveOutput::Dataset | SaveOutput::Discard => Ok(false),
        }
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
            write_routed(target, &replaced, Route::Unmeasured);
            return Ok(());
        }
        let made = document.blob.borrow();
        write_routed(target, &made.bytes, route);
        if let Some(mark) = made.saved_output.clone() {
            let mut buf = target.borrow_mut();
            buf.put_mark(mark.clone());
            buf.saved_output = (!buf.file).then_some(mark);
        }
        Ok(())
    }

    /// Whether an `Error('literal')` in OnPostReport still delivers the RDLC Pdf to a subscriber, of a SaveAs and of a
    /// run: measured without a reportextension only (assumption `report-document-ready-event`).
    pub(crate) fn post_error_delivers_rdlc(&self, schema: &Schema) -> bool {
        let report = schema.report();
        report.default_layout_kind == "rdlc" && report.extensions.is_empty()
    }

    /// A run whose OnPostReport failed with `e`: as of a save, the document is delivered first and the error is raised after
    /// (assumption `report-document-ready-event`). Another error than an `Error('literal')`, a report with a
    /// reportextension, or no dataset row, has no measurement: refused. So is a layout or run-event subscriber bound inside a
    /// trigger, as without the error.
    pub(crate) fn raise_run_document_of_post_error(
        &mut self,
        schema: &Schema,
        e: &AlError,
        rows: bool,
        at: BoundAt,
    ) -> Result<(), Signal> {
        if !self.run_makes_a_document(schema) || !self.after_document_ready_is_seen(at) {
            return Ok(());
        }
        self.refuse_rebound_run_events(schema, at)?;
        if !rows || !literal_error(e) || !self.post_error_delivers_rdlc(schema) {
            return unsupported(format!(
                "a run of report \"{}\" with this error in OnPostReport and a subscriber to ReportManagement's {SERVED} \
                 (not pinned)",
                schema.name()
            ));
        }
        self.raise_run_document(schema, rows, at)
    }

    /// The event of a run that renders, once its triggers ran: the document is a PDF placeholder whose content is refused,
    /// and the run writes no output, so a subscriber's Success changes nothing. Without a dataset row (`rows`) BC makes no
    /// document, raises no event and raises the "report was empty" error (assumption `report-document-ready-event`).
    pub(crate) fn raise_run_document(&mut self, schema: &Schema, rows: bool, at: BoundAt) -> Result<(), Signal> {
        if !self.run_makes_a_document(schema) || !self.after_document_ready_is_seen(at) {
            return Ok(());
        }
        if !rows {
            assume(Assumption::ReportDocumentReadyEvent);
            let empty = super::errors::error_of(super::cell::ErrorId::ResultEmpty, 0, Format::Pdf);
            return Err(Signal::Error(Box::new(empty)));
        }
        let document = al_builtins::stream::new_blob();
        write_routed(&document, &Format::Pdf.bytes(), Route::Unmeasured);
        let mark = al_builtins::placeholder_output::mark(Format::Pdf.name(), schema.name());
        document.borrow_mut().put_mark(mark.clone());
        document.borrow_mut().saved_output = Some(mark);
        assume(Assumption::ReportDocumentReadyEvent);
        let made = Document {
            blob: &document,
            documenttype: Format::Pdf.content_type(),
        };
        self.raise_document_ready(schema, Some(made)).map(|_| ())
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
            object_payload(made.map(|d| d.documenttype)),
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
