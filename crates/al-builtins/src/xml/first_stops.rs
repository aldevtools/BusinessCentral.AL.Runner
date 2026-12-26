//! The `WriteTo` calls that raise for a character XML 1.0 does not allow where main wrote it: one table of the calls the corpus
//! measured ([`ROWS`]). A call that has no row keeps main's result, so a new row needs a cell first.
//!
//! Common to every row, because every cell has it: the call is a statement (its result is not used); the element, or the root of
//! the document, has no prefix and holds nothing but the value ([`holds_one_thing`]); a document has no declaration and one child,
//! the root; options are `PreserveWhitespace(true)`; a stream is the one `write_to_position` checks (`kept_with_options`,
//! `kept_before_value`): an OutStream made without an encoding on an empty Blob, nothing written, or the same stop once before.
//!
//! Where an element sits is no column: "Xml Stop Element Position" measured the same values for the root of a document, an
//! element in no document, and a child of each (`XmlElement_WriteTo_{Root,Detached,ChildOf*}_Namespace_u0001_NewOutStream`).

use super::char_refs::MEASURED_IN_TEXT;
use super::write_to_position::{Receiver, Written, document_form};
use super::*;
use crate::assumptions::Assumption;

#[derive(Clone, Copy, PartialEq)]
pub(super) enum Target {
    Text,
    Stream,
}

/// One measured call.
pub(super) struct Row {
    receiver: Receiver,
    writes: Written,
    options: bool,
    targets: &'static [Target],
    place: Place,
    chars: &'static [char],
    /// The assumption the call runs through, `None` when the pinned corpus has the cell.
    pub(super) assumed: Option<Assumption>,
}

const BOTH: &[Target] = &[Target::Text, Target::Stream];
const U1: &[char] = &['\u{1}'];

/// A document through its own type, with options: observations `DocOptText` and `DocOptStream`.
const fn document_with_options(place: Place, chars: &'static [char]) -> Row {
    Row {
        receiver: Receiver::Own,
        writes: Written::Document,
        options: true,
        targets: BOTH,
        place,
        chars,
        assumed: None,
    }
}

/// U+0001 in the namespace, into an OutStream.
const fn namespace(receiver: Receiver, writes: Written, options: bool, assumed: Assumption) -> Row {
    Row {
        receiver,
        writes,
        options,
        targets: &[Target::Stream],
        place: Place::OwnNamespace,
        chars: U1,
        assumed: Some(assumed),
    }
}

const ROWS: &[Row] = &[
    // corpus:"Xml Invalid Chars Paths"/ElemText_u0001_AllPaths, TextNode_u0001_AllPaths; the other characters
    // corpus:"Xml Invalid Chars Elem Paths".
    document_with_options(Place::TextInElement, MEASURED_IN_TEXT),
    // corpus:"Xml Invalid Chars Paths"/Comment_u0001_AllPaths, CData_u0001_AllPaths.
    document_with_options(Place::MarkupInElement, U1),
    // corpus:"Xml Invalid Chars Paths"/PIData_u0001_AllPaths.
    document_with_options(Place::PiInTree, U1),
    // corpus:"Xml Invalid Chars Paths"/SetAttrValue_u0001_AllPaths, AttrValue_u0001_AllPaths.
    document_with_options(Place::OwnAttribute, U1),
    // corpus:"Xml Invalid Chars Paths"/NamespaceUri_u0001_AllPaths.
    document_with_options(Place::OwnNamespace, U1),
    // corpus:"Xml Invalid Chars Paths"/NamespaceUri_u0001_AllPaths `DocStream`.
    namespace(Receiver::Own, Written::Document, false, Assumption::XmlInvalidChars),
    // corpus:"Xml Invalid Chars Paths"/NamespaceUri_u0001_AllPaths `ElemStream` (the root), corpus-pr2751:"Xml Stop Element Position"
    // `Plain` (every position).
    namespace(Receiver::Own, Written::Element, false, Assumption::XmlInvalidChars),
    // corpus:"Xml Invalid Chars Paths"/NamespaceUri_u0001_AllPaths `NodeStream` (the root), corpus-pr2751:"Xml Stop Element Position"
    // `PlainNode` (every position).
    namespace(Receiver::Node, Written::Element, false, Assumption::XmlInvalidChars),
    // corpus-pr2742:"Xml Stop Next Write Cells"/OutStream_AfterWriteTo_StoppedElemOptNamespace_Same_NoWriteOrText (the root),
    // corpus-pr2751:"Xml Stop Element Position" `Opt` (every position).
    namespace(Receiver::Own, Written::Element, true, Assumption::XmlWriteToAfterStop),
];

/// The row of the call `h.WriteTo([options,] target)` through `recv` whose check stopped at `bad`; `None`: main's result.
pub(super) fn row(
    recv: Receiver,
    h: &Handle,
    options: Option<&Value>,
    target: Target,
    used: bool,
    bad: &Unwritable,
) -> Option<&'static Row> {
    let (_, place) = bad.value_start.as_ref()?;
    // The root of a document, and the element written on its own, are level 0; what they hold is level 1.
    let level = usize::from(!matches!(place, Place::OwnAttribute | Place::OwnNamespace));
    let writes = match kind(h) {
        "XmlDocument" => document_form(h).filter(|w| *w == Written::Document)?,
        "XmlElement" => Written::Element,
        _ => return None,
    };
    let alone = match writes {
        Written::Document => children_of(h).iter().all(holds_one_thing),
        _ => holds_one_thing(h),
    };
    if used || !alone || bad.level != level || !options.is_none_or(preserves_whitespace) {
        return None;
    }
    ROWS.iter().find(|r| {
        (r.receiver, r.writes, r.options, r.place) == (recv, writes, options.is_some(), *place)
            && r.targets.contains(&target)
            && r.chars.contains(&bad.c)
    })
}

/// Whether `h.WriteTo(OutStream)` stops at a character other than U+0001 in the text that is all the root of a document holds, `h`
/// being that document or the root (corpus:"Xml Invalid Chars Elem Paths": ElemText_DocStream_Disallowed,
/// ElemText_ElemStream_Disallowed, ElemText_NodeStream_Disallowed). U+0001 is measured in more places
/// (`write_to_position::kept_before_value`).
pub(super) fn in_root_text(recv: Receiver, h: &Handle, used: bool, bad: &Unwritable) -> bool {
    let is_document = |d: &Handle| document_form(d) == Some(Written::Document);
    let root = match (recv, kind(h), parent_of(h)) {
        (Receiver::Own, "XmlDocument", _) if is_document(h) => children_of(h).first().cloned(),
        (_, "XmlElement", Some(p)) if is_document(&p) => Some(h.clone()),
        _ => None,
    };
    let in_text = matches!(bad.value_start, Some((_, Place::TextInElement)));
    !used
        && in_text
        && bad.c != '\u{1}'
        && MEASURED_IN_TEXT.contains(&bad.c)
        && root.is_some_and(|r| holds_one_thing(&r))
}

/// XmlWriteOptions on which `PreserveWhitespace(true)` was set.
pub(super) fn preserves_whitespace(options: &Value) -> bool {
    matches!(options, Value::Library(_, cell) if matches!(
        &*cell.borrow(),
        LibraryValue::XmlWriteOptions {
            preserve_whitespace: true,
            unindented: true
        }
    ))
}
