//! `SubstituteReport` of a static report call and the `OnDocumentReady` of an Xml `SaveAs`: which call shapes raise them
//! (`static_save_shape`, one row per pinned or measured shape), which report runs after a subscriber set another one
//! (`static_save_start`, `Report.Print` through `print_substitute`), and when such a run rests on the assumption
//! `substitute-report-every-layout` (`mark_if_seen`).
//!
//! Base Application's ReportManagement subscribes to SubstituteReport and OnDocumentReady in every run with Base
//! Application and only raises its own events from there. A shape that only the probe measures marks the assumption when
//! the run can differ from what the runtime answered before: a subscriber set another report, or a subscriber other than
//! ReportManagement's (or one to ReportManagement's OnAfter event) listens.

use super::{Inst, SaveTarget, Schema, dependency_items};
use crate::{Session, Signal};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::native::unsupported;
use al_builtins::value::Value;
use al_ir as ir;
use std::{cell::RefCell, rc::Rc};

/// The RunMode `SaveAs` and `Print` of SubstituteReport.
const SAVE_AS: i32 = 4;
const PRINT: i32 = 3;

/// What decides a fact of one call shape: a corpus pin, the probe of the assumption, or nothing (the event is not raised).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Fact {
    Pinned,
    Assumed,
    No,
}

/// The layout of a report as the shapes read it; a processing-only report first.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Source {
    ProcessingOnly,
    NoLayout,
    Rdlc,
    Word,
    Excel,
    Other,
}

fn source_of(report: &ir::Report) -> Source {
    if report.processing_only {
        return Source::ProcessingOnly;
    }
    match report.layout {
        ir::ReportLayout::None => Source::NoLayout,
        ir::ReportLayout::Rdlc => Source::Rdlc,
        ir::ReportLayout::Other => match crate::report_save::layout_kind(report) {
            crate::report_save::Kind::Word => Source::Word,
            crate::report_save::Kind::Excel => Source::Excel,
            _ => Source::Other,
        },
    }
}

/// The facts of a static `Report.SaveAs` the shapes read.
#[derive(Clone, Copy)]
struct Call<'a> {
    format: &'a str,
    parameters: bool,
    record: bool,
    stream: bool,
}

/// What a static SaveAs of one report raises.
#[derive(Clone, Copy, Debug)]
struct Shape {
    source: Source,
    raise: Fact,
    /// The shape the probe measures: SubstituteReport is raised and the report a subscriber sets runs as if called directly.
    measured: bool,
}

impl Session {
    /// The SubstituteReport of a static SaveAs of `schema` as `call`.
    ///
    /// Pinned, to a stream: Xml of a report with an RDLC layout, also with parameters or a record
    /// (events/platform-triggers/PeVTests.al:432, :688 `saveas static params xml`, `saveas static record xml`); Xml of a
    /// processing-only report without a record, with or without parameters (reports/Y14ReportSubstitute.al:389, PeVTests.al:688
    /// `procOnly saveas xml`); Xml of a Word layout report without parameters and record
    /// (events/platform-triggers/ReportEventsMoreCallForms.al:117 `SubstituteReport(79251,SaveAs,in=-1);OnDocumentReady(79251,in=No);`);
    /// a format the layout cannot give, without a record (reports/layouts-saveas/AMRdlcOutput.al:TextRdlc_SaveAsHtml_IsRefused,
    /// :460-484; AMReportOutputTests.al:221, :257).
    ///
    /// Measured by the probe of `substitute-report-every-layout`: Xml, Pdf, Word, Excel and Html to a stream without
    /// parameters and record, of a report with no layout, an RDLC, a Word or an Excel layout. Every other shape raises nothing.
    fn static_save_shape(&self, schema: &Schema, call: Call) -> Shape {
        let source = source_of(schema.report());
        let xml_stream = call.format == "Xml" && call.stream;
        let pinned = (xml_stream && source == Source::Rdlc)
            || (xml_stream && source == Source::ProcessingOnly && !call.record)
            || (xml_stream && source == Source::Word && !call.parameters && !call.record)
            || (call.stream && !call.record && self.format_unsupported_by_layout(schema, call.format));
        let measured = call.stream
            && !call.parameters
            && !call.record
            && matches!(source, Source::NoLayout | Source::Rdlc | Source::Word | Source::Excel)
            && matches!(call.format, "Xml" | "Pdf" | "Word" | "Excel" | "Html");
        let raise = match (pinned, measured) {
            (true, _) => Fact::Pinned,
            (false, true) => Fact::Assumed,
            (false, false) => Fact::No,
        };
        Shape {
            source,
            raise,
            measured,
        }
    }

    /// The start of a static `Report.SaveAs(Number, ...)`: the report that runs, its schema, and whether OnDocumentReady
    /// follows the Xml dataset.
    ///
    /// A report a subscriber sets runs instead. Pinned: an RDLC layout for an RDLC layout in Xml (PeVTests.al:484, with
    /// parameters or a record :688), and any report for a processing-only one in Xml (Y14ReportSubstitute.al:389 `B-init;`,
    /// a processing-only report). Measured by the probe: from a shape the probe measures to a report whose own shape of the
    /// same call raises SubstituteReport; it then runs as if called directly (its OnInitReport, OnDocumentReady with its id,
    /// its layout errors). Any other report a subscriber sets is refused.
    ///
    /// OnDocumentReady follows an Xml dataset to a stream of a report that is not processing-only, when the report that runs
    /// has a shape of the call that raises SubstituteReport (PeVTests.al:483 for RDLC; ReportEventsMoreCallForms.al:117 for
    /// Word; the probe for the others).
    pub(super) fn static_save_start(
        &mut self,
        id: al_ir::BuiltinId,
        args: &[Value],
        format: &str,
        parameters: &str,
        record_ref: Option<&Value>,
        target: &SaveTarget,
    ) -> Result<(Inst, Schema, bool), Signal> {
        let (inst, schema) = self.report_by_number(id, args.first())?;
        let pinned = dependency_items::check_static_save(&schema, format, parameters, record_ref, target)?;
        let call = Call {
            format,
            parameters: !parameters.is_empty(),
            record: record_ref.is_some(),
            stream: matches!(target, SaveTarget::Stream(_)),
        };
        let source = self.static_save_shape(&schema, call);
        let mut run = (inst, schema, source);
        if source.raise != Fact::No {
            let report_id = self.object_id_of(run.1.object as u32)? as i32;
            let assumed = source.raise == Fact::Assumed;
            if let Some(new_id) = self.raise_static_substitute(report_id, SAVE_AS, parameters, assumed)? {
                let (i, s) = self.report_by_number(id, Some(&Value::Integer(new_id)))?;
                dependency_items::require_pinned_entry(s.report(), pinned)?;
                let target_shape = self.static_save_shape(&s, call);
                match swap_fact(format, source, target_shape) {
                    Fact::Pinned => {}
                    Fact::Assumed => assume(Assumption::SubstituteReportEveryLayout),
                    Fact::No => {
                        return unsupported(format!(
                            "SubstituteReport set report {new_id} \"{}\" for a {format} SaveAs of \"{}\" (not measured)",
                            s.name(),
                            run.1.name()
                        ));
                    }
                }
                run = (i, s, target_shape);
            }
        }
        let (inst, schema, ran) = run;
        let document_ready = call.format == "Xml"
            && call.stream
            && ran.raise != Fact::No
            && ran.source != Source::ProcessingOnly
            && self.reporting_subscribed("ondocumentready");
        if document_ready && ran.raise == Fact::Assumed {
            self.mark_if_seen("ondocumentready", "onafterdocumentready");
        }
        Ok((inst, schema, document_ready))
    }

    /// Whether an Xml `SaveAs` to a stream on a report variable raises OnDocumentReady after the dataset (it raises no
    /// SubstituteReport). Pinned for a report with an RDLC layout without a record, with or without parameters
    /// (events/platform-triggers/PeVTests.al:688 `saveas var xml` `OnDocumentReady(69860,in=No);`;
    /// ReportEventsMoreCallForms.al:112-113 `saveas var params xml`). Measured by the probe of
    /// `substitute-report-every-layout`: a report with no layout, without parameters and record. Not for any other.
    pub(super) fn variable_save_document_ready(
        &self,
        schema: &Schema,
        format: &str,
        parameters: &str,
        record_ref: Option<&Value>,
        target: &SaveTarget,
    ) -> bool {
        if format != "Xml" || !matches!(target, SaveTarget::Stream(_)) || record_ref.is_some() {
            return false;
        }
        if !self.reporting_subscribed("ondocumentready") {
            return false;
        }
        match source_of(schema.report()) {
            Source::Rdlc => true,
            Source::NoLayout if parameters.is_empty() => {
                self.mark_if_seen("ondocumentready", "onafterdocumentready");
                true
            }
            _ => false,
        }
    }

    /// `Report.Print(Number, '')` of a processing-only report that declares UseSystemPrinter: raises SubstituteReport,
    /// RunMode Print, and answers the report that runs. Measured by the probe of `substitute-report-every-layout`
    /// (`Sub(Id,Print,in=-1)`, a report a subscriber sets runs instead). A report a subscriber sets that does not run as
    /// Execute (processing-only, UseSystemPrinter) is refused.
    pub(super) fn print_substitute(&mut self, number: Option<&Value>) -> Result<Option<Value>, Signal> {
        let Some(Value::Integer(n)) = number else {
            return Ok(None);
        };
        let Some(new_id) = self.raise_static_substitute(*n, PRINT, "", true)? else {
            return Ok(None);
        };
        let new = Value::Integer(new_id);
        if !self.report_print_runs_as_execute(Some(&new)) {
            return unsupported(format!(
                "SubstituteReport set report {new_id} for a Report.Print: only a processing-only report that declares \
                 UseSystemPrinter is measured"
            ));
        }
        Ok(Some(new))
    }

    /// Raises SubstituteReport for a static call on the report id `number` when something subscribes to it, and answers the
    /// report id a subscriber set in its place, if it set another one (Run, RunModal and Execute: their shapes are pinned).
    pub(super) fn substitute_static(
        &mut self,
        number: Option<&Value>,
        run_mode: i32,
        xml: &str,
    ) -> Result<Option<Value>, Signal> {
        let Some(Value::Integer(n)) = number else {
            return Ok(None);
        };
        Ok(self
            .raise_static_substitute(*n, run_mode, xml, false)?
            .map(Value::Integer))
    }

    /// Raises SubstituteReport for `report_id` when something subscribes to it, the parameters as RequestPageXml
    /// (Y14ReportSubstitute.al:389 `xmlLen=155`), and answers the report id a subscriber set, if another one. `assumed`: the
    /// shape rests on the probe; the run marks the assumption when it can differ (`mark_if_seen`).
    fn raise_static_substitute(
        &mut self,
        report_id: i32,
        run_mode: i32,
        xml: &str,
        assumed: bool,
    ) -> Result<Option<i32>, Signal> {
        if !self.reporting_subscribed("substitutereport") {
            return Ok(None);
        }
        let new = self.raise_substitute(report_id, run_mode, Value::Text(xml.to_string().into()))?;
        let swapped = (new != -1 && new != report_id).then_some(new);
        if assumed && swapped.is_some() {
            assume(Assumption::SubstituteReportEveryLayout);
        } else if assumed {
            self.mark_if_seen("substitutereport", "onaftersubstitutereport");
        }
        Ok(swapped)
    }

    /// Raises `SubstituteReport(ReportId, RunMode, RequestPageXml, RecordRef, var NewReportId)` with an unopened RecordRef and
    /// NewReportId -1 on entry, and answers NewReportId as the subscribers left it.
    pub(super) fn raise_substitute(
        &mut self,
        report_id: i32,
        run_mode: i32,
        request_page_xml: Value,
    ) -> Result<i32, Signal> {
        let members: std::sync::Arc<[String]> = ["Normal", "ParametersOnly", "Execute", "Print", "SaveAs", "RunModal"]
            .iter()
            .map(|m| m.to_string())
            .collect();
        let names: Vec<String> = ["ReportId", "RunMode", "RequestPageXml", "RecordRef", "NewReportId"]
            .iter()
            .map(|n| n.to_string())
            .collect();
        let mut args = vec![
            Value::Integer(report_id),
            Value::Option(run_mode, members),
            request_page_xml,
            Value::Library(
                "RecordRef".into(),
                Rc::new(RefCell::new(al_builtins::value::LibraryValue::Empty)),
            ),
            Value::Integer(-1),
        ];
        let call = crate::dispatch::EventCall {
            object: crate::events::REPORTING_TRIGGERS,
            event: "substitutereport",
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise(&call, &mut args)?;
        match args[4] {
            Value::Integer(n) => Ok(n),
            ref other => unsupported(format!("SubstituteReport set NewReportId to {}", other.describe())),
        }
    }

    /// Raises `OnDocumentReady(ObjectId, ObjectPayload, DocumentStream, var TargetStream, var Success)` once the Xml
    /// dataset is made, and answers what a subscriber that set Success wrote to TargetStream: SaveAs saves that instead of
    /// the dataset (PeVTests.al:513). ObjectId is the report that ran (PeVTests.al:483) and Success is false on entry
    /// (:432). Not pinned, and refused: a use of ObjectPayload, a read of DocumentStream, and a TargetStream written
    /// without Success.
    pub(super) fn raise_document_ready(&mut self, schema: &Schema) -> Result<Option<Vec<u8>>, Signal> {
        use al_builtins::stream::{Encoding, InState};
        use al_builtins::value::LibraryValue;
        let stream = |name: &str, v: LibraryValue| Value::Library(name.into(), Rc::new(RefCell::new(v)));
        let document = al_builtins::stream::new_blob();
        document.borrow_mut().render_pending = Some(schema.name().into());
        let output = al_builtins::stream::new_blob();
        let names: Vec<String> = ["ObjectId", "ObjectPayload", "DocumentStream", "TargetStream", "Success"]
            .iter()
            .map(|n| n.to_string())
            .collect();
        let source = LibraryValue::InStream(InState::live(document, Encoding::Utf8));
        let target = LibraryValue::out_stream(output.clone(), Encoding::Utf8);
        let mut args = vec![
            Value::Integer(self.object_id_of(schema.object as u32)? as i32),
            al_builtins::json::unpinned_object("the ObjectPayload of OnDocumentReady is not pinned"),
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
            Value::Boolean(false) if !written => Ok(None),
            _ => unsupported(format!(
                "OnDocumentReady of report \"{}\": a subscriber wrote TargetStream without setting Success (not pinned)",
                schema.name()
            )),
        }
    }

    pub(super) fn reporting_subscribed(&self, event: &str) -> bool {
        self.engine
            .events
            .is_subscribed(crate::events::REPORTING_TRIGGERS, event)
    }

    /// Marks `substitute-report-every-layout` when `event` of Reporting Triggers has a subscriber other than Base
    /// Application's ReportManagement, or ReportManagement's `after` event has one: only then can a run of a shape the probe
    /// measures differ from one that does not raise the event.
    fn mark_if_seen(&self, event: &str, after: &str) {
        let events = &self.engine.events;
        let report_management = self.report_management_object();
        let key = (crate::events::REPORTING_TRIGGERS, event.to_string());
        let other = events
            .subscribers_at(key.0, event)
            .is_some_and(|list| list.iter().any(|s| Some(s.object) != report_management));
        let after = report_management.is_some_and(|o| events.is_subscribed(o, after));
        if other || after || events.missing.contains_key(&key) {
            assume(Assumption::SubstituteReportEveryLayout);
        }
    }
}

/// Whether the report `target` a subscriber set for a static SaveAs of `source` as `format` runs (see `static_save_start`).
fn swap_fact(format: &str, source: Shape, target: Shape) -> Fact {
    let xml = format == "Xml";
    if xml && source.source == Source::Rdlc && target.source == Source::Rdlc && source.raise == Fact::Pinned {
        return Fact::Pinned;
    }
    if xml && source.source == Source::ProcessingOnly && source.raise == Fact::Pinned {
        return Fact::Pinned;
    }
    if source.measured && target.raise != Fact::No {
        return Fact::Assumed;
    }
    Fact::No
}

/// `Report.SaveAs` and `Report.Print` facts the shapes read, without a session.
#[cfg(test)]
mod tests {
    use super::*;

    fn shape(source: Source, raise: Fact, measured: bool) -> Shape {
        Shape {
            source,
            raise,
            measured,
        }
    }

    #[test]
    fn a_swap_from_a_shape_no_pin_and_no_probe_measures_is_refused() {
        // An RDLC Xml SaveAs with parameters (pinned) to a report with no layout: neither PeVTests.al:688 nor the probe.
        let source = shape(Source::Rdlc, Fact::Pinned, false);
        let target = shape(Source::NoLayout, Fact::No, false);
        assert_eq!(swap_fact("Xml", source, target), Fact::No);
        // An Html SaveAs with parameters of an RDLC layout (pinned raise) to any report.
        let target = shape(Source::Word, Fact::Pinned, false);
        assert_eq!(swap_fact("Html", source, target), Fact::No);
    }

    #[test]
    fn a_swap_the_pins_or_the_probe_measure_runs() {
        let rdlc = shape(Source::Rdlc, Fact::Pinned, true);
        assert_eq!(swap_fact("Xml", rdlc, rdlc), Fact::Pinned);
        let none = shape(Source::NoLayout, Fact::Assumed, true);
        assert_eq!(swap_fact("Xml", rdlc, none), Fact::Assumed);
        assert_eq!(swap_fact("Pdf", none, rdlc), Fact::Assumed);
        let proc_only = shape(Source::ProcessingOnly, Fact::Pinned, false);
        assert_eq!(swap_fact("Xml", proc_only, none), Fact::Pinned);
    }
}
