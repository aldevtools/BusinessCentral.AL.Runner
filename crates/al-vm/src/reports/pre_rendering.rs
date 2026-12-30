//! `OnPreRendering(var RenderingPayload: JsonObject)` of a report and its reportextensions: which triggers run, what each
//! one gets, and what Business Central does with the payload they leave.
//!
//! The report's trigger runs first, then the extensions' in their run order, once the data items are done and before
//! `OnPostReport`; all share one payload, empty at the start (corpus:"LT RptPreRender Xml"/P195_SaveAsXml_PreRenderingOrder,
//! corpus:"LT CH Report Leads"/Order_SaveAsXml_BaseAndExtension, corpus:"LT AB Tests"/RenderPlainExtensionSaveAsPdf).
//! The payload is read once, after the last of them; one it cannot read raises before `OnPostReport`, with every output format
//! and `Run` (corpus:"LT AB Tests"/RenderSaveAsXml, RenderSaveAsPdf, RenderRunWithoutOutput).
//!
//! What is read, and what `CurrReport.Quit`, `Break` and `Skip` do in these triggers, is assumption
//! `report-rendering-payload`; a `SaveAs` of the raised error is `save_trigger_error.rs`.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::json::{Handle, JsonNode, Scalar, node_handle};
use al_builtins::value::{LibraryValue, Value};

use super::pdf_attachments::{self, Reading};
use super::{Flow, Run, Session, Signal, TrigKind, unsupported};
use crate::reports::Inst;

/// The members of Business Central's rendering payload. A payload with any other member name raises (names are case-sensitive).
const MEMBERS: [&str; 6] = [
    "version",
    "saveformat",
    "primaryDocument",
    "attachments",
    "additionalDocuments",
    "protection",
];

/// The names of Business Central's `saveformat` and attachment `relationship` enums (System Application enums 3109 and 3110).
const SAVE_FORMATS: [&str; 3] = ["default", "pdfa3b", "einvoice"];
pub(super) const RELATIONSHIPS: [&str; 5] = ["data", "source", "alternative", "supplement", "unspecified"];

/// What Business Central does with a payload a trigger left.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Verdict {
    Empty,
    /// Members that are all read; the dataset of `SaveAs(Xml)` is written as without them.
    Accepted,
    /// A member name that is not one of [`MEMBERS`], or a value Business Central cannot read.
    Rejected,
    /// An attachment that is null: Business Central ends in a CLR exception that no AL code catches.
    Crashes,
    Unmeasured,
}

impl Session {
    /// Runs the `OnPreRendering` triggers of the run and applies their payload. `true`: `CurrReport.Quit` ended the report.
    pub(super) fn report_pre_rendering(&mut self, run: &Run, base: Option<usize>) -> Result<bool, Signal> {
        let extensions: Vec<(usize, _, usize)> = (0..run.exts.len())
            .filter_map(|k| {
                let r = run.ext_ir(k)?.on_pre_rendering?;
                let (inst, e) = &run.exts[k];
                Some((*e, inst.clone(), r))
            })
            .collect();
        let by_extensions = extensions.len();
        let triggers: Vec<(usize, _, usize)> = base
            .map(|r| (run.object, run.base.clone(), r))
            .into_iter()
            .chain(extensions)
            .collect();
        if triggers.is_empty() {
            return Ok(false);
        }
        let mut payload = Value::Library("JsonObject".into(), Default::default());
        for (object, inst, routine) in triggers {
            let Some(left) = self.pre_rendering_call(object, routine, inst, payload.clone())? else {
                return Ok(true);
            };
            payload = left;
        }
        // The order of several extensions' triggers and the payload they share.
        if by_extensions > 1 {
            assume(Assumption::ReportRenderingPayload);
        }
        let verdict = verdict(&payload);
        // Only the run that saves has files. A `Run` or `RunModal` inside it sees the same `Dataset`, and its payload says
        // nothing about that PDF.
        let saves = self
            .report
            .dataset
            .as_ref()
            .is_some_and(|d| run.dataset && d.attachments_measured);
        if saves && !matches!(verdict, Verdict::Rejected | Verdict::Crashes) {
            let known = match pdf_attachments::read(self, &payload) {
                Reading::Known(list) => Some(list),
                Reading::Refused(text) if !self.report.dataset.as_ref().is_some_and(|d| d.answer_used) => {
                    return pdf_attachments::refuse(text);
                }
                // What a save with its answer used does with a refused payload was not measured: the save goes on, as before.
                Reading::Refused(_) | Reading::Unmeasured => None,
            };
            if let Some(d) = self.report.dataset.as_mut() {
                d.attachments = known;
            }
        }
        match verdict {
            Verdict::Empty => {}
            Verdict::Crashes => {
                return unsupported(
                    "an attachment that is null in the RenderingPayload (Business Central ends in a CLR exception)",
                );
            }
            Verdict::Rejected => {
                // Pinned: a member of another name from an extension (corpus:"LT AB Tests"/RenderSaveAsXml).
                if !unknown_member_only(&payload) {
                    assume(Assumption::ReportRenderingPayload);
                }
                return Err(al_builtins::json::rendering_payload_unreadable());
            }
            // A report whose own trigger alone runs keeps running without reading an accepted or unmeasured payload, as before
            // this rule (no flag, no refusal).
            Verdict::Accepted | Verdict::Unmeasured if by_extensions == 0 => {}
            Verdict::Accepted => {
                let save = self.report.dataset.as_ref();
                if save.is_some_and(|d| d.pdf) && attaches_an_object(&payload) {
                    if save.is_some_and(|d| run.dataset && d.attachments.is_some()) {
                        assume(Assumption::ReportPdfAttachments);
                        assume(Assumption::ReportRenderingPayload);
                        return Ok(false);
                    }
                    return unsupported(
                        "an attachment object in the RenderingPayload of a PDF (Business Central raises an error naming a \
                         path on its server)",
                    );
                }
                let processing_only = self.engine.program.objects[run.object]
                    .report
                    .as_ref()
                    .is_some_and(|r| r.processing_only);
                if !run.dataset && !processing_only {
                    return unsupported(
                        "a RenderingPayload from OnPreRendering in a Run that renders (the output it changes is not produced)",
                    );
                }
                assume(Assumption::ReportRenderingPayload);
            }
            Verdict::Unmeasured => {
                return unsupported("a RenderingPayload from OnPreRendering with a value no test measured");
            }
        }
        Ok(false)
    }

    /// Flags a builtin whose answer in `OnPreRendering` no pinned test shows.
    pub(super) fn assume_in_pre_rendering(&self, kind: Option<TrigKind>) {
        if kind == Some(TrigKind::PreRendering) {
            assume(Assumption::ReportRenderingPayload);
        }
    }

    /// What `SaveAs` answers when `CurrReport.Quit` ended the run of `inst`. A `Quit` in `OnPreRendering` answers false with
    /// nothing written and no error (`report-rendering-payload`); any other is refused. Clears the mark.
    pub(super) fn quit_during_save(&mut self, inst: &Inst) -> Result<Value, Signal> {
        let quit = self.report.quit_at_pre_rendering.take();
        if quit.is_some_and(|w| w.upgrade().is_some_and(|i| std::rc::Rc::ptr_eq(&i, inst))) {
            return Ok(Value::Boolean(false));
        }
        unsupported("CurrReport.Quit during a SaveAs (what the dataset holds is not pinned)")
    }

    /// One `OnPreRendering` trigger: the payload it leaves, or `None` when it quit the report. `CurrReport.Break` and `Skip`
    /// act on the trigger of an outer report that runs this one (`OnPreReport`, `OnAfterGetRecord`); with none, Business
    /// Central ends in a CLR exception that no AL code catches.
    fn pre_rendering_call(
        &mut self,
        object: usize,
        routine: usize,
        inst: Inst,
        payload: Value,
    ) -> Result<Option<Value>, Signal> {
        let outer = self
            .report
            .report_trigger
            .replace((self.depth + 1, TrigKind::PreRendering));
        let outer_flow = self.report.report_flow.take();
        let owner = self.enter_trigger(&inst);
        let r = self.call(object, routine, inst, vec![payload.clone()]);
        self.leave_trigger(owner);
        self.report.report_trigger = outer;
        self.report.flow_unwind = None;
        let flow = std::mem::replace(&mut self.report.report_flow, outer_flow);
        let (_, mut args) = r?;
        let Some(flow) = flow else {
            return Ok(Some(args.pop().unwrap_or(payload)));
        };
        assume(Assumption::ReportRenderingPayload);
        match (flow, outer) {
            (Flow::Quit, _) => Ok(None),
            (flow, Some((depth, TrigKind::Pre | TrigKind::Row))) => {
                self.report.report_flow = Some(flow);
                self.report.flow_unwind = Some(depth);
                Err(Signal::Exit(None))
            }
            (flow, _) => unsupported(format!(
                "CurrReport.{} in OnPreRendering with no report trigger of an outer report to act on (Business Central \
                 ends in a CLR exception)",
                if flow == Flow::Break { "Break" } else { "Skip" }
            )),
        }
    }
}

pub(super) fn members(payload: &Value) -> Option<Vec<(String, Handle)>> {
    let Value::Library(_, h) = payload else {
        return None;
    };
    match &*node_handle(h).borrow() {
        LibraryValue::Empty => Some(Vec::new()),
        LibraryValue::Json(c) if c.unpinned.is_none() => match &c.node {
            JsonNode::Object(m) => Some(m.clone()),
            _ => None,
        },
        _ => None,
    }
}

fn unknown_member_only(payload: &Value) -> bool {
    members(payload).is_some_and(|m| m.iter().all(|(name, _)| !MEMBERS.contains(&name.as_str())))
}

fn attaches_an_object(payload: &Value) -> bool {
    members(payload).is_some_and(|m| {
        m.iter()
            .any(|(name, value)| name == "attachments" && matches!(kind(value), Kind::Array(i) if !i.is_empty()))
    })
}

fn verdict(payload: &Value) -> Verdict {
    let Some(members) = members(payload) else {
        return Verdict::Unmeasured;
    };
    if members.is_empty() {
        return Verdict::Empty;
    }
    combine(members.iter().map(|(name, value)| member(name, value)))
}

/// The verdict of several values of one payload. A null attachment next to a value Business Central cannot read is
/// [`Verdict::Unmeasured`]: which of the two errors comes first was not observed.
fn combine(each: impl Iterator<Item = Verdict>) -> Verdict {
    let each: Vec<Verdict> = each.collect();
    let has = |v| each.contains(&v);
    match (has(Verdict::Crashes), has(Verdict::Rejected), has(Verdict::Unmeasured)) {
        (true, false, false) => Verdict::Crashes,
        (true, _, _) => Verdict::Unmeasured,
        (false, true, _) => Verdict::Rejected,
        (false, false, true) => Verdict::Unmeasured,
        (false, false, false) => Verdict::Accepted,
    }
}

/// The JSON type of a value, as far as the payload's rules tell them apart.
pub(super) enum Kind {
    Text(String),
    Integer(i64),
    /// A Decimal, whole or not.
    Decimal,
    Boolean,
    Null,
    Array(Vec<Kind>),
    Object(Vec<(String, Kind)>),
    /// Unpinned, never assigned, or a value of another AL type.
    Other,
}

impl Kind {
    fn holds_other(&self) -> bool {
        match self {
            Kind::Other => true,
            Kind::Array(items) => items.iter().any(Kind::holds_other),
            Kind::Object(m) => m.iter().any(|(_, v)| v.holds_other()),
            _ => false,
        }
    }
}

pub(super) fn kind(value: &Handle) -> Kind {
    let LibraryValue::Json(c) = &*value.borrow() else {
        return Kind::Other;
    };
    if c.unpinned.is_some() || c.unassigned_null {
        return Kind::Other;
    }
    match &c.node {
        JsonNode::Scalar(Scalar::Val(v)) => match v {
            Value::Text(t) => Kind::Text(t.to_string()),
            // A number read from text is a BigInteger, one added by AL is an Integer.
            Value::Integer(i) => Kind::Integer(i64::from(*i)),
            Value::BigInteger(i) => Kind::Integer(*i),
            Value::Decimal(_) => Kind::Decimal,
            Value::Boolean(_) => Kind::Boolean,
            _ => Kind::Other,
        },
        JsonNode::Scalar(Scalar::Null) => Kind::Null,
        JsonNode::Array(items) => Kind::Array(items.iter().map(kind).collect()),
        JsonNode::Object(m) => Kind::Object(m.iter().map(|(n, v)| (n.clone(), kind(v))).collect()),
        _ => Kind::Other,
    }
}

/// A member Business Central reads as a string.
fn string(k: &Kind) -> Verdict {
    match k {
        Kind::Text(_) | Kind::Null => Verdict::Accepted,
        _ => Verdict::Rejected,
    }
}

/// A member Business Central reads as an enum: a 32-bit integer, as a number or as text, or a comma-separated list of names
/// in any letter case, spaces around each part and one trailing comma allowed. A Decimal raises, a whole one too, and so
/// does a number in a list (corpus-pr2623:"PRV Value Tests"/Matrix_X_format, the Numbers_ procedures).
fn enumeration(k: &Kind, names: &[&str]) -> Verdict {
    let fits = |ok: bool| if ok { Verdict::Accepted } else { Verdict::Rejected };
    match k {
        Kind::Integer(i) => fits(i32::try_from(*i).is_ok()),
        Kind::Text(t) => {
            if t.trim().parse::<i32>().is_ok() {
                return Verdict::Accepted;
            }
            let mut parts: Vec<&str> = t.split(',').map(str::trim).collect();
            if parts.len() > 1 && parts.last() == Some(&"") {
                parts.pop();
            }
            if parts.len() > 1 && parts.contains(&"") {
                return Verdict::Unmeasured;
            }
            fits(parts.iter().all(|p| names.iter().any(|n| p.eq_ignore_ascii_case(n))))
        }
        _ => Verdict::Rejected,
    }
}

/// One item of `attachments`.
fn attachment(item: &Kind) -> Verdict {
    match item {
        Kind::Null => Verdict::Crashes,
        Kind::Object(m) => combine(m.iter().map(|(name, v)| match name.as_str() {
            "name" | "description" | "mimetype" | "filename" => string(v),
            "relationship" => enumeration(v, &RELATIONSHIPS),
            _ => Verdict::Rejected,
        })),
        _ => Verdict::Rejected,
    }
}

/// Which values Business Central reads and which make the payload unreadable: the one table of assumption
/// `report-rendering-payload`, point (2). Names are case-sensitive. A value holding [`Kind::Other`] is
/// [`Verdict::Unmeasured`].
fn member(name: &str, value: &Handle) -> Verdict {
    use Kind as K;
    use Verdict::{Accepted, Rejected};
    if !MEMBERS.contains(&name) {
        return Rejected;
    }
    let value = kind(value);
    if value.holds_other() {
        return Verdict::Unmeasured;
    }
    match (name, value) {
        ("version" | "primaryDocument", v) => string(&v),
        ("saveformat", v) => enumeration(&v, &SAVE_FORMATS),
        ("attachments" | "additionalDocuments" | "protection", K::Null) => Accepted,
        ("attachments", K::Array(items)) => combine(items.iter().map(attachment)),
        ("additionalDocuments", K::Array(items)) => combine(items.iter().map(string)),
        ("protection", K::Object(m)) => combine(m.iter().map(|(name, v)| match name.as_str() {
            "user" | "admin" => string(v),
            _ => Rejected,
        })),
        _ => Rejected,
    }
}
