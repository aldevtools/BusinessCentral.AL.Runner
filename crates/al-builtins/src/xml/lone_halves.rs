//! Half of a surrogate pair in the value of a node: what the corpus measured of it, in one place. Every reader and writer of a
//! value that is not named here refuses, because [`Txt`] refuses a read that does not ask for the half (ADR-068).
//!
//! - **Values** ([`is_measured`]): ASCII letters, one run of halves, ASCII letters.
//! - **Setters** ([`value_arg`], [`text_content`], [`check_namespaced`]): `XmlElement.Create(Name, '', Text)`,
//!   `XmlText.Create`, `XmlCData.Create`, `XmlComment.Create`, `XmlAttribute.Create(Name, Text)`,
//!   `XmlProcessingInstruction.Create(Target, Text)`, and `XmlElement.SetAttribute(Name, Text)` and `(Name, 'urn:x', Text)` of
//!   an attribute the element does not have. Each takes the half without an error (corpus:"LT Xml Invalid Chars", its
//!   `*_LoneHalves` tests).
//! - **Readers**: `Value()` and `GetData` of a node no other node holds ([`read`]), `InnerText()` of an element that holds the
//!   text alone and that no node holds ([`only_text`]).
//! - **Writers** ([`raises`]): `WriteTo` as a statement raises the Argument error. Into an OutStream it keeps what was written up
//!   to the value ([`bytes_measured`]; of every other shape a look into the Blob refuses); what is written into that Blob afterwards
//!   is not measured and refuses ([`crate::stream_after_stop`]).

use super::first_stops::{Target, preserves_whitespace};
use super::write_to_position::{Receiver, Written, document_form};
use super::*;

const NOT_MEASURED: &str = "half of a surrogate pair in XML here (not pinned)";

/// The runs of halves the corpus put between two letters.
#[derive(Clone, Copy, PartialEq)]
enum Run {
    /// U+D800 or U+DC00: every cell of corpus:"Xml Invalid Chars Location" and corpus:"Xml Invalid Chars Elem Paths" has these two.
    First,
    /// U+DBFF, U+DFFF, and U+DE00 before U+D83D: only corpus:"LT Xml Invalid Chars" has them.
    Other,
}

/// The run `value` holds, `None` for a value of another shape.
fn run_of(value: &Txt) -> Option<Run> {
    let units = value.units();
    let letter = |u: &u16| u8::try_from(*u).is_ok_and(|b| b.is_ascii_alphabetic());
    let before = units.iter().take_while(|u| letter(u)).count();
    let after = units.iter().rev().take_while(|u| letter(u)).count();
    if before == 0 || after == 0 || before + after >= units.len() {
        return None;
    }
    match &units[before..units.len() - after] {
        [0xD800] | [0xDC00] => Some(Run::First),
        [0xDBFF] | [0xDFFF] | [0xDE00, 0xD83D] => Some(Run::Other),
        _ => None,
    }
}

fn is_measured(value: &Txt) -> bool {
    !value.has_lone() || run_of(value).is_some()
}

/// The text argument `i` as the value of a node: half of a surrogate pair is kept in the shapes the corpus measured.
pub(super) fn value_arg(a: &[Value], i: usize) -> Result<Txt, Signal> {
    let value = arg_txt(a, i)?;
    if is_measured(&value) {
        Ok(value)
    } else {
        unsupported(NOT_MEASURED)
    }
}

/// `value` of an attribute in a namespace: `measured_call` is `XmlElement.SetAttribute(Name, 'urn:x', Text)`.
pub(super) fn check_namespaced(value: &Txt, measured_call: bool) -> Result<(), Signal> {
    if value.has_lone() && !(measured_call && is_measured(value)) {
        return unsupported(NOT_MEASURED);
    }
    Ok(())
}

/// The text node of `XmlElement.Create(Name, '', Text)` when the text holds half of a surrogate pair. `None` for every other call;
/// one of another form with such a text is refused where its text is read.
pub(super) fn text_content(a: &[Value]) -> Result<Option<Handle>, Signal> {
    match a {
        [_, Value::Text(ns), Value::Text(t)] if t.has_lone() && ns.audited_str().is_empty() => {
            Ok(Some(new_node(XData::Text(value_arg(a, 2)?))))
        }
        _ => Ok(None),
    }
}

/// `value`, which may hold no half.
fn none(value: Txt) -> Txt {
    value.as_str();
    value
}

/// Gives a node that has the value `old` the value `new`. No cell sets a value a second time with a half in either of them.
pub(super) fn replace(old: &mut Txt, new: Txt) {
    old.as_str();
    *old = none(new);
}

/// Appends `more` to the text `x`; a half in either is not measured.
pub(super) fn append(x: &mut Txt, more: &Txt) {
    x.as_str();
    x.push_str(more);
}

/// Before the node `h` itself is copied or taken off its parent: no cell does that with a half in its value.
pub(super) fn not_measured(h: &Handle) {
    let half = with(h, |d| match d {
        XData::Attribute { value: t, .. } | XData::Text(t) | XData::CData(t) | XData::Comment(t) => t.has_lone(),
        XData::Pi { data, .. } => data.has_lone(),
        _ => false,
    });
    if half {
        crate::text::refuse_half();
    }
}

/// `value` as `Value()` or `GetData` of `h` reads it. A half is measured for a node that no other node ever held.
pub(super) fn read(h: &Handle, value: Txt) -> Txt {
    if never_attached(h) { value } else { none(value) }
}

/// The text of the element `h` for `InnerText()`, when it holds half of a surrogate pair and is measured: all `h` holds, `h` in
/// no other node.
pub(super) fn only_text(h: &Handle) -> Option<Txt> {
    let [child] = children_of(h).try_into().ok()?;
    let text = with(&child, |d| match d {
        XData::Text(t) if t.has_lone() => Some(t.clone()),
        _ => None,
    })?;
    (never_attached(h) && holds_one_thing(h)).then_some(text)
}

/// What the only thing an element holds is.
#[derive(Clone, Copy, PartialEq)]
enum Holds {
    Text,
    /// A CDATA section, comment, processing instruction or attribute without a namespace.
    Other,
    /// An attribute in a namespace.
    NamespacedAttribute,
}

fn holds(el: &Handle) -> Option<Holds> {
    if !holds_one_thing(el) {
        return None;
    }
    let thing = attrs_of(el).into_iter().chain(children_of(el)).next()?;
    with(&thing, |d| match d {
        XData::Text(_) => Some(Holds::Text),
        XData::CData(_) | XData::Comment(_) | XData::Pi { .. } => Some(Holds::Other),
        XData::Attribute { local, .. } if local == "xmlns" => None,
        XData::Attribute { ns, .. } if ns.is_empty() => Some(Holds::Other),
        XData::Attribute { .. } => Some(Holds::NamespacedAttribute),
        _ => None,
    })
}

/// Where the node `WriteTo` is called on stands.
#[derive(Clone, Copy, PartialEq)]
enum At {
    Document,
    /// The root of such a document.
    Root,
    /// An element no node ever held.
    Free,
}

/// Whether the corpus measured that `h.WriteTo([options,] target)`, called on `recv` as a statement, raises for `value`, which
/// holds half of a surrogate pair. A document has no declaration and one child, the root; an element has no prefix and no
/// namespace and holds one thing.
fn raises(recv: Receiver, h: &Handle, options: bool, target: Target, value: &Txt) -> bool {
    use Receiver::{Node, Own};
    use Target::{Stream, Text};
    let Some(run) = run_of(value) else { return false };
    let (at, el) = match (kind(h), parent_of(h)) {
        // corpus:"LT Xml Invalid Chars"/Text_Create_WriteTo_LoneHalves.
        ("XmlText", None) => return (recv, options, target) == (Own, false, Text) && never_attached(h),
        ("XmlDocument", _) if document_form(h) == Some(Written::Document) => (At::Document, children_of(h).remove(0)),
        ("XmlElement", Some(p)) if document_form(&p) == Some(Written::Document) => (At::Root, h.clone()),
        ("XmlElement", None) if never_attached(h) => (At::Free, h.clone()),
        _ => return false,
    };
    let Some(holds) = holds(&el) else { return false };
    let first = run == Run::First;
    match (at, recv, options, target, holds) {
        // corpus:"LT Xml Invalid Chars"/Document_WriteTo_Text_LoneHalves, corpus:"LT Xml Invalid Chars"/Document_WriteTo_OutStream_LoneHalves.
        (At::Document, Own, false, _, Holds::Text) => true,
        // corpus:"Xml Invalid Chars Location", the `*_Disallowed` tests of the other values.
        (At::Document, Own, false, Text, Holds::Other) => first,
        // corpus:"Xml Invalid Chars Elem Paths"/ElemText_DocOptText_Disallowed, corpus:"Xml Invalid Chars Elem Paths"/ElemText_DocOptStream_Disallowed.
        (At::Document, Own, true, _, Holds::Text) => first,
        // corpus:"Xml Invalid Chars Elem Paths": ElemText_ElemText_Disallowed, ElemText_ElemStream_Disallowed, ElemText_NodeText_Disallowed, ElemText_NodeStream_Disallowed.
        (At::Root, Own | Node, false, _, Holds::Text) => first,
        // corpus:"LT Xml Invalid Chars"/Element_Create_WriteTo_Text_LoneHalves and the `*_WriteTo_LoneHalves` tests of the other values.
        (At::Free, Own, false, Text, _) => true,
        // corpus:"LT Xml Invalid Chars"/Element_Create_WriteTo_OutStream_LoneHalves.
        (At::Free, Own, false, Stream, Holds::Text) => true,
        // corpus:"LT Xml Invalid Chars"/Node_WriteTo_Text_LoneHalves.
        (At::Free, Node, false, Text, Holds::Text) => true,
        _ => false,
    }
}

/// Whether the corpus looked into the Blob after a `WriteTo(OutStream)` of `h` that [`raises`] for `value`: of a document or its
/// root, for the two runs of corpus:"Xml Invalid Chars Elem Paths". corpus:"LT Xml Invalid Chars" sees only the error.
fn bytes_measured(h: &Handle, value: &Txt) -> bool {
    let in_document = kind(h) == "XmlDocument" || parent_of(h).is_some();
    in_document && run_of(value) == Some(Run::First)
}

/// The answer of a `WriteTo` whose check stopped at `bad`, when that is half of a surrogate pair: BC's error or a refusal. `None`
/// for a character. `stream`: the OutStream written to, `None` for a Text, which keeps what it held.
pub(super) fn write_to(
    recv: Receiver,
    h: &Handle,
    options: Option<&Value>,
    stream: Option<&mut Value>,
    used: bool,
    bad: &Unwritable,
) -> Option<Signal> {
    let value = bad.half.as_ref()?;
    let target = if stream.is_some() { Target::Stream } else { Target::Text };
    let measured =
        !used && options.is_none_or(preserves_whitespace) && raises(recv, h, options.is_some(), target, value);
    let done = match (measured, stream) {
        (false, _) => unsupported(NOT_MEASURED),
        (true, None) => Ok(()),
        (true, Some(stream)) => super::write_to_position::keep_before_half(h, stream, bad, bytes_measured(h, value)),
    };
    Some(done.err().unwrap_or_else(nav_argument))
}
