//! `OnPreRendering(var RenderingPayload: JsonObject)` of a report and its reportextensions: which triggers run, what each
//! one gets, and what Business Central does with the payload they leave.
//!
//! The report's trigger runs first, then the extensions' in their run order, once the data items are done and before
//! `OnPostReport`; all share one payload, empty at the start (corpus:"LT RptPreRender Xml"/P195_SaveAsXml_PreRenderingOrder,
//! corpus:"LT CH Report Leads"/Order_SaveAsXml_BaseAndExtension, corpus:"LT AB Tests"/RenderPlainExtensionSaveAsPdf).
//! The payload is read once, after the last of them; one it cannot read raises before `OnPostReport`, with every output format
//! and `Run` (corpus:"LT AB Tests"/RenderSaveAsXml, RenderSaveAsPdf, RenderRunWithoutOutput).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::json::{JsonNode, Scalar};
use al_builtins::value::{LibraryValue, Value};

use super::{Run, Session, Signal, unsupported};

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
    /// A member name that is not one of [`MEMBERS`], or a value of the wrong type.
    Rejected,
    Unmeasured,
}

impl Session {
    /// Runs the `OnPreRendering` triggers of the run and applies their payload. `dataset` is a run that writes the dataset.
    pub(super) fn report_pre_rendering(&mut self, run: &Run, base: Option<usize>) -> Result<(), Signal> {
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
            return Ok(());
        }
        let mut payload = Value::Library("JsonObject".into(), Default::default());
        for (object, inst, routine) in triggers {
            let (_, mut args) = self.call(object, routine, inst, vec![payload.clone()])?;
            if let Some(left) = args.pop() {
                payload = left;
            }
        }
        // The order of several extensions' triggers and the payload they share.
        if by_extensions > 1 {
            assume(Assumption::ReportRenderingPayload);
        }
        match verdict(&payload) {
            Verdict::Empty => Ok(()),
            Verdict::Rejected => {
                // Pinned: a member of another name from an extension (corpus:"LT AB Tests"/RenderSaveAsXml).
                if !unknown_member_only(&payload) {
                    assume(Assumption::ReportRenderingPayload);
                }
                Err(al_builtins::json::rendering_payload_unreadable())
            }
            Verdict::Accepted if run.dataset && by_extensions > 0 => {
                assume(Assumption::ReportRenderingPayload);
                Ok(())
            }
            // A report whose own trigger alone runs keeps running without reading an accepted or unmeasured payload, as before
            // this rule (no flag, no refusal). With an extension's trigger, one no cell measured or one a rendering would merge
            // into its output refuses.
            Verdict::Accepted | Verdict::Unmeasured if by_extensions == 0 => Ok(()),
            Verdict::Accepted => unsupported(
                "a RenderingPayload from OnPreRendering in a run that renders (the output it changes is not produced)",
            ),
            Verdict::Unmeasured => unsupported("a RenderingPayload from OnPreRendering with a value no test measured"),
        }
    }
}

fn members(payload: &Value) -> Option<Vec<(String, al_builtins::json::Handle)>> {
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

/// The JSON shapes the cells set a member to.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Shape {
    Text,
    Integer,
    Null,
    EmptyArray,
    TextArray,
    IntegerArray,
    EmptyObject,
    UserAndAdmin,
    OtherObject,
    Other,
}

fn shape(value: &al_builtins::json::Handle) -> Shape {
    let LibraryValue::Json(c) = &*value.borrow() else {
        return Shape::Other;
    };
    if c.unpinned.is_some() || c.unassigned_null {
        return Shape::Other;
    }
    match &c.node {
        JsonNode::Scalar(Scalar::Val(Value::Text(_))) => Shape::Text,
        JsonNode::Scalar(Scalar::Val(Value::Integer(_))) => Shape::Integer,
        JsonNode::Scalar(Scalar::Null) => Shape::Null,
        JsonNode::Array(items) => {
            let items: Vec<Shape> = items.iter().map(shape).collect();
            match items.as_slice() {
                [] => Shape::EmptyArray,
                i if i.iter().all(|s| *s == Shape::Text) => Shape::TextArray,
                i if i.iter().all(|s| *s == Shape::Integer) => Shape::IntegerArray,
                _ => Shape::Other,
            }
        }
        JsonNode::Object(m) => {
            let text = |name: &str| m.iter().any(|(n, v)| n == name && shape(v) == Shape::Text);
            match m.len() {
                0 => Shape::EmptyObject,
                2 if text("user") && text("admin") => Shape::UserAndAdmin,
                _ if m.iter().all(|(n, _)| n != "user" && n != "admin") => Shape::OtherObject,
                _ => Shape::Other,
            }
        }
        _ => Shape::Other,
    }
}

fn member(name: &str, value: &al_builtins::json::Handle) -> Verdict {
    use Shape as S;
    use Verdict::{Accepted, Rejected, Unmeasured};
    if !MEMBERS.contains(&name) {
        return Rejected;
    }
    match (name, shape(value)) {
        ("version", S::Text)
        | ("saveformat", S::Integer)
        | ("primaryDocument", S::Text)
        | ("attachments", S::EmptyArray)
        | ("additionalDocuments", S::EmptyArray | S::TextArray | S::Null)
        | ("protection", S::EmptyObject | S::UserAndAdmin) => Accepted,
        ("version", S::Integer)
        | ("saveformat", S::Text)
        | ("primaryDocument", S::Integer)
        | ("attachments", S::Text | S::TextArray)
        | ("additionalDocuments", S::Text | S::IntegerArray)
        | ("protection", S::Text | S::OtherObject) => Rejected,
        _ => Unmeasured,
    }
}
