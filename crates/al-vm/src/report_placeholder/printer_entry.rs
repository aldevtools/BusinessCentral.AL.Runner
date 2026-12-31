//! What BC says about a printer a subscriber to `SetupPrinters` added in a run: the check of its payload (assumption
//! `report-run-without-output`, corpus PR 3144). Every payload has the shape of a measured one, or is [`Entry::Open`].
//!
//! Entry point: `check`, which `run_events.rs` asks for each entry in the order of the dictionary.

use al_builtins::json::{Handle, JsonNode, Scalar, is_empty_object, node_handle};
use al_builtins::native::{AlError, UNPINNED_ERROR};
use al_builtins::value::{LibraryValue, Value};

/// The outcome of one entry.
pub(super) enum Entry {
    /// The run goes on as without the entry.
    Fine,
    /// The run ends with this error, right after `SetupPrinters`.
    Fails(Box<AlError>),
    /// No cell has such a payload.
    Open,
}

/// The paper sources and paper kinds of the measured trays.
const SOURCES: [&str; 3] = ["AutomaticFeed", "Upper", "Lower"];
const KINDS: [&str; 3] = ["A4", "Letter", "A5"];

/// The payload is `{"version": .., "papertrays": [..]}`: both members, then the version, then a tray.
pub(super) fn check(payload: &Value) -> Entry {
    if is_empty_object(payload) {
        return malformed();
    }
    let Value::Library(_, cell) = payload else {
        return Entry::Open;
    };
    let node = node_handle(cell);
    let node = node.borrow();
    let Some(members) = object(&node) else {
        return Entry::Open;
    };
    let known = |key: &str| matches!(key, "version" | "papertrays");
    if !members.iter().all(|(key, _)| known(key)) {
        return Entry::Open;
    }
    let version = member(members, "version").map(whole_number);
    let trays = member(members, "papertrays").map(measured_trays);
    match (version, trays) {
        (None, Some(Some(1..))) | (Some(Some(1)), None) => malformed(),
        (Some(Some(1)), Some(Some(0))) => fails(
            "The printer '<redacted>' is missing a setup for paper trays in the payload. Please provide the required \
             information and try again."
                .into(),
        ),
        (Some(Some(1)), Some(Some(_))) => Entry::Fine,
        (Some(Some(version)), Some(Some(1..))) => fails(format!(
            "The payload version '{version}' is not valid for the printer '<redacted>'. The version must be a positive \
             number not greater than 1. Please change the version and try again."
        )),
        _ => Entry::Open,
    }
}

/// `<redacted>` is what BC's own text says in place of the printer name.
fn malformed() -> Entry {
    fails(
        "The provided payload for printer '<redacted>' is not formatted correctly. Please update the payload and try again."
            .into(),
    )
}

/// The probe read the text and not the code.
fn fails(message: String) -> Entry {
    Entry::Fails(Box::new(AlError {
        message,
        code: UNPINNED_ERROR.into(),
        ..Default::default()
    }))
}

fn object(node: &LibraryValue) -> Option<&[(String, Handle)]> {
    match node {
        LibraryValue::Json(json) => match &json.node {
            JsonNode::Object(members) => Some(members),
            _ => None,
        },
        _ => None,
    }
}

fn member<'a>(members: &'a [(String, Handle)], name: &str) -> Option<&'a Handle> {
    members.iter().find(|(key, _)| key == name).map(|(_, value)| value)
}

fn whole_number(node: &Handle) -> Option<i64> {
    match &*node.borrow() {
        LibraryValue::Json(json) => match &json.node {
            JsonNode::Scalar(Scalar::Val(Value::Integer(n))) => Some((*n).into()),
            JsonNode::Scalar(Scalar::Val(Value::BigInteger(n))) => Some(*n),
            _ => None,
        },
        _ => None,
    }
}

/// How many trays the array has, when each is like a measured one.
fn measured_trays(node: &Handle) -> Option<usize> {
    match &*node.borrow() {
        LibraryValue::Json(json) => match &json.node {
            JsonNode::Array(trays) => trays.iter().all(measured_tray).then_some(trays.len()),
            _ => None,
        },
        _ => None,
    }
}

fn measured_tray(tray: &Handle) -> bool {
    let tray = tray.borrow();
    let Some(members) = object(&tray) else {
        return false;
    };
    let has = |name: &str, measured: &[&str]| {
        member(members, name).is_some_and(|value| match &*value.borrow() {
            LibraryValue::Json(json) => {
                matches!(&json.node, JsonNode::Scalar(Scalar::Val(Value::Text(text))) if measured.contains(&&**text))
            }
            _ => false,
        })
    };
    members.len() == 2 && has("papersourcekind", &SOURCES) && has("paperkind", &KINDS)
}
