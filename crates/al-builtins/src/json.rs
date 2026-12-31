//! JsonObject, JsonArray, JsonToken and JsonValue.
//!
//! All four AL types are handles onto the same node tree (corpus
//! corpus:"Test JsonToken": `JTok := JObj.AsToken(); JAsObj := JTok.AsObject()`
//! reach the object that was built). A node is an `Rc<RefCell<LibraryValue>>`;
//! containers hold their children as such handles, so a token obtained with
//! `Get` shares the child. Behaviour the corpus does not pin (error texts,
//! duplicate keys, out-of-range indexes) raises `Signal::Unsupported`.
//!
//! A variable's cell points at its node (`json/var.rs`): reach the node through `node_handle`, never through the cell.
//!
//! Entry points: `Handle`, `JsonCell`, `JsonNode`, `Scalar`.

use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, unsupported};
use crate::signature::Signature;
use crate::value::{LibraryValue, Value};
use rust_decimal::Decimal;
use std::borrow::Cow;
use std::cell::RefCell;
use std::rc::{Rc, Weak};

mod double;
mod filter;
mod parse;
pub use parse::object_from_text;
#[cfg(test)]
use parse::parse;
pub(crate) use parse::{ObjectRead, invalid_json, read_object};
use parse::{PResult, ParseError, Parser, ReadInto, Reader, parse_at, parse_by, parse_read_from};
mod read_stream;
pub(crate) mod resource;
mod search_eq;
mod unassigned_null;
pub(crate) use search_eq::list_search_equal;
mod read_string;
mod scalars;
mod tolerant;
use scalars::*;
mod text_number;
mod used_return;
mod var;
pub use var::{array_element_copy, is_empty_object, node_handle, partial_object, unpinned_object};
use var::{handle_of, handle_reading, object_on};
mod walk;
mod yaml;
use yaml::{read_from_yaml, write_to_yaml};

pub type Handle = Rc<RefCell<LibraryValue>>;

/// A node plus the container it is attached to (for `Path`).
#[derive(Debug)]
pub struct JsonCell {
    pub node: JsonNode,
    pub parent: Option<Weak<RefCell<LibraryValue>>>,
    /// A value whose content is not pinned: any use of it is refused with this text.
    pub unpinned: Option<&'static str>,
    /// The assumption the content of this node rests on (a member of `var::partial_object`): every read records it, also
    /// in a later test that kept the object or a token of it.
    pub assumed: Option<crate::assumptions::Assumption>,
    /// A null this runtime wrote, not an AL assignment; `search_eq` refuses it. Set, kept and cleared only by
    /// `unassigned_null`, which documents its lifecycle.
    pub unassigned_null: bool,
    /// A scalar a variable holds and a container took as it is (`var::note_added`, the owner).
    pub added_scalar: bool,
    /// A write moved one object off this node and left other objects on it, so what one of those reads here is only the
    /// model's result ([`var`]).
    pub left_behind: bool,
}

#[derive(Debug)]
pub enum JsonNode {
    Object(Vec<(String, Handle)>),
    Array(Vec<Handle>),
    Scalar(Scalar),
}

#[derive(Debug, Clone)]
pub enum Scalar {
    Null,
    Undefined,
    /// A typed AL value: Boolean, Integer, BigInteger, Byte, Decimal, Text, Code,
    /// Char, Date, Time, DateTime, Duration or Option.
    Val(Value),
    /// A number with a fraction or an exponent read from JSON text: BC holds it as a double. The Decimal is the number as it
    /// is written back; it parses back to the same double. Every reader reads that Decimal, except `AsDecimal`,
    /// which converts the double (`double.rs`). A Decimal set from AL is a `Val`.
    Double(Decimal),
    /// A number the way .NET writes it, when no AL value holds it: an exponent form, `-0.0`, an integer beyond a
    /// Decimal (corpus:"PA Json Contracts"/ExponentNumbers_ReadAndWrite). Written as it is; `AsDecimal` reads the double (`double.rs`).
    Raw(String),
    /// A double beyond the range of numbers (`Infinity`, `1e400`), written as the text `"Infinity"` or `"-Infinity"`
    /// (corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_1, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_2). Only writing it and asking its kind are
    /// pinned; every typed getter refuses.
    Infinite {
        negative: bool,
    },
}

impl Scalar {
    /// The AL value readers see: the one it was set from, or the Decimal a number read as a double is written as.
    fn al_value(&self) -> Option<Cow<'_, Value>> {
        match self {
            Scalar::Val(v) => Some(Cow::Borrowed(v)),
            Scalar::Double(d) => Some(Cow::Owned(Value::Decimal(*d))),
            Scalar::Null | Scalar::Undefined | Scalar::Raw(_) | Scalar::Infinite { .. } => None,
        }
    }
}

fn error(message: impl Into<String>, code: &str) -> Signal {
    Signal::Error(Box::new(crate::native::AlError {
        message: message.into(),
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

const RENDERING_PAYLOAD_CODE: &str = "ReportRendering:Json";

/// A report's rendering payload that Business Central cannot read
/// (corpus:"LT AB Tests"/RenderSaveAsPdf).
pub fn rendering_payload_unreadable() -> Signal {
    error(
        "Unable to deserialize report rendering payload.",
        RENDERING_PAYLOAD_CODE,
    )
}

/// Whether `e` is [`rendering_payload_unreadable`].
pub fn is_rendering_payload_unreadable(e: &crate::native::AlError) -> bool {
    e.code == RENDERING_PAYLOAD_CODE
}

/// A failed conversion, as .NET words it (corpus:"Probe Json Contracts"/JsonObject_Errors_TextAndCode).
fn conversion(from: &str, to: &str) -> Signal {
    error(format!("Unable to convert from {from} to {to}."), "Conversion")
}

const NAV_JSON_VALUE: &str = "Microsoft.Dynamics.Nav.Runtime.NavJsonValue";

fn new_handle(node: JsonNode) -> Handle {
    Rc::new(RefCell::new(LibraryValue::Json(JsonCell {
        node,
        parent: None,
        unpinned: None,
        assumed: None,
        unassigned_null: false,
        added_scalar: false,
        left_behind: false,
    })))
}

fn recv(r: Option<&mut Value>) -> Result<Handle, Signal> {
    match r {
        Some(v) => handle_of(v),
        None => unsupported("JSON method without a receiver"),
    }
}

/// The one way to the content of a node, so also a walk or a write of a container records what each member rests on.
fn with_node<T>(h: &Handle, f: impl FnOnce(&mut JsonNode) -> T) -> T {
    var::note_assumed(h);
    match &mut *h.borrow_mut() {
        LibraryValue::Json(c) => f(&mut c.node),
        _ => unreachable!("checked by handle_of"),
    }
}

fn kind_name(h: &Handle) -> &'static str {
    with_node(h, |n| match n {
        JsonNode::Object(_) => "an object",
        JsonNode::Array(_) => "an array",
        JsonNode::Scalar(_) => "a value",
    })
}

// ------------------------------------------------------------------ tree

fn deep_clone(h: &Handle) -> Handle {
    let node = with_node(h, |n| match n {
        JsonNode::Scalar(s) => JsonNode::Scalar(s.clone()),
        JsonNode::Object(kids) => JsonNode::Object(kids.iter().map(|(k, c)| (k.clone(), deep_clone(c))).collect()),
        JsonNode::Array(kids) => JsonNode::Array(kids.iter().map(deep_clone).collect()),
    });
    let out = new_handle(node);
    unassigned_null::copied(h, &out);
    if let (LibraryValue::Json(from), LibraryValue::Json(to)) = (&*h.borrow(), &mut *out.borrow_mut()) {
        to.assumed = from.assumed;
    }
    adopt_children(&out);
    out
}

fn adopt_children(h: &Handle) {
    let kids: Vec<Handle> = with_node(h, |n| match n {
        JsonNode::Object(k) => k.iter().map(|(_, c)| c.clone()).collect(),
        JsonNode::Array(k) => k.clone(),
        JsonNode::Scalar(_) => Vec::new(),
    });
    for k in kids {
        set_parent(&k, Some(h));
    }
}

fn set_parent(child: &Handle, parent: Option<&Handle>) {
    if let LibraryValue::Json(c) = &mut *child.borrow_mut() {
        c.parent = parent.map(Rc::downgrade);
    }
}

fn parent_of(h: &Handle) -> Option<Handle> {
    match &*h.borrow() {
        LibraryValue::Json(c) => c.parent.as_ref().and_then(Weak::upgrade),
        _ => None,
    }
}

/// Whether `maybe_ancestor` is `h` or one of its ancestors.
fn is_ancestor_or_self(maybe_ancestor: &Handle, h: &Handle) -> bool {
    let mut cur = Some(h.clone());
    while let Some(c) = cur {
        if Rc::ptr_eq(&c, maybe_ancestor) {
            return true;
        }
        cur = parent_of(&c);
    }
    false
}

/// The handle to store when `child` is added to `container`: the child itself when it is free, a deep copy when it already
/// belongs to a tree (or would form a cycle). A variable on the child is then on the member; a JsonValue set to another
/// value afterwards takes a node of its own and leaves the container as it was (`var::repoint`;
/// corpus:"PA Json Contracts"/ValueTypes_DurationTimeDateTime).
fn attachable(container: &Handle, child: Handle) -> Handle {
    if parent_of(&child).is_some() || is_ancestor_or_self(&child, container) {
        deep_clone(&child)
    } else {
        child
    }
}

fn guid_text(g: &[u8; 16]) -> String {
    let h: Vec<String> = g.iter().map(|b| format!("{b:02X}")).collect();
    format!(
        "{{{}-{}-{}-{}-{}}}",
        h[0..4].concat(),
        h[4..6].concat(),
        h[6..8].concat(),
        h[8..10].concat(),
        h[10..16].concat()
    )
}

/// A node for an `Add`/`SetValue` argument.
fn node_for(v: &Value) -> Result<Handle, Signal> {
    match v {
        Value::Library(..) => handle_of(v),
        Value::Boolean(_)
        | Value::Integer(_)
        | Value::BigInteger(_)
        | Value::Byte(_)
        | Value::Decimal(_)
        | Value::Text(_)
        | Value::Code(_)
        | Value::Char(_)
        | Value::Date(..)
        | Value::Time(_)
        | Value::DateTime(_)
        | Value::Duration(_)
        | Value::Option(..) => Ok(new_handle(JsonNode::Scalar(Scalar::Val(v.clone())))),
        // A Guid is stored as its text, braced and in upper case
        // (corpus:"Probe Json Contracts"/JsonObject_WriteTo_GuidIsBracedUpperCase).
        Value::Guid(g) => Ok(new_handle(JsonNode::Scalar(Scalar::Val(Value::Text(
            guid_text(g).into(),
        ))))),
        other => unsupported(format!("{} as a JSON value", other.describe())),
    }
}

fn attach(container: &Handle, child: Handle) -> Handle {
    let child = attachable(container, child);
    var::note_added(&child);
    set_parent(&child, Some(container));
    child
}

fn path_of(h: &Handle) -> String {
    let mut segs: Vec<String> = Vec::new();
    let mut cur = h.clone();
    while let Some(p) = parent_of(&cur) {
        let seg = with_node(&p, |n| match n {
            JsonNode::Object(kids) => kids.iter().find(|(_, c)| Rc::ptr_eq(c, &cur)).map(|(k, _)| {
                // An empty key adds nothing to the path (corpus:"LT P88 Object Path Yaml"/Path_SpecialKeys).
                if k.is_empty() {
                    String::new()
                } else if k.chars().all(|c| c.is_alphanumeric() || c == '_') {
                    format!(".{k}")
                } else {
                    format!("['{}']", k.replace('\'', "\\'"))
                }
            }),
            JsonNode::Array(kids) => kids.iter().position(|c| Rc::ptr_eq(c, &cur)).map(|i| format!("[{i}]")),
            JsonNode::Scalar(_) => None,
        });
        segs.push(seg.unwrap_or_default());
        cur = p;
    }
    let joined: String = segs.iter().rev().cloned().collect();
    joined.strip_prefix('.').map_or(joined.clone(), str::to_string)
}

// ---------------------------------------------------------------- writing

/// `s` as a JSON string literal, quoted and escaped the way `WriteTo` writes it.
pub fn string_literal(s: &str) -> String {
    let mut out = String::new();
    write_string(&mut out, s);
    out
}

fn write_string(out: &mut String, s: &str) {
    out.push('"');
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            '\u{8}' => out.push_str("\\b"),
            '\u{c}' => out.push_str("\\f"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            // The line and paragraph separators are written as escapes (corpus:"LT JsT WriteTo Streams"/UnicodeAndEscapes `line_sep`;
            // U+0085 and U+2029 follow Json.NET's list, not pinned).
            c @ ('\u{85}' | '\u{2028}' | '\u{2029}') => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
}

/// Writes a decimal into JSON text.
fn write_decimal(d: Decimal, out: &mut String) {
    // A decimal keeps its scale: 1.50 is written as 1.50
    // (corpus:"Probe Json Contracts"/JsonObject_WriteTo_IsCompactAndKeepsInsertionOrder).
    // A decimal beyond 18 significant digits is cut there (corpus:"PA Json Contracts"/WriteTo_NumberForms:
    // 12345678901234567890.0 is written 12345678901234567900.0).
    let digits = d.abs().mantissa().to_string().len();
    let text = if digits > 18 {
        // The zeros the cut leaves behind are not written (corpus:"LT JsT WriteTo Streams"/NumberFormattingInWriteTo, 12345678901234567900.0).
        let t = d.round_sf(18).unwrap_or(d).to_string();
        if t.contains('.') {
            t.trim_end_matches('0').trim_end_matches('.').to_string()
        } else {
            t
        }
    } else {
        d.to_string()
    };
    // A whole decimal is written with `.0` (corpus:"LT P101 Array Add"/P101_Add_Decimal: 0 is `0.0`).
    out.push_str(&text);
    if !text.contains('.') {
        out.push_str(".0");
    }
}

/// Compact JSON (no whitespace); the corpus only pins `{}`, `[]` and that keys appear quoted
/// (corpus:"Test Json Xml Deep Contracts", corpus:"Test JsonObject" JsonObject_WriteTo_SerializesJSON). An undefined value and an
/// infinite number are refused: only `WriteTo(Text)` (`write_to_text`) and `Format` (`write_text`) were measured with them.
pub(crate) fn write(h: &Handle, out: &mut String) -> Result<(), Signal> {
    write_by(h, out, Writer::Other)
}

/// Who writes a JSON text: an undefined value and an infinite number were measured in `WriteTo(Text)` and `Format` only.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Writer {
    /// `WriteTo(Text)` of a JsonObject, JsonArray, JsonValue or JsonToken.
    WriteToText,
    /// `Format` writes both alike (assumption `format-json-any-content`).
    Format,
    /// Every other writer: `WriteTo(OutStream)`, `GetText` of a container, `WriteToYaml`, `WriteWithSecretsTo`.
    Other,
}

impl Writer {
    /// Whether the text of an undefined value and of an infinite number is known for this writer.
    fn writes_undefined_and_infinite(self) -> bool {
        if self == Writer::Format {
            crate::assumptions::assume(crate::assumptions::Assumption::FormatJsonAnyContent);
        }
        self != Writer::Other
    }
}

/// The written text of an infinite number: .NET writes the double as a string.
pub(crate) fn infinite_text(negative: bool) -> &'static str {
    if negative { "\"-Infinity\"" } else { "\"Infinity\"" }
}

fn write_by(h: &Handle, out: &mut String, writer: Writer) -> Result<(), Signal> {
    enum Step {
        Object(Vec<(String, Handle)>),
        Array(Vec<Handle>),
        Scalar(Scalar),
    }
    let step = with_node(h, |n| match n {
        JsonNode::Object(k) => Step::Object(k.clone()),
        JsonNode::Array(k) => Step::Array(k.clone()),
        JsonNode::Scalar(s) => Step::Scalar(s.clone()),
    });
    match step {
        Step::Object(kids) => {
            out.push('{');
            for (i, (k, c)) in kids.iter().enumerate() {
                if i > 0 {
                    out.push(',');
                }
                write_string(out, k);
                out.push(':');
                write_by(c, out, writer)?;
            }
            out.push('}');
        }
        Step::Array(kids) => {
            out.push('[');
            for (i, c) in kids.iter().enumerate() {
                if i > 0 {
                    out.push(',');
                }
                write_by(c, out, writer)?;
            }
            out.push(']');
        }
        Step::Scalar(Scalar::Null) => out.push_str("null"),
        // `undefined`, alone and inside an object or an array (corpus:"LT JsT Value Setters"/NullAndUndefined, corpus:"LT JsT Value Setters"/UndefinedInContainers; corpus:"LT JsT ReadFrom"/ArrayReadFrom).
        Step::Scalar(Scalar::Undefined) if writer.writes_undefined_and_infinite() => out.push_str("undefined"),
        Step::Scalar(Scalar::Undefined) => return unsupported("serialising an undefined JsonValue"),
        // corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_1, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_2.
        Step::Scalar(Scalar::Infinite { negative }) if writer.writes_undefined_and_infinite() => {
            out.push_str(infinite_text(negative))
        }
        Step::Scalar(Scalar::Infinite { .. }) => {
            return unsupported("writing an infinite JSON number here (not pinned)");
        }
        Step::Scalar(Scalar::Double(d)) => write_decimal(d, out),
        Step::Scalar(Scalar::Raw(t)) => out.push_str(&t),
        Step::Scalar(Scalar::Val(v)) => match v {
            Value::Boolean(b) => out.push_str(if b { "true" } else { "false" }),
            Value::Integer(n) => out.push_str(&n.to_string()),
            Value::BigInteger(n) => out.push_str(&n.to_string()),
            Value::Byte(n) => out.push_str(&n.to_string()),
            // A Duration is its milliseconds (corpus:"PA Json Contracts"/ValueTypes_DurationTimeDateTime, `"dur":1500`).
            Value::Duration(n) => out.push_str(&n.to_string()),
            Value::Option(n, _) => out.push_str(&n.to_string()),
            Value::Decimal(d) => write_decimal(d, out),
            // An undefined Date, Time and DateTime are written as the first day, midnight and the first day at midnight, the
            // date-time without the `Z` (corpus:"LT P101 Array Add"/P101_Add_Date `0001-01-01`, P101_Add_Time
            // `00:00:00`, P101_Add_DateTime `0001-01-01T00:00:00.0000000`).
            Value::Date(0, _) => write_string(out, "0001-01-01"),
            Value::Time(0) => write_string(out, "00:00:00"),
            Value::DateTime(0) => write_string(out, "0001-01-01T00:00:00.0000000"),
            Value::Date(d, _) if d > 0 => {
                let (y, m, day) = crate::format::civil_from_day(d);
                write_string(out, &format!("{y:04}-{m:02}-{day:02}"));
            }
            // A time with milliseconds adds them without trailing zeros, as `Format(T, 0, 9)`; a date-time adds seven digits
            // (corpus:"PA Json Contracts"/ValueTypes_DurationTimeDateTime: `10:00:00.123`, `2024-01-15T10:20:30.0450000Z`;
            // corpus:"LT RW Json Time Ms"/RW_JsonTime_InMemory_Milliseconds: `.001`, `.01`, `.12`, `.5`).
            Value::Time(t) if t > 0 => {
                let ms = (t - 1) % 1000;
                let s = (t - 1) / 1000;
                let frac = if ms == 0 {
                    String::new()
                } else {
                    format!(".{}", format!("{ms:03}").trim_end_matches('0'))
                };
                write_string(out, &format!("{:02}:{:02}:{:02}{frac}", s / 3600, s / 60 % 60, s % 60));
            }
            Value::DateTime(ms) if ms > 0 => {
                let ms = ms - 1;
                let (y, m, d) = crate::format::civil_from_day(ms.div_euclid(86_400_000) as i32 + 1);
                let day_ms = ms.rem_euclid(86_400_000);
                let s = day_ms / 1000;
                write_string(
                    out,
                    &format!(
                        "{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}.{:07}Z",
                        s / 3600,
                        s / 60 % 60,
                        s % 60,
                        (day_ms % 1000) * 10_000
                    ),
                );
            }
            Value::Text(s) | Value::Code(s) => write_string(out, &s),
            // A Char is its code (corpus:"LT P101 Array Add"/P101_Add_Char: `A` is 65).
            Value::Char(c) => out.push_str(&c.to_string()),
            other => {
                return unsupported(format!(
                    "serialising {} to JSON text (not pinned yet)",
                    other.describe()
                ));
            }
        },
    }
    Ok(())
}

type Coerce = fn(&Scalar) -> Result<Value, Signal>;

// ---------------------------------------------------------------- natives

fn key_text(v: &Value) -> Result<String, Signal> {
    crate::native::text_of(v)
        .map(String::from)
        .ok_or_else(|| Signal::Unsupported("JSON key that is not text".into()))
}

fn object_get_child(h: &Handle, key: &Value) -> Result<Option<Handle>, Signal> {
    let key = key_text(key)?;
    with_node(h, |n| match n {
        JsonNode::Object(kids) => Ok(kids.iter().find(|(k, _)| *k == key).map(|(_, c)| c.clone())),
        _ => unsupported("JsonObject method on a JSON value that is not an object"),
    })
}

fn array_get_child(h: &Handle, index: &Value) -> Result<Option<Handle>, Signal> {
    let i = match index {
        Value::Integer(i) => i64::from(*i),
        other => return unsupported(format!("JSON array index {}", other.describe())),
    };
    with_node(h, |n| match n {
        JsonNode::Array(kids) => Ok(usize::try_from(i).ok().and_then(|i| kids.get(i)).cloned()),
        _ => unsupported("JsonArray method on a JSON value that is not an array"),
    })
}

fn object_add(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let key = key_text(&a[0])?;
    if object_get_child(&h, &a[0])?.is_some() {
        // corpus:"Probe Json Contracts"/JsonObject_Errors_TextAndCode, corpus:"LT JsT Object Basics"/AddAndGet (statement form)
        let raised = error(
            format!("The JSON object already contains the key '{key}'."),
            "DuplicateJsonProperty",
        );
        return used_return::failed(c, raised);
    }
    let child = attach(&h, node_for(&a[1])?);
    with_node(&h, |n| {
        if let JsonNode::Object(kids) = n {
            kids.push((key, child));
        }
    });
    Ok(Value::Boolean(true))
}

/// `Replace(Key, Value)`: removes the key and adds it again at the END; true when the key was there.
/// A missing key answers false when the result is used and raises "There is no property with the '<key>'
/// key on the JSON object." (JsonPropertyNotFound) as a statement (corpus:"Probe Json Replace Keys").
fn object_replace(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let key = key_text(&a[0])?;
    let Some(old) = object_get_child(&h, &a[0])? else {
        return if c.ret_used() {
            Ok(Value::Boolean(false))
        } else {
            Err(missing_key(&a[0]))
        };
    };
    let new = node_for(&a[1])?;
    with_node(&h, |n| {
        if let JsonNode::Object(kids) = n {
            kids.retain(|(k, _)| *k != key);
        }
    });
    set_parent(&old, None);
    let child = attach(&h, new);
    with_node(&h, |n| {
        if let JsonNode::Object(kids) = n {
            kids.push((key, child));
        }
    });
    Ok(Value::Boolean(true))
}

/// `Keys()`: the keys in insertion order, as a new list.
fn object_keys(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let keys = with_node(&h, |n| match n {
        JsonNode::Object(kids) => Ok(kids
            .iter()
            .map(|(k, _)| Value::Text(k.clone().into()))
            .collect::<Vec<_>>()),
        _ => unsupported("JsonObject.Keys on a JSON value that is not an object"),
    })?;
    Ok(Value::List(Rc::new(std::cell::RefCell::new(keys.into()))))
}

/// `Values()`: the values as tokens, in order, as the object was at the call (corpus:"LT P101 Path Values":
/// P101_Values `count` 6 and `count_after_add_snapshot`; corpus:"LT P88 Object GetChar Values"/Object_Values).
fn object_values(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let values = with_node(&h, |n| match n {
        JsonNode::Object(kids) => Ok(kids
            .iter()
            .map(|(_, c)| object_on("JsonToken", c.clone()))
            .collect::<Vec<_>>()),
        _ => unsupported("JsonObject.Values on a JSON value that is not an object"),
    })?;
    Ok(Value::List(Rc::new(std::cell::RefCell::new(values.into()))))
}

/// `RemoveAt(Index)`: the element goes, the rest moves up (corpus:"LT JsT Array Basics"/RemoveAtAndRemove `text` [1,3,2]; json/json/
/// corpus:"LT P88 Array Index"/GetAndRemoveErrors answers true). An index outside the array raises "Index out of bounds." (corpus:"LT JsT Array Basics"/RemoveAtAndRemove),
/// pinned in statement form only; with the result used see [`used_return::failed`].
fn array_remove_at(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let i = array_index(&a[0])?;
    let removed = with_node(&h, |n| match n {
        JsonNode::Array(kids) => Ok(usize::try_from(i)
            .ok()
            .filter(|i| *i < kids.len())
            .map(|i| kids.remove(i))),
        _ => unsupported("JsonArray.RemoveAt on a JSON value that is not an array"),
    })?;
    match removed {
        Some(child) => {
            set_parent(&child, None);
            Ok(Value::Boolean(true))
        }
        // GetLastErrorText(true) leaves the text of an index past the end (corpus:"ERR LastErr Codes Test"/IndexOutOfBounds_ExcludeFlag,
        // corpus:"ERR LastErr Codes Test"/IndexOutOfBounds_ExcludeFlag); a negative index is not measured.
        None if i >= 0 => {
            let mut e = index_out_of_bounds();
            if let Signal::Error(err) = &mut e {
                err.origin = crate::native::ErrorOrigin::SameText;
            }
            used_return::failed(c, e)
        }
        None => used_return::failed(c, index_out_of_bounds()),
    }
}

fn object_contains(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    Ok(Value::Boolean(object_get_child(&h, &a[0])?.is_some()))
}

fn object_get(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = match r {
        Some(v) => handle_reading(v, crate::native::text_of(&a[0]).as_deref())?,
        None => return unsupported("JSON method without a receiver"),
    };
    match object_get_child(&h, &a[0])? {
        Some(child) => {
            a[1] = object_on("JsonToken", child);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // As a statement a missing key raises JsonPropertyNotFound and leaves the token as it was
        // (corpus:"LT Y14 SM Tests"/JsonObject_Get_MissingNameResultNotUsed, corpus master).
        None => Err(missing_key(&a[0])),
    }
}

fn object_remove(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let key = key_text(&a[0])?;
    let removed = with_node(&h, |n| match n {
        JsonNode::Object(kids) => Ok(kids.iter().position(|(k, _)| *k == key).map(|i| kids.remove(i).1)),
        _ => unsupported("JsonObject.Remove on a JSON value that is not an object"),
    })?;
    match removed {
        Some(child) => {
            set_parent(&child, None);
            Ok(Value::Boolean(true))
        }
        // A missing key answers false and raises nothing, also in statement form, in a TryFunction and on an empty object
        // (corpus:"LT JsT Object Basics"/QV_RemoveMissingKey_StatementForm; AL Runner issue 5680).
        None => Ok(Value::Boolean(false)),
    }
}

/// `GetX(Key [, DefaultIfNotFound])`. The corpus pins that a missing key throws even with
/// `DefaultIfNotFound = false` (corpus:"Test Json Typed Getters" JsonObject_GetBoolean_MissingKey_Throws)
/// but not the text, nor the `true` case.
fn object_typed(r: Option<&mut Value>, a: &mut [Value], coerce: Coerce) -> Result<Value, Signal> {
    let h = recv(r)?;
    match object_get_child(&h, &a[0])? {
        Some(child) => {
            // GetText of a null, an object or an array raises nothing (corpus:"PA Json Contracts":
            // TypedGetters_WrongKinds `gettext_of_null`, `gettext_of_object`); the null reads as the empty text and the
            // other two as their compact JSON.
            if coerce as *const () == as_text as *const () {
                match with_node(&child, |n| match n {
                    JsonNode::Scalar(Scalar::Null) => Some(None),
                    JsonNode::Scalar(_) => None,
                    _ => Some(Some(())),
                }) {
                    Some(None) => return Ok(Value::Text(String::new().into())),
                    Some(Some(())) => {
                        let mut out = String::new();
                        write(&child, &mut out)?;
                        return Ok(Value::Text(out.into()));
                    }
                    None => {}
                }
            }
            coerce(&scalar_of(&child)?)
        }
        None if matches!(a.get(1), Some(Value::Boolean(true))) => {
            unsupported("JsonObject.GetX of a missing key with DefaultIfNotFound = true (not pinned)")
        }
        None => Err(missing_key(&a[0])),
    }
}

/// corpus:"Probe Json Contracts"/JsonObject_Errors_TextAndCode
fn missing_key(key: &Value) -> Signal {
    match crate::native::text_of(key) {
        Some(k) => error(
            format!("There is no property with the '{k}' key on the JSON object."),
            "JsonPropertyNotFound",
        ),
        None => Signal::Unsupported("JSON key that is not text".into()),
    }
}

/// The name .NET (Newtonsoft) gives the type of a node: `Object`, `Integer`, `String`, ...
fn token_type_name(h: &Handle) -> Result<&'static str, Signal> {
    with_node(h, |n| match n {
        JsonNode::Object(_) => Ok("Object"),
        JsonNode::Array(_) => Ok("Array"),
        JsonNode::Scalar(Scalar::Null) => Ok("Null"),
        JsonNode::Scalar(Scalar::Val(v)) => match v {
            Value::Integer(_) | Value::BigInteger(_) | Value::Byte(_) | Value::Option(..) => Ok("Integer"),
            Value::Decimal(_) => Ok("Float"),
            Value::Text(_) | Value::Code(_) | Value::Char(_) => Ok("String"),
            Value::Boolean(_) => Ok("Boolean"),
            other => unsupported(format!("the JSON type name of {}", other.describe())),
        },
        JsonNode::Scalar(Scalar::Undefined) => unsupported("the JSON type name of an undefined value"),
        JsonNode::Scalar(Scalar::Infinite { .. }) => unsupported("the JSON type name of an infinite number"),
        JsonNode::Scalar(Scalar::Double(_) | Scalar::Raw(_)) => Ok("Float"),
    })
}

/// The error of `Get`, `RemoveAt`, `Set` or `Insert` with an index outside the array, where the flag leaves the text
/// (corpus PR 2462, LTExRaiseSitesExcludeFlag.al `JsonArrayIndex_AssertError`: `Get` of any such index, the other three
/// with an index that is not negative).
fn index_out_of_bounds_measured() -> Signal {
    crate::native::flag_same_text(index_out_of_bounds())
}

/// corpus:"PA Json Contracts"/TypedGetters_OutOfRangeAndMissing (index 5 and -1 of a one element array).
fn index_out_of_bounds() -> Signal {
    error("Index out of bounds.", "IndexOutOfBounds")
}

fn array_typed(r: Option<&mut Value>, a: &mut [Value], coerce: Coerce) -> Result<Value, Signal> {
    let h = recv(r)?;
    match array_get_child(&h, &a[0])? {
        Some(child) => coerce(&scalar_of(&child)?),
        None => Err(index_out_of_bounds()),
    }
}

/// A failed conversion of a typed getter in the language in force: the .NET text of [`conversion`] in 1033; in 1031 the
/// German text, pinned for a Date (corpus:"LT SyT Evaluate"/BT_Evaluate_DottedDate_Language1031, BT_Evaluate_DottedDate_Language1031
/// `1031 json`). Any other conversion error in another language is not pinned and is refused.
fn in_language(language: i32, result: Result<Value, Signal>) -> Result<Value, Signal> {
    match result {
        Err(Signal::Error(e)) if e.code == "Conversion" && language != 1033 => {
            let date = format!("Unable to convert from {NAV_JSON_VALUE} to Microsoft.Dynamics.Nav.Runtime.NavDate.");
            if language == 1031 && e.message == date {
                return Err(error(
                    format!(
                        "Die Konvertierung von {NAV_JSON_VALUE} in Microsoft.Dynamics.Nav.Runtime.NavDate ist nicht m\u{f6}glich."
                    ),
                    "Conversion",
                ));
            }
            unsupported(format!(
                "the text of the JSON conversion error `{}` in the language {language} (not pinned)",
                e.message
            ))
        }
        other => other,
    }
}

/// `GetLastErrorText(true)` after a failed `JsonValue.AsX` leaves the text, measured in 1033 for AsInteger of a text and
/// of a null and for AsBoolean, AsDate and AsDecimal of a text (corpus PR 2462, LTExRaiseSitesExcludeFlag.al
/// `JsonValueAs_AssertError`). `net` is the getter's .NET type.
fn value_conversion_flag(language: i32, s: &Scalar, net: &str, r: Result<Value, Signal>) -> Result<Value, Signal> {
    let measured = language == 1033
        && match s {
            Scalar::Null => net == "System.Int32",
            Scalar::Val(Value::Text(_)) => matches!(
                net,
                "System.Int32"
                    | "System.Boolean"
                    | "Microsoft.Dynamics.Nav.Runtime.NavDate"
                    | "Microsoft.Dynamics.Nav.Runtime.Decimal18"
            ),
            _ => false,
        };
    r.map_err(|e| match e {
        Signal::Error(x) if measured && x.code == "Conversion" => crate::native::flag_same_text(Signal::Error(x)),
        other => other,
    })
}

/// `JsonValue.AsX` of a JSON null (read from text, never assigned, or after `SetValueToNull`) raises the conversion error
/// into the getter's .NET type, `$null` below, on BC 27.5, 28.5 and 29.0 (corpus:"JSN Null Getters Test"/NullFromText_EveryGetter,
/// NeverAssigned_EveryGetter, SetValueToNull_EveryGetter). Only the JsonValue getters are measured: `GetX` of a null
/// property or element goes on to the getter's own rule (GetText reads the empty text, the others stay refused there).
macro_rules! typed_getters {
    ($($obj:ident, $arr:ident, $val:ident => $coerce:path, $null:expr;)*) => {$(
        fn $obj(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
            in_language(c.language(), object_typed(r, a, $coerce))
        }
        fn $arr(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
            in_language(c.language(), array_typed(r, a, $coerce))
        }
        #[allow(dead_code)]
        fn $val(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
            let h = recv(r)?;
            let s = scalar_of(&h)?;
            let answer = if matches!(s, Scalar::Null) {
                Err(conversion(NAV_JSON_VALUE, $null))
            } else {
                $coerce(&s)
            };
            value_conversion_flag(c.language(), &s, $null, in_language(c.language(), answer))
        }
    )*};
}

typed_getters! {
    obj_boolean, arr_boolean, val_boolean => as_boolean, "System.Boolean";
    obj_integer, arr_integer, val_integer => as_integer, "System.Int32";
    obj_biginteger, arr_biginteger, val_biginteger => as_biginteger, "Microsoft.Dynamics.Nav.Runtime.NavBigInteger";
    obj_byte, arr_byte, val_byte => as_byte, "System.Byte";
    obj_option, arr_option, val_option => as_option, "Microsoft.Dynamics.Nav.Runtime.NavOption";
    obj_duration, arr_duration, val_duration => as_duration, "Microsoft.Dynamics.Nav.Runtime.NavDuration";
    obj_decimal, arr_decimal, val_decimal => as_decimal, "Microsoft.Dynamics.Nav.Runtime.Decimal18";
    obj_text, arr_text, val_text => as_text, "Microsoft.Dynamics.Nav.Runtime.NavText";
    obj_char, arr_char, val_char => as_char, "System.Char";
    obj_date, arr_date, val_date => as_date, "Microsoft.Dynamics.Nav.Runtime.NavDate";
    obj_datetime, arr_datetime, val_datetime => as_datetime, "Microsoft.Dynamics.Nav.Runtime.NavDateTime";
    obj_time, arr_time, val_time => as_time, "Microsoft.Dynamics.Nav.Runtime.NavTime";
}

/// `JsonValue.AsText` of a Boolean is `true` or `false`, where `GetText` of a property or an element says `True`
/// (corpus:"LT P101 Value SetValue"/P101_SetValue_Boolean against corpus:"PA Json Contracts"/TypedGetters_WrongKinds).
fn val_text_json(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    match scalar_of(&recv(r)?)? {
        Scalar::Val(Value::Boolean(b)) => Ok(Value::Text((if b { "true" } else { "false" }).into())),
        s => as_text(&s),
    }
}

fn val_code(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    as_code(&scalar_of(&recv(r)?)?)
}

/// `GetObject` / `GetArray` / `AsObject` / `AsArray`: the node itself (a reference, like `Get`).
fn child_as(child: Handle, want: &str, tag: &str) -> Result<Value, Signal> {
    let ok = with_node(&child, |n| {
        matches!(
            (n, want),
            (JsonNode::Object(_), "object") | (JsonNode::Array(_), "array")
        )
    });
    if ok {
        Ok(object_on(tag, child))
    } else {
        unsupported(format!(
            "{tag} requested from {} (error text not pinned yet)",
            kind_name(&child)
        ))
    }
}

/// `GetObject` / `GetArray` of a key: a child of another kind is a conversion error between
/// .NET token types (corpus:"Probe Json Contracts"/JsonObject_Errors_TextAndCode).
fn obj_get_kind(r: Option<&mut Value>, a: &mut [Value], want: &str, tag: &str, to: &str) -> Result<Value, Signal> {
    let h = recv(r)?;
    match object_get_child(&h, &a[0])? {
        Some(c) => {
            let ok = with_node(&c, |n| {
                matches!(
                    (n, want),
                    (JsonNode::Object(_), "object") | (JsonNode::Array(_), "array")
                )
            });
            if ok {
                Ok(object_on(tag, c))
            } else {
                Err(conversion(token_type_name(&c)?, to))
            }
        }
        None if matches!(a.get(1), Some(Value::Boolean(true))) => {
            unsupported("JsonObject.GetObject or GetArray of a missing key with DefaultIfNotFound = true (not pinned)")
        }
        None => Err(missing_key(&a[0])),
    }
}

fn obj_get_object(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    obj_get_kind(r, a, "object", "JsonObject", "Object")
}

fn obj_get_array(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    obj_get_kind(r, a, "array", "JsonArray", "Array")
}

fn arr_get_object(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    match array_get_child(&h, &a[0])? {
        Some(c) => child_as(c, "object", "JsonObject"),
        None => Err(index_out_of_bounds()),
    }
}

fn arr_get_array(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    match array_get_child(&h, &a[0])? {
        Some(c) => child_as(c, "array", "JsonArray"),
        None => Err(index_out_of_bounds()),
    }
}

fn array_add(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let child = attach(&h, node_for(&a[0])?);
    with_node(&h, |n| match n {
        JsonNode::Array(kids) => {
            kids.push(child);
            Ok(Value::Boolean(true))
        }
        _ => unsupported("JsonArray.Add on a JSON value that is not an array"),
    })
}

/// The index a `JsonArray` method takes, as a number.
fn array_index(v: &Value) -> Result<i64, Signal> {
    match v {
        Value::Integer(i) => Ok(i64::from(*i)),
        other => unsupported(format!("JSON array index {}", other.describe())),
    }
}

/// `Insert(Index, Value)`: the value goes in before that index; an index from 0 to the count is allowed, another raises
/// `Index out of bounds.` / IndexOutOfBounds (corpus:"LT P101 Array Insert"/P101_Insert_Boolean `ins_oob`, and the
/// same for every other type).
fn array_insert(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let i = array_index(&a[0])?;
    let count = with_node(&h, |n| match n {
        JsonNode::Array(kids) => Ok(kids.len() as i64),
        _ => unsupported("JsonArray.Insert on a JSON value that is not an array"),
    })?;
    if i < 0 {
        return used_return::failed(c, index_out_of_bounds());
    }
    if i > count {
        return used_return::failed(c, index_out_of_bounds_measured());
    }
    let child = attach(&h, node_for(&a[1])?);
    with_node(&h, |n| {
        if let JsonNode::Array(kids) = n {
            kids.insert(i as usize, child);
        }
    });
    Ok(used_return::done())
}

/// `Set(Index, Value)`: the value replaces the one at that index; an index from 0 to the count minus one is allowed
/// (corpus:"LT P101 Array Set"/P101_Set_Boolean `set_oob` is the count itself).
fn array_set(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let i = array_index(&a[0])?;
    let count = with_node(&h, |n| match n {
        JsonNode::Array(kids) => Ok(kids.len() as i64),
        _ => unsupported("JsonArray.Set on a JSON value that is not an array"),
    })?;
    if i < 0 {
        return used_return::failed(c, index_out_of_bounds());
    }
    if i >= count {
        return used_return::failed(c, index_out_of_bounds_measured());
    }
    let child = attach(&h, node_for(&a[1])?);
    let old = with_node(&h, |n| match n {
        JsonNode::Array(kids) => Some(std::mem::replace(&mut kids[i as usize], child)),
        _ => None,
    });
    if let Some(old) = old {
        set_parent(&old, None);
    }
    Ok(used_return::done())
}

/// `IndexOf(Value)`: the index of the first element that is the value, -1 when there is none. A typed value compares by value
/// (corpus:"LT P101 Array IndexOf"/P101_IndexOf_Boolean `dup_first`, `empty`); a JsonObject or JsonArray is found only when the array holds that
/// very object, never an equal copy (:P101_IndexOf_JsonObject, :P101_IndexOf_JsonArray). A typed value against an element of
/// another type is refused. A JsonToken or JsonValue that holds a scalar is found by its own place, and refused when it is
/// no element of the array.
fn array_index_of(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let kids: Vec<Handle> = with_node(&h, |n| match n {
        JsonNode::Array(kids) => Ok(kids.clone()),
        _ => unsupported("JsonArray.IndexOf on a JSON value that is not an array"),
    })?;
    let needle = &a[0];
    // A JsonToken never assigned is in no array that holds no null (corpus:"LT JsT Array Basics"/IndexOfAndClone#'indexof_foreign' `indexof_foreign` -1).
    let unassigned_token =
        matches!(needle, Value::Library(name, _) if name.eq_ignore_ascii_case("jsontoken")) && var::never_used(needle);
    if unassigned_token
        && !kids
            .iter()
            .any(|k| with_node(k, |n| matches!(n, JsonNode::Scalar(Scalar::Null))))
    {
        return Ok(Value::Integer(-1));
    }
    let found = if matches!(needle, Value::Library(..)) {
        let target = handle_of(needle)?;
        let at = kids.iter().position(|k| Rc::ptr_eq(k, &target));
        if with_node(&target, |n| matches!(n, JsonNode::Scalar(_))) {
            // An element of this array is found at its own place (corpus PR 2578, the IndexOf cells). A scalar that is
            // no element of it is not measured.
            let Some(at) = at else {
                return unsupported(
                    "JsonArray.IndexOf of a JsonToken or JsonValue holding a scalar (which element it names is not modelled)",
                );
            };
            if !pinned_token_place(&kids, at, &target) {
                crate::assumptions::assume(crate::assumptions::Assumption::JsonVariableObjectAndNode);
            }
        }
        var::place_read(&target);
        at
    } else {
        let mut at = None;
        for (i, k) in kids.iter().enumerate() {
            let same = with_node(k, |n| match n {
                JsonNode::Scalar(s @ (Scalar::Val(_) | Scalar::Double(_))) => {
                    let v = &*s.al_value()?;
                    // A Text against a Code element and the other way round: texts that differ also when the case is
                    // ignored do not match (corpus:"LT P101 Code Label"/P101_ArrayCodeLabelValues, `indexof_label` 1 and
                    // `indexof_text10` 2 pass the Code "ABC" at 0). Texts that differ only in case, or are equal, are not pinned.
                    let strings = matches!(
                        (v, needle),
                        (Value::Text(_), Value::Code(_)) | (Value::Code(_), Value::Text(_))
                    );
                    if strings {
                        let (Some(x), Some(y)) = (crate::native::text_of(v), crate::native::text_of(needle)) else {
                            return None;
                        };
                        if x.to_lowercase() == y.to_lowercase() {
                            return None;
                        }
                        Some(false)
                    } else if std::mem::discriminant(v) == std::mem::discriminant(needle) {
                        Some(crate::ops::compare(v, needle).is_ok_and(|o| o == std::cmp::Ordering::Equal))
                    } else {
                        // corpus:"LT JsonTyped IndexOf Cross": a stored Integer or Byte matches an Integer,
                        // Byte or BigInteger of the same number (corpus:"LT JsonTyped IndexOf Cross"/P192_IndexOf_IntegerStored_OtherTypes `byte_7`, `big_7`; corpus:"LT JsonTyped IndexOf Cross"/P192_IndexOf_ByteAndInteger_Mixed `int_255`, `byte_0`); an Integer
                        // never matches a Decimal or a Text (corpus:"LT JsonTyped IndexOf Cross"/P192_IndexOf_IntegerStored_OtherTypes#'dec_7' `dec_7`, corpus:"LT JsonTyped IndexOf Cross"/P192_IndexOf_IntegerStored_OtherTypes#'text_7' `text_7`), nor a Decimal an Integer, Byte or
                        // BigInteger (corpus:"LT JsonTyped IndexOf Cross"/P192_IndexOf_DecimalStored_OtherTypes). Other pairs are not pinned.
                        let whole = |x: &Value| match x {
                            Value::Integer(n) => Some(i64::from(*n)),
                            Value::Byte(n) => Some(i64::from(*n)),
                            Value::BigInteger(n) => Some(*n),
                            Value::Char(n) => Some(i64::from(*n)),
                            _ => None,
                        };
                        match (v, needle) {
                            // A stored Char and an Integer compare as numbers (corpus:"LT JsonTyped Char Read":
                            // 132 `idx_int_70` 0, corpus:"LT JsonTyped Char Read"/P192_Array_Char_Insert_Set_IndexOf#'idx_missing' `idx_missing` passes the Integer 2 for Char 72).
                            (Value::Char(_), Value::Integer(_)) | (Value::Integer(_), Value::Char(_)) => {
                                Some(whole(v) == whole(needle))
                            }
                            (
                                Value::Integer(_) | Value::Byte(_),
                                Value::Integer(_) | Value::Byte(_) | Value::BigInteger(_),
                            ) => Some(whole(v) == whole(needle)),
                            (Value::Integer(_), Value::Decimal(_) | Value::Text(_))
                            | (Value::Decimal(_), Value::Integer(_) | Value::Byte(_) | Value::BigInteger(_)) => {
                                Some(false)
                            }
                            _ => None,
                        }
                    }
                }
                // Whether an infinite number matches anything is not pinned.
                JsonNode::Scalar(Scalar::Infinite { .. }) => None,
                _ => Some(false),
            });
            match same {
                Some(true) => {
                    at = Some(i);
                    break;
                }
                Some(false) => {}
                None => {
                    return unsupported("JsonArray.IndexOf of a value against an element of another type (not pinned)");
                }
            }
        }
        at
    };
    Ok(Value::Integer(found.map_or(-1, |i| i as i32)))
}

/// Whether the pinned corpus has `IndexOf` answering `at` for the element `target`: it is the first element, or it holds a
/// text and every element before it is a number (corpus:"LT JsT Array Basics"/IndexOfAndClone#'indexof_two' `indexof_two` 1
/// after the number 1, corpus:"LT JsT Array Basics"/IndexOfAndClone#'indexof_alias' `indexof_alias` 0).
fn pinned_token_place(kids: &[Handle], at: usize, target: &Handle) -> bool {
    let number = |h: &Handle| {
        with_node(h, |n| {
            matches!(
                n,
                JsonNode::Scalar(
                    Scalar::Val(Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_)) | Scalar::Double(_)
                )
            )
        })
    };
    at == 0
        || (with_node(target, |n| matches!(n, JsonNode::Scalar(Scalar::Val(Value::Text(_)))))
            && kids[..at].iter().all(number))
}

/// The tokens of a JsonArray as `JsonToken` values, for `foreach`: in order, and as the array was when the
/// loop started (an element added inside is not visited; corpus:"PV Label Foreach Probe" on the
/// staging branch). `None` for any other value.
pub fn array_items(v: &Value) -> Option<Vec<Value>> {
    let Value::Library(name, h) = v else { return None };
    // A never-used or cleared JsonArray has no items (corpus:"LT JsT Array Basics"/ForeachAndPath, ForeachAndPath).
    if var::never_used(v) && name.eq_ignore_ascii_case("jsonarray") {
        return Some(Vec::new());
    }
    let h = &node_handle(h);
    if !matches!(&*h.borrow(), LibraryValue::Json(_)) {
        return None;
    }
    with_node(h, |n| match n {
        JsonNode::Array(kids) => Some(kids.iter().map(|k| object_on("JsonToken", k.clone())).collect()),
        _ => None,
    })
}

fn array_count(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    with_node(&h, |n| match n {
        JsonNode::Array(kids) => Ok(Value::Integer(kids.len() as i32)),
        _ => unsupported("JsonArray.Count on a JSON value that is not an array"),
    })
}

fn array_get(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    match array_get_child(&h, &a[0])? {
        Some(child) => {
            a[1] = object_on("JsonToken", child);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // corpus:"Probe Json Contracts"/JsonObject_Errors_TextAndCode
        None => Err(index_out_of_bounds_measured()),
    }
}

/// Replaces the content of the receiver's node with a parsed tree of the wanted kind.
/// Invalid JSON is reported as `false` when the result is used (docs: "returns false if
/// the operation was not successful"; no corpus test feeds invalid JSON, see probes-needed.md).
fn read_from(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value], want: Option<&str>) -> Result<Value, Signal> {
    // ReadFrom(InStream) reads the rest of the stream and parses it like the text form.
    let from_stream = matches!(&a[0], Value::Library(_, h) if matches!(&*h.borrow(), LibraryValue::InStream(_)));
    let text = if from_stream {
        read_stream::stream_text(c, &mut a[0], want)?
    } else {
        match (&a[0], crate::native::text_of(&a[0])) {
            (_, Some(t)) => t.to_string(),
            // A collected error's Callstack ends with the untracked mark (`collected_call_stack`), and Microsoft's Error
            // Message Management writes it into a JSON text and reads it back (ParseErrorText; Tests-General Journal, ERM
            // General Journal UT, GeneralJournalNumberOfJournalLines and 65 more). A mark inside a string value only hides
            // that string's text: the parse is exact and the value read keeps the mark. A mark anywhere else is refused.
            (Value::Text(t) | Value::Code(t), None) if marks_only_in_string_values(t.as_str(), want) => t.to_string(),
            _ => return unsupported("ReadFrom with an argument that is not text"),
        }
    };
    let reader = if from_stream {
        Reader::ReadFromStream
    } else {
        Reader::ReadFromText
    };
    let own = own_handles(c, &r);
    let Some(unread) = load_text(r, &text, want, reader, own)? else {
        return Ok(Value::Boolean(true));
    };
    if !c.ret_used() {
        return Err(unread.error);
    }
    // A false leaves the statement's error as the last error without raising it, for a text that is no JSON at all:
    // "The data does not represent a valid JSON token." (InvalidJsonData; corpus:"JSON Object Used Return"/ObjectReadFrom_InvalidText_UsedForms;
    // corpus:"JSON Array Used Return"/ArrayReadFrom_InvalidText_UsedForms, corpus:"JSON Array Used Return"/TokenReadFrom_InvalidText_UsedForms, corpus:"JSON Array Used Return"/ValueReadFrom_InvalidText_UsedForms for a JsonArray, JsonToken
    // and JsonValue). A stream leaves it only when it holds a zero byte, and then for JSON of another kind too (corpus
    // PR 2680, `JsonReadFromUtf16NoBom.al`; `Assumption::JsonStreamZeroByte`); every other stream keeps the answer it had.
    let zero_stream = from_stream && text.contains('\0');
    if zero_stream || (!from_stream && unread.not_json) {
        match unread.error {
            Signal::Error(e) => c.set_last_error(*e),
            other => return Err(other),
        }
    }
    Ok(Value::Boolean(false))
}

/// Whether every marker (`CALL_STACK_MARK`, `CARRIED_TEXT_MARK`) of `text` sits inside a JSON string that is a value, not
/// a key, and the text is JSON. A carried text's mark stands for content that is not known, so it is refused here too.
fn marks_only_in_string_values(text: &str, want: Option<&str>) -> bool {
    if text.contains(crate::native::CARRIED_TEXT_MARK) {
        return false;
    }
    let mark = crate::native::CALL_STACK_MARK;
    let mut chars = text.char_indices().peekable();
    while let Some((_, c)) = chars.next() {
        if c == mark {
            return false;
        }
        if c != '"' {
            continue;
        }
        let mut marked = false;
        let mut closed = false;
        while let Some((_, c)) = chars.next() {
            match c {
                '\\' => {
                    chars.next();
                }
                '"' => {
                    closed = true;
                    break;
                }
                c if c == mark => marked = true,
                _ => {}
            }
        }
        if !closed {
            return false;
        }
        // A string followed by `:` is a key.
        if marked {
            while chars.next_if(|(_, c)| c.is_whitespace()).is_some() {}
            if chars.peek().is_some_and(|(_, c)| *c == ':') {
                return false;
            }
        }
    }
    matches!(parse_read_from(text, want), Ok(Some(_)))
}

/// `Evaluate(JsonArray, Text)`: the text is read as `ReadFrom` reads it, and a text that is no array leaves the array as it was
/// and fails with ReadFrom's statement error, which the form with a used result leaves as the last error and answers false
/// (corpus:"LT UF Evaluate Json Rfc"/JsonArray_Texts, corpus:"LT UF Evaluate Json Rfc"/JsonArray_UsedAfterEvaluate: an array, an empty one and one with blanks around it are
/// read; an object, a number, a string and null fail InvalidJsonType, `[1,`, the empty text and `not json` InvalidJsonData;
/// corpus:"LT UF Evaluate Json Rfc"/JsonArray_UsedAfterEvaluate the array is usable afterwards; al-runner issue 6175).
pub fn evaluate_array(c: &mut dyn Ctx, slot: &mut Value, text: &str) -> Result<Value, Signal> {
    // Pinned by corpus:"LT UF Evaluate Json Rfc" JsonArray_Texts, JsonArray_UsedAfterEvaluate (was assumption `evaluate-json-array`).
    let own = c.receiver_holders(slot);
    match read_text_into(false, Some(slot), text, Some("array"), Reader::Other, own) {
        Err(Signal::Error(e)) if c.ret_used() => {
            c.set_last_error(*e);
            Ok(Value::Boolean(false))
        }
        other => other,
    }
}

/// `load_text`, answering a text it cannot read with false when `ret_used`, else with the statement form's error.
fn read_text_into(
    ret_used: bool,
    r: Option<&mut Value>,
    text: &str,
    want: Option<&str>,
    reader: Reader,
    own: usize,
) -> Result<Value, Signal> {
    match load_text(r, text, want, reader, own)? {
        None => Ok(Value::Boolean(true)),
        Some(_) if ret_used => Ok(Value::Boolean(false)),
        Some(unread) => Err(unread.error),
    }
}

/// A text `load_text` did not read: the statement form's error (or refusal, for a kind whose name is not pinned), and
/// whether the text is no JSON at all.
struct Unread {
    error: Signal,
    not_json: bool,
}

/// Replaces the content of the receiver's node with `text` parsed as the wanted kind; `Some`: the node stays as it was.
fn load_text(
    r: Option<&mut Value>,
    text: &str,
    want: Option<&str>,
    reader: Reader,
    own: usize,
) -> Result<Option<Unread>, Signal> {
    let Some(var) = r else {
        return unsupported("JSON method without a receiver");
    };
    // A variable never used takes the node that was read as its first content; a text that does not read leaves it with
    // the empty content of a first use, as any other method does.
    let before = var::before_read(var, own)?;
    let syntax = match parse_by(text, reader, Some(ReadInto::of(want))) {
        Ok(syntax) => syntax,
        Err(e) => {
            read_failed(var, before.as_ref())?;
            return Err(e);
        }
    };
    let parsed = syntax.clone().filter(|p| {
        with_node(p, |n| {
            matches!(
                (n, want),
                (JsonNode::Object(_), Some("object"))
                    | (JsonNode::Array(_), Some("array"))
                    | (JsonNode::Scalar(_), Some("value"))
                    | (_, None)
            )
        })
    });
    let Some(parsed) = parsed else {
        read_failed(var, before.as_ref())?;
        let not_json = syntax.is_none();
        let error = if not_json {
            invalid_json()
        } else {
            // corpus:"PA Json Contracts"/ReadFrom_ArrayIntoObject_Statement, ReadFrom_ObjectIntoArray_Statement.
            // A scalar names its own type (corpus:"LT PnA Json ReadKinds"/StatementForm_WrongKind: Integer, String,
            // Null, Boolean); a fractional number is not pinned. `Undefined` comes from a stream with a zero byte only
            // (`,1`; `Assumption::JsonStreamZeroByte`).
            let kind = syntax.as_ref().map(|p| {
                with_node(p, |n| match n {
                    JsonNode::Array(_) => Some("Array"),
                    JsonNode::Object(_) => Some("Object"),
                    JsonNode::Scalar(Scalar::Null) => Some("Null"),
                    JsonNode::Scalar(Scalar::Undefined) => Some("Undefined"),
                    JsonNode::Scalar(Scalar::Val(Value::Text(_))) => Some("String"),
                    JsonNode::Scalar(Scalar::Val(Value::Boolean(_))) => Some("Boolean"),
                    JsonNode::Scalar(Scalar::Val(Value::BigInteger(_) | Value::Integer(_))) => Some("Integer"),
                    _ => None,
                })
            });
            match kind {
                Some(Some(kind)) => error(
                    format!("JSON tokens of type '{kind}' are not supported by this implementation."),
                    "InvalidJsonType",
                ),
                _ => Signal::Unsupported(
                    "ReadFrom of this JSON value into an object or array (token type name not pinned)".into(),
                ),
            }
        };
        return Ok(Some(Unread { error, not_json }));
    };
    // The object takes the node that was read (`var.rs`). The mark: `unassigned_null` documents it.
    if let Some(b) = &before
        && !b.in_container
    {
        unassigned_null::copied(&b.old, &parsed);
    }
    var::repoint(var, before.as_ref(), parsed);
    Ok(None)
}

/// A `ReadFrom` whose text does not read leaves the object on its node, also a node that sits in a container: the names
/// of the object and the container show what they did (assumption `json-variable-object-and-node`, the cells with a
/// text that is not Json after a member was added). A variable never used gets the content of a first use.
fn read_failed(var: &Value, before: Option<&var::Repoint>) -> Result<(), Signal> {
    match before {
        None => handle_of(var).map(|_| ()),
        Some(b) if b.in_container => {
            crate::assumptions::assume(crate::assumptions::Assumption::JsonVariableObjectAndNode);
            Ok(())
        }
        Some(_) => Ok(()),
    }
}

fn object_read_from(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    read_from(c, r, a, Some("object"))
}
fn array_read_from(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    read_from(c, r, a, Some("array"))
}
fn any_read_from(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    read_from(c, r, a, None)
}
/// A JsonValue takes scalars only: an object or an array is refused like a scalar into an object (misc/lt-probes-needed-1/
/// corpus:"LT PnA Json ReadKinds"/StatementForm_WrongKind `val<-object`, `val<-array`).
fn value_read_from(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    read_from(c, r, a, Some("value"))
}

fn write_to_text(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let mut out = String::new();
    write_by(&h, &mut out, Writer::WriteToText)?;
    a[0] = Value::Text(out.into());
    Ok(Value::Boolean(true))
}

/// `WriteTo(OutStream)`: the compact text of `WriteTo(Text)` goes to the stream
/// (corpus:"Test JsonArray"/JsonArray_WriteTo_ProducesArray pins the text; the bytes are an assumption, see
/// [`crate::stream::write_serialised_text`]).
fn write_to_stream(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let mut out = String::new();
    write(&h, &mut out)?;
    crate::stream::write_serialised_text(&mut a[0], &out)?;
    Ok(Value::Boolean(true))
}

fn as_token(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    Ok(object_on("JsonToken", recv(r)?))
}

/// AsObject / AsArray of a token that holds a value raise a conversion error between the .NET token
/// types (corpus:"Probe JsonToken Unassigned"/UnassignedJsonToken_ActsAsANull, a null).
fn token_as_object(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    // A value (a number, a null) is no object (corpus:"PA Json Contracts"/TypedGetters_WrongKinds, `value_asobject`).
    if with_node(&h, |n| matches!(n, JsonNode::Scalar(_) | JsonNode::Array(_))) {
        // The flag: corpus PR 2462, LTExRaiseSitesExcludeFlag.al `JsonTokenAs_AssertError`.
        return Err(crate::native::flag_same_text(conversion(
            "Microsoft.Dynamics.Nav.Runtime.NavJsonToken",
            "Microsoft.Dynamics.Nav.Runtime.NavJsonObject",
        )));
    }
    child_as(h, "object", "JsonObject")
}
fn token_as_array(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    if with_node(&h, |n| matches!(n, JsonNode::Scalar(_) | JsonNode::Object(_))) {
        // The flag: corpus PR 2462, LTExRaiseSitesExcludeFlag.al `JsonTokenAs_AssertError`.
        return Err(crate::native::flag_same_text(conversion(
            "Microsoft.Dynamics.Nav.Runtime.NavJsonToken",
            "Microsoft.Dynamics.Nav.Runtime.NavJsonArray",
        )));
    }
    child_as(h, "array", "JsonArray")
}
fn token_as_value(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    if with_node(&h, |n| matches!(n, JsonNode::Scalar(_))) {
        Ok(object_on("JsonValue", h))
    } else {
        // corpus:"Probe Json Contracts"/JsonObject_Errors_TextAndCode. GetLastErrorText(true) leaves the text for an object
        // (corpus:"ERR LastErr Codes Test" InvalidOperationSites_ExcludeFlag `asvalue_true`; corpus pull request
        // 1327); an array: corpus PR 2462, LTExRaiseSitesExcludeFlag.al `JsonTokenAs_AssertError` `array_asvalue`.
        let e = Err(conversion(
            "Microsoft.Dynamics.Nav.Runtime.NavJsonToken",
            NAV_JSON_VALUE,
        ));
        if with_node(&h, |n| matches!(n, JsonNode::Object(_))) {
            return crate::native::with_origin(e, crate::native::ErrorOrigin::SameText);
        }
        e.map_err(crate::native::flag_same_text)
    }
}

fn token_is_object(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    Ok(Value::Boolean(with_node(&h, |n| matches!(n, JsonNode::Object(_)))))
}
fn token_is_array(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    Ok(Value::Boolean(with_node(&h, |n| matches!(n, JsonNode::Array(_)))))
}
fn token_is_value(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    Ok(Value::Boolean(with_node(&h, |n| matches!(n, JsonNode::Scalar(_)))))
}

fn clone_token(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    Ok(object_on("JsonToken", deep_clone(&recv(r)?)))
}

fn path(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    var::place_read(&h);
    Ok(Value::Text(path_of(&h).into()))
}

fn value_is_null(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    Ok(Value::Boolean(matches!(scalar_of(&h)?, Scalar::Null)))
}

fn value_is_undefined(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    Ok(Value::Boolean(matches!(scalar_of(&h)?, Scalar::Undefined)))
}

fn set_scalar(h: &Handle, s: Scalar) -> Result<Value, Signal> {
    with_node(h, |n| match n {
        JsonNode::Scalar(slot) => {
            *slot = s;
            Ok(Value::Null)
        }
        _ => unsupported("SetValue on a JSON node that is not a value"),
    })
}

/// `SetValue`: the object takes a new node with the scalar `s`, so a tree that holds the old node stays as it is
/// (corpus:"LT JsT WriteTo Streams"/ModifyNestedThroughToken, `after_value_setvalue`) and so does another object on it
/// (`var.rs`). Answers the node written. A node that nothing else holds is written in place: no one can tell.
fn set_own_scalar(r: Option<&mut Value>, s: Scalar, own: usize) -> Result<Handle, Signal> {
    let Some(v) = r else {
        return unsupported("JSON method without a receiver");
    };
    let before = var::before_repoint(v, own)?;
    if !with_node(&before.old, |n| matches!(n, JsonNode::Scalar(_))) {
        return unsupported("SetValue on a JSON node that is not a value");
    }
    if before.sole {
        set_scalar(&before.old, s)?;
        return Ok(before.old);
    }
    let fresh = new_handle(JsonNode::Scalar(s));
    if !before.in_container {
        unassigned_null::copied(&before.old, &fresh);
    }
    var::repoint(v, Some(&before), fresh.clone());
    Ok(fresh)
}

/// [`Ctx::receiver_holders`] of the receiver of a builtin; a call without one is refused where the receiver is read.
fn own_handles(c: &dyn Ctx, r: &Option<&mut Value>) -> usize {
    r.as_deref().map_or(0, |v| c.receiver_holders(v))
}

fn value_set(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let own = own_handles(c, &r);
    set_value_from(r, &a[0], own)
}

/// `SetValue(JsonValue)`: the receiver takes the source's scalar.
fn set_value_from(r: Option<&mut Value>, src: &Value, own: usize) -> Result<Value, Signal> {
    let src = node_for(src)?;
    let s = scalar_of(&src)?;
    let dst = set_own_scalar(r, s, own)?;
    unassigned_null::assigned_from(&src, &dst);
    Ok(Value::Null)
}
fn value_set_null(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let own = own_handles(c, &r);
    set_own_scalar(r, Scalar::Null, own).map(|_| Value::Null)
}
fn value_set_undefined(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let own = own_handles(c, &r);
    set_own_scalar(r, Scalar::Undefined, own).map(|_| Value::Null)
}

// ------------------------------------------------------------ SelectToken

enum Seg {
    Key(String),
    /// `[n]`; a negative index raises ArgumentOutOfRange (json/DbJPathLeads.al:154 `LastArrayElement` `index_minus_1`).
    Index(i64),
    /// `[*]`.
    Wild,
    /// `.*` or a bare `*` (json/DbJPathLeads.al:465 `P6924_SelectToken_WildcardAndEmptyNames`).
    ObjectWild,
    /// `[start:end:step]`; any part may be left out (:585 `P6924_SelectToken_Slices`, :154 `slice_minus_1`).
    Slice(Option<i64>, Option<i64>, Option<i64>),
    /// `['a','b']`: the children that exist (:85 `Union_OfKeys`).
    Union(Vec<String>),
    /// `..name`: every descendant named `name`.
    Descent(String),
    /// `..*`: every descendant (:505 `descent_star`; used form only).
    DescentAny,
    /// `..[n]`: element n of every array below (:505 `descent_index`; used form only).
    DescentIndex(i64),
    /// `[?(@.name == x)]` (`filter`).
    Filter(filter::Filter),
}

/// A path the platform cannot read: an indexer with no `]` (corpus:"LT JsT Object Basics"/PathAndSelect#'select_bad' `select_bad`, corpus:"LT JsT Object Basics"/SelectTokenErrors
/// `select_token_unclosed`) or one that is neither a number, a quoted name, `*` nor a slice (corpus:"LT JsT Object Basics"/SelectTokenErrors `select_token_bad_index`).
enum PathErr {
    Unclosed,
    BadIndex,
    /// A filter the platform cannot read (`filter::FilterErr::Invalid`).
    InvalidFilter,
    /// A name in double quotes, `["a"]`: false when the result is used (corpus:"LT DC Json Leads"/Item54_SelectTokenFilterMatches).
    DoubleQuoted,
    Refused(Signal),
}

/// The end of the indexer that opens at `open`: the first `]` outside single quotes (a backslash escapes a character in
/// quotes). A stray quote falls back to the first `]`.
fn bracket_end(p: &str, open: usize) -> Option<usize> {
    let mut quoted = false;
    let mut skip = false;
    for (k, ch) in p[open + 1..].char_indices() {
        match (skip, ch) {
            (true, _) => skip = false,
            (false, '\\') if quoted => skip = true,
            (false, '\'') => quoted = !quoted,
            (false, ']') if !quoted => return Some(open + 1 + k),
            _ => {}
        }
    }
    p[open..].find(']').map(|c| c + open)
}

/// `'a'` or `'a','b'`: single-quoted names, `\'` and `\\` escaped (json/DbJPathLeads.al:545 `quoted_escaped_quote`). None when
/// the text is anything else.
fn quoted_names(inner: &str) -> Option<Vec<String>> {
    let mut names = Vec::new();
    let mut chars = inner.chars().peekable();
    loop {
        if chars.next()? != '\'' {
            return None;
        }
        let mut name = String::new();
        loop {
            match chars.next()? {
                '\'' => break,
                '\\' => match chars.next()? {
                    c @ ('\'' | '\\') => name.push(c),
                    _ => return None,
                },
                c => name.push(c),
            }
        }
        names.push(name);
        match chars.next() {
            None => return Some(names),
            Some(',') => {}
            Some(_) => return None,
        }
    }
}

/// `a:b:c` with every part a whole number or empty.
fn slice_parts(inner: &str) -> Option<Seg> {
    let parts: Vec<&str> = inner.split(':').collect();
    if !(2..=3).contains(&parts.len()) {
        return None;
    }
    let mut n = parts.iter().map(|t| match t.trim() {
        "" => Some(None),
        t => t.parse::<i64>().ok().map(Some),
    });
    let (a, z, step) = (n.next()??, n.next()??, n.next().unwrap_or(Some(None))?);
    Some(Seg::Slice(a, z, step))
}

/// A whole number as AL reads it in an indexer: digits with an optional `-`, blanks around (`[ 1 ]`, `[01]`; not `[+1]`,
/// `[1.0]`: json/DbJPathLeads.al:665 `P6924_SelectToken_IndexerForms`).
fn index_number(inner: &str) -> Option<i64> {
    let t = inner.trim();
    let digits = t.strip_prefix('-').unwrap_or(t);
    (!digits.is_empty() && digits.bytes().all(|c| c.is_ascii_digit()))
        .then(|| t.parse().ok())
        .flatten()
}

/// Dotted names, `[n]` / `['name']` / `['a','b']` / `[*]` / `[a:b:c]` indexers and `..name`, with an optional leading `$`.
/// Filters as `filter` reads them.
fn parse_path(p: &str) -> Result<Vec<Seg>, PathErr> {
    let refuse = |what: &str| PathErr::Refused(Signal::Unsupported(what.into()));
    let b = p.as_bytes();
    let mut i = 0;
    let mut segs = Vec::new();
    if b.first() == Some(&b'$') {
        i = 1;
    }
    while i < b.len() {
        match b[i] {
            b'[' => {
                let close = bracket_end(p, i).ok_or(PathErr::Unclosed)?;
                segs.push(parse_indexer(&p[i + 1..close])?);
                i = close + 1;
            }
            c => {
                let mut descent = false;
                if c == b'.' {
                    i += 1;
                    if b.get(i) == Some(&b'.') {
                        descent = true;
                        i += 1;
                        if b.get(i) == Some(&b'[') {
                            let close = bracket_end(p, i).ok_or(PathErr::Unclosed)?;
                            let Some(n) = index_number(&p[i + 1..close]) else {
                                return Err(refuse(
                                    "SelectToken `..` before an indexer that is not a number (not pinned)",
                                ));
                            };
                            segs.push(Seg::DescentIndex(n));
                            i = close + 1;
                            continue;
                        }
                        if b.get(i) == Some(&b'*') && matches!(b.get(i + 1), None | Some(b'.' | b'[')) {
                            segs.push(Seg::DescentAny);
                            i += 1;
                            continue;
                        }
                    } else if b.get(i) == Some(&b'[') {
                        // `$.[?(@.id==2)]` (al-runner issue 6588), `$.[A,B]` (json/DbJPathLeads.al:85 `Union_OfKeys`): the
                        // dot before an indexer is skipped (:249 `dot`, :353 `tok_dot`).
                        continue;
                    }
                }
                let s = i;
                while i < b.len() && b[i] != b'.' && b[i] != b'[' {
                    i += 1;
                }
                let name = &p[s..i];
                // A dot that ends the path, or a blank inside a name, is a path the platform cannot read
                // (json/DbJPathLeads.al:465 `trailing_dot`, `root_dot`; :705 `blank_around_dot`; :545 `dotted_blank`).
                if !descent && i >= b.len() && name.is_empty() && c == b'.' || name.contains(char::is_whitespace) {
                    return Err(PathErr::BadIndex);
                }
                if name.is_empty() || name.contains(['?']) || (name.contains('*') && name != "*") {
                    return Err(refuse("SelectToken path form not pinned by the corpus"));
                }
                segs.push(match (descent, name) {
                    (true, n) => Seg::Descent(n.to_string()),
                    (false, "*") => Seg::ObjectWild,
                    (false, n) => Seg::Key(n.to_string()),
                });
            }
        }
    }
    Ok(segs)
}

/// The step of a path for the text `inner` between `[` and `]`.
fn parse_indexer(inner: &str) -> Result<Seg, PathErr> {
    let refuse = |what: &str| PathErr::Refused(Signal::Unsupported(what.into()));
    if inner.starts_with('\'') {
        return match quoted_names(inner) {
            Some(mut v) if v.len() == 1 => Ok(Seg::Key(v.remove(0))),
            Some(v) => Ok(Seg::Union(v)),
            None => Err(refuse("SelectToken quoted name form not pinned by the corpus")),
        };
    }
    if let Some(n) = index_number(inner) {
        return Ok(Seg::Index(n));
    }
    if inner == "*" {
        return Ok(Seg::Wild);
    }
    if inner.contains(':') && !inner.starts_with('?') {
        return slice_parts(inner).ok_or_else(|| refuse("SelectToken slice form not pinned by the corpus"));
    }
    if inner.len() >= 2 && inner.starts_with('"') && inner.ends_with('"') {
        return Err(PathErr::DoubleQuoted);
    }
    if inner.starts_with('?') {
        return match filter::parse(inner) {
            Ok(f) => Ok(Seg::Filter(f)),
            Err(filter::FilterErr::Invalid) => Err(PathErr::InvalidFilter),
            Err(filter::FilterErr::Refused(why)) => Err(refuse(why)),
        };
    }
    // `[(@.length-1)]` and unquoted names, `[A,B]`, are paths the platform cannot read (json/DbJPathLeads.al:85, :154).
    // Whole numbers in a union are not pinned.
    if inner.contains(',') && inner.split(',').any(|t| index_number(t).is_some()) {
        return Err(refuse("SelectToken indexer form not pinned by the corpus"));
    }
    Err(PathErr::BadIndex)
}

/// The descendants of `h` named `name`, in document order.
fn descendants_named(h: &Handle, name: &str, out: &mut Vec<Handle>) {
    let kids: Vec<(Option<String>, Handle)> = with_node(h, |n| match n {
        JsonNode::Object(kids) => kids.iter().map(|(k, c)| (Some(k.clone()), c.clone())).collect(),
        JsonNode::Array(kids) => kids.iter().map(|c| (None, c.clone())).collect(),
        _ => Vec::new(),
    });
    for (k, c) in kids {
        if k.as_deref() == Some(name) {
            out.push(c.clone());
        }
        descendants_named(&c, name, out);
    }
}

fn select_token(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let Some(p) = crate::native::text_of(&a[0]) else {
        return unsupported("SelectToken path that is not text");
    };
    let used = c.ret_used();
    // A path the platform cannot read answers false when the result is used (corpus:"LT JsT Object Basics"/PathAndSelect#'select_bad' `select_bad`, an
    // unclosed indexer), with the last error "The requested operation cannot be performed in this context."
    // (InvalidOperation) set without raising it (corpus:"JSON Object Used Return"/ObjectSelectToken_UnclosedPath_UsedForms, corpus:"JSON Array Used Return"/ArraySelectToken_UnclosedPath_UsedForms),
    // and raises "The requested operation cannot be performed in this context." (InvalidOperation) as a
    // statement (corpus:"JSON Array Used Return"/ArraySelectToken_MissingPath_UsedForms). A bad index, a trailing dot or a blank in a name with the result used: false and the same last
    // error without raising (json/DbJPathLeads.al:665 `index_letters_used`, :465 `trailing_dot`).
    let invalid_op = || {
        error(
            "The requested operation cannot be performed in this context.",
            "InvalidOperation",
        )
    };
    let segs = match parse_path(&p) {
        Ok(s) => s,
        // GetLastErrorText(true) leaves the text for the path `[` on a JsonObject (corpus:"ERR LastErr Codes Test"
        // InvalidOperationSites_ExcludeFlag `selecttoken_true`; corpus pull request 1327); other paths and receivers are not measured.
        Err(PathErr::Unclosed) if used && p == "[" && with_node(&h, |n| matches!(n, JsonNode::Object(_))) => {
            return Ok(filter::invalid(c, crate::native::ErrorOrigin::SameText));
        }
        Err(PathErr::Unclosed | PathErr::BadIndex | PathErr::InvalidFilter) if used => {
            return Ok(filter::invalid(c, crate::native::ErrorOrigin::Unknown));
        }
        Err(PathErr::DoubleQuoted) if used => return Ok(Value::Boolean(false)),
        // A name in double quotes as a statement raises the same error (DbJPathLeads.al:785 `stmt_double_quoted`).
        Err(PathErr::DoubleQuoted | PathErr::Unclosed | PathErr::BadIndex) => return Err(invalid_op()),
        Err(PathErr::InvalidFilter) => {
            return unsupported("SelectToken with a double-quoted filter text as a statement (not pinned)");
        }
        Err(PathErr::Refused(e)) => return Err(e),
    };
    if segs.iter().any(|s| matches!(s, Seg::Filter(_))) {
        return filter::select(h, &segs, &p, used, &mut a[1]);
    }
    walk::select(c, h, &segs, &p, used, &mut a[1])
}

// ----------------------------------------------------------- SelectTokens

/// One step of a `SelectTokens` path. Only the forms corpus:"LT S Array SelectTokens", corpus:"LT S Object SelectTokens",
/// corpus:"LT AY JsonToken SelectTokens" and corpus:"LT DC Token SelectTokens"/Item59_TokenSelectTokens pin.
enum ManySeg {
    Key(String),
    Index(i64),
    /// `[*]` on an array.
    ArrayWild,
    /// `.*` on an object.
    ObjectWild,
    Slice(usize, usize),
    Descent(String),
    /// `[?(@.name > n)]` with a whole number n (corpus:"LT S Object SelectTokens"/SelectTokens_Object `filter`, corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ObjectToken_1,
    /// corpus:"LT DC Token SelectTokens"/Item59_TokenSelectTokens).
    Greater(String, i64),
}

/// Why a `SelectTokens` path is not walked: the platform cannot read it (false and a last error), or it is not pinned.
enum ManyErr {
    Invalid,
    Refused(&'static str),
}

fn parse_many(p: &str) -> Result<Vec<ManySeg>, ManyErr> {
    // An indexer that is never closed is a path the platform cannot read: `$[`, `$.a[?(@.x`, `a..[`, `$.a.[`, `$[?(`
    // (corpus:"LT S Array SelectTokens"), `$.a[` (corpus:"LT AY JsonToken SelectTokens"/SelectTokens_InvalidPath_1), `order_line[` (corpus:"LT DC Token SelectTokens"/Item59_TokenSelectTokens).
    if let Some(open) = p.rfind('[')
        && !p[open..].contains(']')
    {
        return Err(ManyErr::Invalid);
    }
    let b = p.as_bytes();
    let mut i = usize::from(b.first() == Some(&b'$'));
    let mut segs = Vec::new();
    while i < b.len() {
        if b[i] == b'[' {
            let close = p[i..].find(']').map(|c| c + i).ok_or(ManyErr::Invalid)?;
            let inner = &p[i + 1..close];
            if let Some(q) = inner.strip_prefix('\'').and_then(|s| s.strip_suffix('\'')) {
                segs.push(ManySeg::Key(q.to_string()));
            } else if let Ok(n) = inner.parse::<i64>() {
                segs.push(ManySeg::Index(n));
            } else if inner == "*" {
                segs.push(ManySeg::ArrayWild);
            } else if let Some((a, z)) = inner.split_once(':')
                && let (Ok(a), Ok(z)) = (a.parse::<usize>(), z.parse::<usize>())
            {
                segs.push(ManySeg::Slice(a, z));
            } else if let Some(f) = inner.strip_prefix("?(").and_then(|s| s.strip_suffix(')')) {
                let Some((lhs, rhs)) = f.split_once('>') else {
                    return Err(ManyErr::Refused(
                        "SelectTokens filter that is not a > comparison (not pinned)",
                    ));
                };
                let Some(name) = lhs.trim().strip_prefix("@.") else {
                    return Err(ManyErr::Refused(
                        "SelectTokens filter on something else than @.name (not pinned)",
                    ));
                };
                if name.is_empty() || !name.bytes().all(|c| c.is_ascii_alphanumeric() || c == b'_') {
                    return Err(ManyErr::Refused(
                        "SelectTokens filter on something else than @.name (not pinned)",
                    ));
                }
                let rhs = rhs.trim();
                // `$.a[?(@.p >)]`: no right operand (corpus:"LT AY JsonToken SelectTokens"/SelectTokens_InvalidPath_1 `bad_filter`).
                if rhs.is_empty() {
                    return Err(ManyErr::Invalid);
                }
                let Ok(n) = rhs.parse::<i64>() else {
                    return Err(ManyErr::Refused(
                        "SelectTokens filter against something else than a whole number (not pinned)",
                    ));
                };
                segs.push(ManySeg::Greater(name.to_string(), n));
            } else {
                return Err(ManyErr::Refused("SelectTokens indexer form not pinned by the corpus"));
            }
            i = close + 1;
            continue;
        }
        let mut descent = false;
        if b[i] == b'.' {
            i += 1;
            if b.get(i) == Some(&b'.') {
                descent = true;
                i += 1;
            }
        }
        let s = i;
        while i < b.len() && b[i] != b'.' && b[i] != b'[' {
            i += 1;
        }
        let name = &p[s..i];
        if name == "*" && !descent {
            segs.push(ManySeg::ObjectWild);
            continue;
        }
        if name.is_empty() || name.contains(['*', '?', '@', '(', ')', '\'', ']']) {
            return Err(ManyErr::Refused("SelectTokens path form not pinned by the corpus"));
        }
        segs.push(match descent {
            true => ManySeg::Descent(name.to_string()),
            false => ManySeg::Key(name.to_string()),
        });
    }
    Ok(segs)
}

/// The tokens one step selects from `h`, in document order.
fn step_many(h: &Handle, seg: &ManySeg) -> Result<Vec<Handle>, Signal> {
    if let ManySeg::Descent(name) = seg {
        let mut out = Vec::new();
        descendants_named(h, name, &mut out);
        return Ok(out);
    }
    let refuse = |what: &str| unsupported::<Vec<Handle>>(format!("SelectTokens: {what} (not pinned)"));
    let filter_kids: Option<Vec<Handle>> = with_node(h, |n| match n {
        JsonNode::Array(kids) => Some(kids.clone()),
        _ => None,
    });
    match seg {
        ManySeg::Greater(name, limit) => {
            let Some(kids) = filter_kids else {
                return refuse("a filter on a token that is not an array");
            };
            let mut out = Vec::new();
            for k in kids {
                let field = with_node(&k, |n| match n {
                    JsonNode::Object(f) => Ok(f.iter().find(|(e, _)| e == name).map(|(_, c)| c.clone())),
                    _ => Err(()),
                });
                // An element without the name is left out (corpus:"LT S Object SelectTokens"/SelectTokens_Object `{"x":30}`, corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ObjectToken_1
                // `{"n":3}`).
                let field = match field {
                    Ok(Some(f)) => f,
                    Ok(None) => continue,
                    Err(()) => return refuse("a filter over an element that is not an object"),
                };
                let n = with_node(&field, |n| match n {
                    JsonNode::Scalar(Scalar::Val(Value::Integer(v))) => Some(i64::from(*v)),
                    JsonNode::Scalar(Scalar::Val(Value::BigInteger(v))) => Some(*v),
                    _ => None,
                });
                match n {
                    Some(v) if v > *limit => out.push(k),
                    Some(_) => {}
                    None => return refuse("a filter that compares something else than a whole number"),
                }
            }
            Ok(out)
        }
        _ => with_node(h, |node| match (node, seg) {
            (JsonNode::Object(kids), ManySeg::Key(k)) => {
                Ok(kids.iter().filter(|(e, _)| e == k).map(|(_, c)| c.clone()).collect())
            }
            // A name on an array or a value selects nothing (corpus:"LT S Array SelectTokens"/SelectTokens_Array `$[*].a` skips the array element
            // `[{"a":4}]`; corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ArrayAndValueToken_2 `$.a` on the value 7).
            (JsonNode::Array(_) | JsonNode::Scalar(_), ManySeg::Key(_)) => Ok(Vec::new()),
            // An index past the end selects nothing (corpus:"LT S Array SelectTokens"/SelectTokens_Array `$[9]`).
            (JsonNode::Array(kids), ManySeg::Index(i)) if *i >= 0 => Ok(usize::try_from(*i)
                .ok()
                .and_then(|i| kids.get(i).cloned())
                .into_iter()
                .collect()),
            (JsonNode::Array(kids), ManySeg::ArrayWild) => Ok(kids.clone()),
            (JsonNode::Object(kids), ManySeg::ObjectWild) => Ok(kids.iter().map(|(_, c)| c.clone()).collect()),
            // `[1:3]` and `[0:2]` inside the array (corpus:"LT S Array SelectTokens"/SelectTokens_Array, corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ArrayAndValueToken_1).
            (JsonNode::Array(kids), ManySeg::Slice(a, z)) if a < z && *z <= kids.len() => Ok(kids[*a..*z].to_vec()),
            _ => Err(Signal::Unsupported(
                "SelectTokens: this step on this kind of token (not pinned)".into(),
            )),
        }),
    }
}

/// `SelectTokens(Path, var List of [JsonToken])`: true and the list replaced by the matches, none included
/// (corpus:"LT S Array SelectTokens"/SelectTokens_Array, the pre-filled list corpus:"LT S Array SelectTokens"/SelectTokens_Array_PrefilledList; corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ObjectToken_2). `''` and `$` select the token
/// itself (corpus:"LT S Array SelectTokens"/SelectTokens_Array_Bad3 `bad3`, corpus:"LT AY JsonToken SelectTokens"/SelectTokens_InvalidPath_1 `empty`, corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ArrayAndValueToken_2 `value_root`). A path the platform
/// cannot read answers false, leaves the list as it was and sets the last error "The requested operation cannot be performed
/// in this context." (InvalidOperation) without raising it (corpus:"LT AY JsonToken SelectTokens"/SelectTokens_InvalidPath_2 `unclosed_prefilled`). Only the used result is pinned.
fn select_tokens(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let h = recv(r)?;
    let Some(p) = crate::native::text_of(&a[0]) else {
        return unsupported("SelectTokens path that is not text");
    };
    let Value::List(list) = &a[1] else {
        return unsupported("SelectTokens into something else than a List of [JsonToken]");
    };
    if !c.ret_used() {
        return unsupported("SelectTokens with the result unused (not pinned)");
    }
    let segs = match parse_many(&p) {
        Ok(s) => s,
        Err(ManyErr::Invalid) => {
            c.set_last_error(crate::native::AlError {
                message: "The requested operation cannot be performed in this context.".into(),
                code: "InvalidOperation".into(),
                ..Default::default()
            });
            return Ok(Value::Boolean(false));
        }
        Err(ManyErr::Refused(why)) => return unsupported(why),
    };
    let mut cur = vec![h];
    for seg in &segs {
        let mut next = Vec::new();
        for t in &cur {
            next.extend(step_many(t, seg)?);
        }
        cur = next;
    }
    let mut l = list.borrow_mut();
    if l.read_only {
        return unsupported("SelectTokens into a read-only list");
    }
    l.clear();
    l.extend(cur.into_iter().map(|t| object_on("JsonToken", t)));
    Ok(Value::Boolean(true))
}

// ---------------------------------------------------- WriteWithSecretsTo

/// The text of a SecretText argument: a cleared one is empty (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath
/// `empty_secret`).
fn secret_text(v: &Value) -> Result<String, Signal> {
    match v {
        Value::Library(_, h) => match &*h.borrow() {
            LibraryValue::Empty => Ok(String::new()),
            LibraryValue::Text(s) => Ok(s.to_string()),
            other => unsupported(format!("WriteWithSecretsTo with a secret holding {}", other.describe())),
        },
        other => unsupported(format!("WriteWithSecretsTo with a secret that is {}", other.describe())),
    }
}

/// Puts `secret` at `path` in the copy `root`: `Ok(false)` when the platform answers false. Pinned by
/// corpus:"LT S Write With Secrets": a dotted name with or without `$.` that names a string is replaced
/// (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath); a number, an object or an array element that is a number (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath, corpus:"LT S Write With Secrets"/WriteWithSecretsTo_Dictionary `$.n`), a missing name (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath), an empty
/// path (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath), an unclosed indexer (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath) and `a..b` on a missing `a` (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath) answer false.
fn put_secret(root: &Handle, path: &str, secret: &str) -> Result<bool, Signal> {
    let segs = match parse_path(path) {
        Ok(s) => s,
        Err(PathErr::Unclosed) => return Ok(false),
        Err(PathErr::BadIndex) => return unsupported("WriteWithSecretsTo with a bad index in the path (not pinned)"),
        Err(PathErr::InvalidFilter | PathErr::DoubleQuoted) => {
            return unsupported("WriteWithSecretsTo with a filter or a double-quoted name in the path (not pinned)");
        }
        Err(PathErr::Refused(e)) => return Err(e),
    };
    if segs.is_empty() {
        return Ok(false);
    }
    let mut cur = root.clone();
    let mut indexed = false;
    for seg in &segs {
        let found: Vec<Handle> = match seg {
            Seg::Key(k) => with_node(&cur, |n| match n {
                JsonNode::Object(kids) => kids.iter().filter(|(e, _)| e == k).map(|(_, c)| c.clone()).collect(),
                _ => Vec::new(),
            }),
            Seg::Index(i) => {
                indexed = true;
                with_node(&cur, |n| match n {
                    JsonNode::Array(kids) => usize::try_from(*i)
                        .ok()
                        .and_then(|i| kids.get(i).cloned())
                        .into_iter()
                        .collect(),
                    _ => Vec::new(),
                })
            }
            _ => return unsupported("WriteWithSecretsTo with a wildcard, a slice or `..` in the path (not pinned)"),
        };
        match found.len() {
            0 if !indexed => return Ok(false),
            0 => return unsupported("WriteWithSecretsTo with an index that matches nothing (not pinned)"),
            1 => cur = found.into_iter().next().expect("one"),
            _ => return unsupported("WriteWithSecretsTo on a name that is in the object twice (not pinned)"),
        }
    }
    let kind = with_node(&cur, |n| match n {
        JsonNode::Scalar(Scalar::Val(Value::Text(_))) => Some(true),
        JsonNode::Scalar(
            Scalar::Val(Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_))
            | Scalar::Double(_)
            | Scalar::Raw(_),
        )
        | JsonNode::Object(_) => Some(false),
        _ => None,
    });
    match kind {
        Some(true) if indexed => unsupported("WriteWithSecretsTo on a string inside an array (not pinned)"),
        Some(true) => {
            with_node(&cur, |n| {
                *n = JsonNode::Scalar(Scalar::Val(Value::Text(secret.to_string().into())))
            });
            Ok(true)
        }
        Some(false) => Ok(false),
        None => unsupported("WriteWithSecretsTo on a value that is not a string, a number or an object (not pinned)"),
    }
}

/// Writes a copy of the object with every `(path, secret)` put in it to `a[out]` as a SecretText and answers true; the
/// object itself is not changed (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath, corpus:"LT S Write With Secrets"/WriteWithSecretsTo_Dictionary `source_unchanged`). When one path fails the answer is
/// false and the result keeps what it held (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath, corpus:"LT S Write With Secrets"/WriteWithSecretsTo_Dictionary; a cleared result stays empty, corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath). Whether a false
/// as a statement raises an error is not pinned.
fn write_with_secrets(
    c: &mut dyn Ctx,
    r: Option<&mut Value>,
    a: &mut [Value],
    pairs: Vec<(String, String)>,
    out: usize,
) -> Result<Value, Signal> {
    let copy = deep_clone(&recv(r)?);
    for (path, secret) in &pairs {
        if !put_secret(&copy, path, secret)? {
            if !c.ret_used() {
                return unsupported("WriteWithSecretsTo that answers false, as a statement (not pinned)");
            }
            return Ok(Value::Boolean(false));
        }
    }
    let mut text = String::new();
    write(&copy, &mut text)?;
    a[out] = Value::Library(
        "SecretText".into(),
        Rc::new(RefCell::new(LibraryValue::Text(text.into()))),
    );
    Ok(Value::Boolean(true))
}

/// `WriteWithSecretsTo(Path, Secret, var Result)` (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath).
fn write_with_secret_path(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let Some(path) = crate::native::text_of(&a[0]) else {
        return unsupported("WriteWithSecretsTo path that is not text");
    };
    let secret = secret_text(&a[1])?;
    write_with_secrets(c, r, a, vec![(path.to_string(), secret)], 2)
}

/// `WriteWithSecretsTo(Secrets: Dictionary of [Text, SecretText], var Result)`: every key is a path; an empty dictionary
/// writes the object as it is (corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath, corpus:"LT S Write With Secrets"/WriteWithSecretsTo_Dictionary). Microsoft's Shopify Connector
/// calls it with `$.name` keys (Shpfy Authentication Mgt. ExecuteTokenRequest), the form corpus:"LT S Write With Secrets"/WriteWithSecretsTo_SinglePath, corpus:"LT S Write With Secrets"/WriteWithSecretsTo_Dictionary pin.
fn write_with_secret_dictionary(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let Value::Dictionary(d) = &a[0] else {
        return unsupported(format!("WriteWithSecretsTo with {} for the secrets", a[0].describe()));
    };
    let mut pairs = Vec::new();
    for (k, v) in d.borrow().iter() {
        let Some(path) = crate::native::text_of(k) else {
            return unsupported("WriteWithSecretsTo with a dictionary key that is not text");
        };
        pairs.push((path.to_string(), secret_text(v)?));
    }
    write_with_secrets(c, r, a, pairs, 1)
}

// --------------------------------------------------------------- dispatch

/// The implementation of one catalog overload, if the corpus pins enough of it.
/// Overloads with stream parameters are not implemented here.
pub fn native_for(sig: &Signature) -> Option<NativeFn> {
    let params: Vec<&str> = sig.params.iter().map(|p| p.ty.as_str()).collect();
    let first_by_var = sig.params.first().is_some_and(|p| p.by_var);
    let method = format!("{}.{}", sig.receiver, sig.name);
    let f: NativeFn = match (method.as_str(), params.as_slice()) {
        ("JsonObject.Add", [_, _]) => object_add,
        ("JsonObject.Contains", [_]) => object_contains,
        ("JsonObject.Replace", [_, _]) => object_replace,
        ("JsonObject.Keys", []) => object_keys,
        ("JsonObject.Values", []) => object_values,
        ("JsonArray.RemoveAt", [_]) => array_remove_at,
        ("JsonObject.Get", [_, _]) => object_get,
        ("JsonObject.Remove", [_]) => object_remove,
        ("JsonObject.GetBoolean", _) => obj_boolean,
        ("JsonObject.GetInteger", _) => obj_integer,
        ("JsonObject.GetBigInteger", _) => obj_biginteger,
        ("JsonObject.GetByte", _) => obj_byte,
        ("JsonObject.GetOption", _) => obj_option,
        ("JsonObject.GetDuration", _) => obj_duration,
        ("JsonObject.GetDecimal", _) => obj_decimal,
        ("JsonObject.GetText", _) => obj_text,
        ("JsonObject.GetChar", _) => obj_char,
        ("JsonObject.GetDate", _) => obj_date,
        ("JsonObject.GetDateTime", _) => obj_datetime,
        ("JsonObject.GetTime", _) => obj_time,
        ("JsonObject.GetObject", _) => obj_get_object,
        ("JsonObject.GetArray", _) => obj_get_array,
        ("JsonObject.ReadFrom", ["Text" | "InStream"]) => object_read_from,
        ("JsonObject.ReadFromYaml", ["Text" | "InStream"]) => read_from_yaml,
        ("JsonObject.WriteToYaml", ["Text"]) if first_by_var => write_to_yaml,
        ("JsonObject.WriteTo", ["Text"]) if first_by_var => write_to_text,
        ("JsonObject.WriteTo", ["OutStream"]) => write_to_stream,
        ("JsonObject.WriteWithSecretsTo", [_, _, _]) => write_with_secret_path,
        ("JsonObject.WriteWithSecretsTo", [_, _]) => write_with_secret_dictionary,
        ("JsonObject.AsToken" | "JsonArray.AsToken" | "JsonValue.AsToken", []) => as_token,
        ("JsonObject.Clone" | "JsonArray.Clone" | "JsonValue.Clone" | "JsonToken.Clone", []) => clone_token,
        ("JsonObject.Path" | "JsonArray.Path" | "JsonValue.Path" | "JsonToken.Path", []) => path,
        (
            "JsonObject.SelectToken" | "JsonArray.SelectToken" | "JsonValue.SelectToken" | "JsonToken.SelectToken",
            [_, _],
        ) => select_token,
        ("JsonObject.SelectTokens" | "JsonArray.SelectTokens" | "JsonToken.SelectTokens", [_, _]) => select_tokens,
        ("JsonArray.Add", [_]) => array_add,
        ("JsonArray.Insert", [_, _]) => array_insert,
        ("JsonArray.Set", [_, _]) => array_set,
        ("JsonArray.IndexOf", [_]) => array_index_of,
        ("JsonArray.Count", []) => array_count,
        ("JsonArray.Get", [_, _]) => array_get,
        ("JsonArray.GetBoolean", _) => arr_boolean,
        ("JsonArray.GetInteger", _) => arr_integer,
        ("JsonArray.GetBigInteger", _) => arr_biginteger,
        ("JsonArray.GetByte", _) => arr_byte,
        ("JsonArray.GetOption", _) => arr_option,
        ("JsonArray.GetDuration", _) => arr_duration,
        ("JsonArray.GetDecimal", _) => arr_decimal,
        ("JsonArray.GetText", _) => arr_text,
        ("JsonArray.GetChar", _) => arr_char,
        ("JsonArray.GetDate", _) => arr_date,
        ("JsonArray.GetDateTime", _) => arr_datetime,
        ("JsonArray.GetTime", _) => arr_time,
        ("JsonArray.GetObject", _) => arr_get_object,
        ("JsonArray.GetArray", _) => arr_get_array,
        ("JsonArray.ReadFrom", ["Text" | "InStream"]) => array_read_from,
        ("JsonArray.WriteTo", ["Text"]) if first_by_var => write_to_text,
        ("JsonArray.WriteTo", ["OutStream"]) => write_to_stream,
        ("JsonToken.ReadFrom", ["Text" | "InStream"]) => any_read_from,
        ("JsonValue.ReadFrom", ["Text" | "InStream"]) => value_read_from,
        ("JsonToken.WriteTo" | "JsonValue.WriteTo", ["Text"]) if first_by_var => write_to_text,
        ("JsonToken.WriteTo" | "JsonValue.WriteTo", ["OutStream"]) => write_to_stream,
        ("JsonToken.AsObject", []) => token_as_object,
        ("JsonToken.AsArray", []) => token_as_array,
        ("JsonToken.AsValue", []) => token_as_value,
        ("JsonToken.IsObject", []) => token_is_object,
        ("JsonToken.IsArray", []) => token_is_array,
        ("JsonToken.IsValue", []) => token_is_value,
        ("JsonValue.IsNull", []) => value_is_null,
        ("JsonValue.IsUndefined", []) => value_is_undefined,
        ("JsonValue.SetValue", [_]) => value_set,
        ("JsonValue.SetValueToNull", []) => value_set_null,
        ("JsonValue.SetValueToUndefined", []) => value_set_undefined,
        ("JsonValue.AsBoolean", []) => val_boolean,
        ("JsonValue.AsInteger", []) => val_integer,
        ("JsonValue.AsBigInteger", []) => val_biginteger,
        ("JsonValue.AsByte", []) => val_byte,
        ("JsonValue.AsOption", []) => val_option,
        ("JsonValue.AsDuration", []) => val_duration,
        ("JsonValue.AsDecimal", []) => val_decimal,
        ("JsonValue.AsText", []) => val_text_json,
        ("JsonValue.AsCode", []) => val_code,
        ("JsonValue.AsChar", []) => val_char,
        ("JsonValue.AsDate", []) => val_date,
        ("JsonValue.AsDateTime", []) => val_datetime,
        ("JsonValue.AsTime", []) => val_time,
        _ => return None,
    };
    Some(f)
}

/// The compact text of a JSON value, as `WriteTo(Text)` gives it (for `Format`).
pub fn write_text(h: &Handle, out: &mut String) -> Result<(), Signal> {
    write_by(h, out, Writer::Format)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn cell_of(v: &Value) -> &Handle {
        match v {
            Value::Library(_, h) => h,
            other => panic!("{other:?}"),
        }
    }

    /// Of a [`partial_object`] only `Get` of a known key answers.
    #[test]
    fn a_partial_object_answers_get_of_a_known_key_only() {
        let c = &mut crate::native::tests::TestCtx::default();
        let id = crate::assumptions::Assumption::ReportDocumentReadyEvent;
        let mut o = partial_object("not pinned", &[("documenttype", "text/xml", id)]);
        let key = |k: &str| Value::Text(k.into());
        let mut a = [key("documenttype"), Value::Boolean(false)];
        // Each read records the assumption, also of an object or a token an earlier test kept.
        crate::assumptions::clear_hits();
        assert!(matches!(object_get(c, Some(&mut o), &mut a), Ok(Value::Boolean(true))));
        assert!(crate::assumptions::take_hits().contains(&id));
        assert!(matches!(a[1], Value::Library(..)));
        assert!(handle_of(&a[1]).is_ok());
        assert!(crate::assumptions::take_hits().contains(&id));
        let refused = |r: Result<Value, Signal>| matches!(&r, Err(Signal::Unsupported(w)) if w == "not pinned");
        assert!(refused(object_get(
            c,
            Some(&mut o),
            &mut [key("DocumentType"), Value::Boolean(false)]
        )));
        assert!(refused(object_contains(c, Some(&mut o), &mut [key("documenttype")])));
        assert!(handle_of(&o).is_err());
        // Also when the token sits in another container that is written.
        let kept = new_handle(JsonNode::Object(vec![("k".into(), node_handle(cell_of(&a[1])))]));
        crate::assumptions::clear_hits();
        let mut out = String::new();
        write_text(&kept, &mut out).unwrap();
        assert_eq!(out, r#"{"k":"text/xml"}"#);
        assert!(crate::assumptions::take_hits().contains(&id));
    }

    /// A text that does not parse leaves both variables of a copy over the node they shared.
    #[test]
    fn a_failed_read_from_keeps_the_shared_node() {
        let source = object_on("JsonObject", new_handle(JsonNode::Object(Vec::new())));
        let mut copy = array_element_copy(&source);
        let shared = node_handle(cell_of(&source));
        let read = read_text_into(true, Some(&mut copy), "{", Some("object"), Reader::ReadFromText, 2);
        assert!(matches!(read, Ok(Value::Boolean(false))), "{read:?}");
        assert!(Rc::ptr_eq(&node_handle(cell_of(&copy)), &shared));
        read_text_into(true, Some(&mut copy), "{}", Some("object"), Reader::ReadFromText, 2).unwrap();
        assert!(!Rc::ptr_eq(&node_handle(cell_of(&copy)), &shared));
        assert!(Rc::ptr_eq(&node_handle(cell_of(&source)), &shared));
    }

    /// `"\uD800"` alone is half of a surrogate pair: real BC keeps it in the text, which this runtime cannot hold until
    /// ADR-068 is built, so the parse refuses instead of giving U+FFFD (hard rule 4). A whole pair still reads.
    #[test]
    fn a_half_pair_escape_refuses() {
        let r = parse("{\"a\":\"x\\uD800\"}");
        assert!(
            matches!(&r, Err(Signal::Unsupported(w)) if w.contains("half of a surrogate pair")),
            "{r:?}"
        );
        assert!(parse("{\"a\":\"\\ud83d\\ude00\"}").is_ok());
    }

    /// An undefined value and an infinite number are written by `WriteTo(Text)` (corpus:"LT JsT Value Setters"/NullAndUndefined,
    /// corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip) and by `Format`; every other writer (`WriteTo(OutStream)`, WriteToYaml) refuses.
    #[test]
    fn undefined_and_infinite_are_written_only_by_write_to_text_and_format() {
        for node in [Scalar::Undefined, Scalar::Infinite { negative: true }] {
            let arr = new_handle(JsonNode::Array(vec![new_handle(JsonNode::Scalar(node))]));
            let mut text = String::new();
            assert!(write_by(&arr, &mut text, Writer::WriteToText).is_ok());
            let mut formatted = String::new();
            assert!(write_text(&arr, &mut formatted).is_ok());
            assert_eq!(formatted, text);
            assert!(text == "[undefined]" || text == "[\"-Infinity\"]", "{text}");
            let r = write(&arr, &mut String::new());
            assert!(matches!(&r, Err(Signal::Unsupported(_))), "{r:?}");
        }
    }

    /// The JSON type name of an infinite number is not pinned.
    #[test]
    fn the_type_name_of_an_infinite_number_refuses() {
        let h = new_handle(JsonNode::Scalar(Scalar::Infinite { negative: false }));
        assert!(matches!(token_type_name(&h), Err(Signal::Unsupported(_))));
    }

    /// A text above the Decimal range whose 18-digit form is below 1,000,000,000,000,000 refuses (not pinned); the
    /// pinned negative of 16 integer digits keeps the range error (corpus:"LT DB Json Leads"/DecimalRange_SetValueAndAdd).
    #[test]
    fn a_decimal_text_just_above_the_range_refuses() {
        let r = decimal_from_text("999999999999999.9900001");
        assert!(matches!(&r, Err(Signal::Unsupported(_))), "{r:?}");
        let r = decimal_from_text("999999999999999.991");
        assert!(matches!(&r, Err(Signal::Unsupported(_))), "{r:?}");
        // Kept to 18 digits this is 1,000,000,000,000,000: the range error, as for that number.
        let r = decimal_from_text("999999999999999.9996");
        assert!(r.is_err() && !matches!(&r, Err(Signal::Unsupported(_))), "{r:?}");
        let r = decimal_from_text("-9999999999999999.99");
        assert!(r.is_err() && !matches!(&r, Err(Signal::Unsupported(_))), "{r:?}");
        assert!(matches!(decimal_from_text("999999999999999.99"), Ok(Value::Decimal(_))));
    }

    /// corpus:"LT NP4 Format Json" NP4_JsonValue_AsInteger_SetValueDecimal (corpus master, corpus PR 871).
    #[test]
    fn a_fraction_read_as_integer_rounds_ties_to_even() {
        for (v, want) in [
            ("1324.55", 1325),
            ("2.5", 2),
            ("1.5", 2),
            ("0.5", 0),
            ("0.4", 0),
            ("-0.5", 0),
            ("-1.5", -2),
            ("-2.5", -2),
            ("-1324.55", -1325),
            ("3.4999", 3),
        ] {
            let d: rust_decimal::Decimal = v.parse().unwrap();
            assert!(
                matches!(as_integer(&Scalar::Val(Value::Decimal(d))), Ok(Value::Integer(n)) if n == want),
                "{v}"
            );
        }
    }

    /// corpus:"LT JsT Value Getters" UN_BooleanTextGetters* (writer UN's corpus branch, commit d3bcc580).
    #[test]
    fn as_boolean_reads_the_pinned_spellings_and_numbers() {
        let text = |t: &str| as_boolean(&Scalar::Val(Value::Text(t.into())));
        let b = |r: Result<Value, Signal>| match r {
            Ok(Value::Boolean(b)) => Some(b),
            _ => None,
        };
        for t in ["true", "True", "TRUE", " true", "true "] {
            assert_eq!(b(text(t)), Some(true), "{t}");
        }
        for t in ["false", "False", "FALSE"] {
            assert_eq!(b(text(t)), Some(false), "{t}");
        }
        for t in ["0", "1", "yes", "Yes", "No", ""] {
            assert!(matches!(text(t), Err(Signal::Error(_))), "{t}");
        }
        assert!(matches!(text("tRue"), Err(Signal::Unsupported(_))));
        assert_eq!(b(as_boolean(&Scalar::Val(Value::Integer(0)))), Some(false));
        assert_eq!(b(as_boolean(&Scalar::Val(Value::Integer(1)))), Some(true));
        assert!(matches!(
            as_boolean(&Scalar::Val(Value::Integer(2))),
            Err(Signal::Unsupported(_))
        ));
    }
}
