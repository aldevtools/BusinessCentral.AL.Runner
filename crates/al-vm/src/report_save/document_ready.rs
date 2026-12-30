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
    let known = documenttype.map(|t| ("documenttype", t, Assumption::ReportDocumentReadyEvent));
    al_builtins::json::partial_object("the ObjectPayload of OnDocumentReady is not pinned", known.as_slice())
}

/// A document the event is raised for.
#[derive(Clone, Copy)]
pub(crate) struct Document<'a> {
    pub(crate) blob: &'a BlobRef,
    pub(crate) documenttype: &'a str,
    /// Its save failed in OnPostReport: what a subscriber's reply does then is not measured.
    pub(crate) after_error: bool,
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
    /// goes to the subscriber first; a rendering save without a dataset row makes none: nothing is written, no event.
    pub(crate) fn save_to_subscriber(
        &mut self,
        schema: &Schema,
        target: &BlobRef,
        output: SaveOutput,
        (dataset, rows, render): (&[u8], usize, Option<crate::report_render::RenderInputs>),
        after_error: bool,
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
        // Measured for an RDLC layout; no row of a Word layout answers false or raises before this (`cells_items`).
        if rows == 0 && rendered == Some(Kind::Rdlc) {
            return Ok(true);
        }
        if blob.borrow().bytes.is_empty() || (rows == 0 && rendered.is_some()) {
            return unsupported(format!(
                "a save of report \"{}\" that answers true without a dataset row, with a subscriber to ReportManagement's \
                 {SERVED} (not pinned)",
                schema.name()
            ));
        }
        let document = Document {
            blob: &blob,
            documenttype,
            after_error,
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
    /// Success, else the document with its placeholder mark. After an error of the save only a subscriber that leaves
    /// TargetStream and Success alone and raises no error is measured.
    fn deliver_document(
        &mut self,
        schema: &Schema,
        document: Document<'_>,
        target: &BlobRef,
        route: Route,
    ) -> Result<(), Signal> {
        let reply = match self.raise_document_ready(schema, Some(document)) {
            Ok(Some(_)) | Err(Signal::Error(_)) if document.after_error => {
                return unsupported(format!(
                    "a subscriber to ReportManagement's {SERVED} that sets Success or raises an error, after an error in \
                     OnPostReport of report \"{}\" (not pinned)",
                    schema.name()
                ));
            }
            reply => reply?,
        };
        if let Some(replaced) = reply {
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

    /// The event of a run that renders, once its triggers ran: the document is a PDF placeholder whose content is refused,
    /// and the run writes no output, so a subscriber's Success changes nothing. Without a dataset row (`rows`) BC makes no
    /// document and raises an error, which no corpus case of a run holds yet: refused.
    pub(crate) fn raise_run_document(&mut self, schema: &Schema, rows: bool, at: BoundAt) -> Result<(), Signal> {
        if !self.run_makes_a_document(schema) || !self.after_document_ready_is_seen(at) {
            return Ok(());
        }
        if !rows {
            return unsupported(format!(
                "a run of report \"{}\" without a dataset row, with a subscriber to ReportManagement's {SERVED} (BC raises \
                 an error; its text is not pinned for a run)",
                schema.name()
            ));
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
            after_error: false,
        };
        self.raise_document_ready(schema, Some(made)).map(|_| ())
    }

    /// Whether a subscriber the test can see listens to the event (`at`: the bindings when the run started).
    fn after_document_ready_is_seen(&self, at: BoundAt) -> bool {
        self.unraised_subscriber_since("reportmanagement", Some(SERVED), None, at)
            .is_some()
    }
}
