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
use al_builtins::json::{Handle, JsonNode, Scalar};
use al_builtins::value::{LibraryValue, Value};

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

/// What Business Central does with a payload a trigger left.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Verdict {
    Empty,
    /// Members that are all read; the dataset of `SaveAs(Xml)` is written as without them.
    Accepted,
    /// A member name that is not one of [`MEMBERS`], or a value Business Central cannot read.
    Rejected,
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
        match verdict(&payload) {
            Verdict::Empty => {}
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
                let pdf = self.report.dataset.as_ref().is_some_and(|d| d.pdf);
                if pdf && attaches_an_object(&payload) {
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
        let r = self.call(object, routine, inst, vec![payload.clone()]);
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

fn members(payload: &Value) -> Option<Vec<(String, Handle)>> {
    let Value::Library(_, h) = payload else {
        return None;
    };
    match &*h.borrow() {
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
    let each: Vec<Verdict> = members.iter().map(|(name, value)| member(name, value)).collect();
    if each.contains(&Verdict::Rejected) {
        Verdict::Rejected
    } else if each.contains(&Verdict::Unmeasured) {
        Verdict::Unmeasured
    } else {
        Verdict::Accepted
    }
}

/// The JSON type of a value, as far as the payload's rules tell them apart.
enum Kind {
    Text,
    Integer,
    Null,
    Array(Vec<Kind>),
    Object(Vec<(String, Kind)>),
    Other,
}

fn kind(value: &Handle) -> Kind {
    let LibraryValue::Json(c) = &*value.borrow() else {
        return Kind::Other;
    };
    if c.unpinned.is_some() || c.unassigned_null {
        return Kind::Other;
    }
    match &c.node {
        JsonNode::Scalar(Scalar::Val(Value::Text(_))) => Kind::Text,
        // A number read from text is a BigInteger, one added by AL is an Integer.
        JsonNode::Scalar(Scalar::Val(Value::Integer(_) | Value::BigInteger(_))) => Kind::Integer,
        JsonNode::Scalar(Scalar::Null) => Kind::Null,
        JsonNode::Array(items) => Kind::Array(items.iter().map(kind).collect()),
        JsonNode::Object(m) => Kind::Object(m.iter().map(|(n, v)| (n.clone(), kind(v))).collect()),
        _ => Kind::Other,
    }
}

/// Which values Business Central reads and which make the payload unreadable: the one table of assumption
/// `report-rendering-payload`, point (2). Anything it does not name is [`Verdict::Unmeasured`].
fn member(name: &str, value: &Handle) -> Verdict {
    use Kind as K;
    use Verdict::{Accepted, Rejected, Unmeasured};
    if !MEMBERS.contains(&name) {
        return Rejected;
    }
    let text_or_null = |k: &Kind| matches!(k, K::Text | K::Null);
    match (name, kind(value)) {
        ("version" | "primaryDocument", K::Text | K::Null) | ("saveformat", K::Integer) => Accepted,
        ("version" | "primaryDocument", K::Integer) | ("saveformat", K::Text | K::Null) => Rejected,
        ("attachments", K::Array(items)) if items.iter().all(|i| matches!(i, K::Object(_))) => Accepted,
        ("attachments", K::Array(items)) if items.iter().any(|i| matches!(i, K::Text | K::Integer)) => Rejected,
        ("attachments", K::Text) => Rejected,
        ("additionalDocuments", K::Null) => Accepted,
        ("additionalDocuments", K::Text) => Rejected,
        ("additionalDocuments", K::Array(items)) => match items.iter().all(text_or_null) {
            true => Accepted,
            false => Rejected,
        },
        ("protection", K::Null) => Accepted,
        ("protection", K::Text) => Rejected,
        ("protection", K::Object(m)) => match m.iter().all(|(n, v)| (n == "user" || n == "admin") && text_or_null(v)) {
            true => Accepted,
            false => Rejected,
        },
        _ => Unmeasured,
    }
}
