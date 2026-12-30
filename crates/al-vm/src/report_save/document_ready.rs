//! `ReportManagement.OnAfterDocumentReady`: which documents raise it, and what its subscriber does to the output. The one
//! owner of the rule: BC raises it once for every document it produces, whatever the format or layout. Base Application
//! raises it from the platform's `OnDocumentReady`, so this module raises that one (`Session::raise_document_ready`).
//! Assumption `report-document-ready-event`; a shape its entry does not list keeps the older answer (`events`).

use super::Format;
use super::facts::{Facts, Kind, Target};
use crate::dispatch::BoundAt;
use crate::report_placeholder::SaveOutput;
use crate::reports::{SaveTarget, Schema};
use crate::{Session, Signal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;
use al_builtins::stream::BlobRef;
use al_builtins::stream_borrowed::{Route, write_routed};
use al_builtins::value::Value;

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
    let known = documenttype.map(|t| ("documenttype", t));
    al_builtins::json::partial_object("the ObjectPayload of OnDocumentReady is not pinned", known.as_slice())
}

impl Session {
    /// Whether a Run, RunModal or Execute of the report raises the event for its PDF.
    pub(super) fn run_makes_a_document(&self, schema: &Schema) -> bool {
        let report = schema.report();
        report.default_layout_kind == "rdlc" && report.use_request_page == Some(false)
    }

    /// The blob the save writes its document to when the event is raised for it: the document goes to the subscriber
    /// before it goes to `target`. `at`: the bindings when the run started; `plain`: no parameters and no record.
    pub(crate) fn document_for_subscriber(
        &self,
        schema: &Schema,
        (target, output): (&SaveTarget, &SaveOutput),
        plain: bool,
        at: BoundAt,
    ) -> Result<Option<BlobRef>, Signal> {
        let raised = match output {
            SaveOutput::Dataset => plain && !schema.report().processing_only,
            SaveOutput::Rendered(plan) => renders_a_document(&plan.facts),
            SaveOutput::Discard => false,
        };
        if !raised || !matches!(target, SaveTarget::Stream(_)) || !self.after_document_ready_is_seen(at) {
            return Ok(None);
        }
        if !plain {
            return unsupported(format!(
                "Report.SaveAs of report \"{}\" with parameters or a record and a subscriber to ReportManagement's \
                 {SERVED} (not pinned)",
                schema.name()
            ));
        }
        Ok(Some(al_builtins::stream::new_blob()))
    }

    /// Raises the event for `document` and writes to `target` what the save then gives: the subscriber's text when it set
    /// Success, else the document with its placeholder mark. `(route, documenttype)`: [`SaveOutput::delivery`].
    pub(crate) fn deliver_document(
        &mut self,
        schema: &Schema,
        document: &BlobRef,
        target: &BlobRef,
        (route, documenttype): (Route, &str),
    ) -> Result<(), Signal> {
        if document.borrow().bytes.is_empty() {
            return unsupported(format!(
                "a save of report \"{}\" that answers true without output, with a subscriber to ReportManagement's {SERVED} \
                 (not pinned)",
                schema.name()
            ));
        }
        assume(Assumption::ReportDocumentReadyEvent);
        if let Some(replaced) = self.raise_document_ready(schema, Some((document, documenttype)))? {
            write_routed(target, &replaced, Route::Unmeasured);
            return Ok(());
        }
        let made = document.borrow();
        write_routed(target, &made.bytes, route);
        if let Some(mark) = made.saved_output.clone() {
            let mut buf = target.borrow_mut();
            buf.put_mark(mark.clone());
            buf.saved_output = (!buf.file).then_some(mark);
        }
        Ok(())
    }

    /// The event of a run that renders, once its triggers ran: the document is a PDF placeholder whose content is refused,
    /// and the run writes no output, so a subscriber's Success changes nothing.
    pub(crate) fn raise_run_document(&mut self, schema: &Schema, at: BoundAt) -> Result<(), Signal> {
        if !self.run_makes_a_document(schema) || !self.after_document_ready_is_seen(at) {
            return Ok(());
        }
        let document = al_builtins::stream::new_blob();
        write_routed(&document, &Format::Pdf.bytes(), Route::Unmeasured);
        let mark = al_builtins::placeholder_output::mark(Format::Pdf.name(), schema.name());
        document.borrow_mut().put_mark(mark.clone());
        document.borrow_mut().saved_output = Some(mark);
        assume(Assumption::ReportDocumentReadyEvent);
        self.raise_document_ready(schema, Some((&document, Format::Pdf.content_type())))
            .map(|_| ())
    }

    /// Whether a subscriber the test can see listens to the event (`at`: the bindings when the run started).
    fn after_document_ready_is_seen(&self, at: BoundAt) -> bool {
        self.unraised_subscriber_since("reportmanagement", Some(SERVED), None, at)
            .is_some()
    }
}
