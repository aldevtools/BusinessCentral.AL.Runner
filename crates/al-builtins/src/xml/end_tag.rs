//! The end-tag mark of an element: the one fact it has besides its child nodes.
//!
//! BC writes an element with no child node `<P />` and answers IsEmpty Yes, unless the element carries the mark: then it writes
//! `<P></P>` and answers IsEmpty No. With a child node the mark shows nowhere. The measured rules, identical on the three
//! supported majors (corpus branch p1219-probe-train, tests/al-language/xml/XmlEmptyStringStates.al, and the test codeunit
//! corpus-pr2393:"LT PnA Xml Empty Text"):
//! - set by an empty string given as content (`give`: `Create`, `Add`, `AddFirst`, `ReplaceNodes`, `ReplaceWith` of the only
//!   child) and by reading `<a></a>` (`EndTag::Parsed`, set in `parse.rs`); both give the same state;
//! - cleared when the element loses its last child node (`children_gone`: `Remove`, `ReplaceWith`) and by `RemoveNodes` and
//!   `ReplaceNodes` (`clear`); an attribute adds no child node and keeps it.
//!
//! The two sources differ only for the difference to main (which kept the empty string as an empty text node): what a run
//! sees of that is flagged (`assumptions/xml-empty-string-content.rs`), what a parsed `<a></a>` shows is as on main.

use super::*;
use crate::assumptions::{Assumption, assume};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EndTag {
    /// No mark: `<a />`, IsEmpty Yes without child nodes.
    No,
    /// Read from `<a></a>`.
    Parsed,
    /// An empty string was given as content (`give`); main kept it as an empty text node.
    Given,
}

pub(super) fn end_tag_of(h: &Handle) -> EndTag {
    with(h, |d| match d {
        XData::Element { end_tag, .. } => *end_tag,
        _ => EndTag::No,
    })
}

fn set(h: &Handle, to: EndTag) {
    with(h, |d| {
        if let XData::Element { end_tag, .. } = d {
            *end_tag = to;
        }
    });
}

/// An empty string was given to `container` (`Content`). An element that has no child node afterwards carries the mark (corpus:
/// corpus-pr2393:"LT PnA Xml Empty Text"/Element_Create_EmptyContent_AddsNoChildNode, Element_Add_EmptyString_AddsNoChildNode,
/// Element_AddFirst_EmptyString_AddsNoChildNode, Element_ReplaceNodes_EmptyString_RemovesChildren,
/// Element_ReplaceWith_EmptyString_ReplacesWithNoNode). Written text and IsEmpty are what main answered for the empty text node it kept
/// (corpus:"LT XmT Element"/IsEmpty_States `create_empty_text`), so a run that only writes it or asks IsEmpty stays unflagged. An
/// empty string next to other content, or into a container that has children, shows in the child list: flagged.
pub(super) fn settle_empty_string(container: &Handle, empty_string: bool) {
    if !empty_string {
        return;
    }
    let held = children_of(container).is_empty() && matches!(kind(container), "XmlElement");
    if held {
        set(container, EndTag::Given);
    } else {
        assume(Assumption::XmlEmptyStringContent);
    }
}

/// A child node went into `h`. A `Given` mark is gone: main kept the empty text node next to it (flagged). A `Parsed` mark stays
/// as it did on main.
pub(super) fn child_inserted(h: &Handle) {
    if end_tag_of(h) == EndTag::Given {
        assume(Assumption::XmlEmptyStringContent);
        set(h, EndTag::No);
    }
}

/// A child node left `h` (`detach`). The element that lost its last one is `<a />` again, whatever the mark was
/// (XmlEmptyStringStates.al `Element_ChildrenAddedAndRemoved_*`, `Element_TextNodes_*`); main kept `<a></a>` for a parsed one
/// (flagged).
pub(super) fn children_gone(h: &Handle) {
    if end_tag_of(h) == EndTag::Parsed && children_of(h).is_empty() {
        assume(Assumption::XmlEmptyStringContent);
        set(h, EndTag::No);
    }
}

/// `RemoveNodes`, and `ReplaceNodes` before its new content: `<a />` whatever the mark was (XmlEmptyStringStates.al
/// `Element_ReplaceNodes_*`; corpus-pr2393:"LT PnA Xml Empty Text"/Element_RemoveNodes_ClearsEmptyState). A parsed mark main kept is flagged.
pub(super) fn clear(h: &Handle) {
    if end_tag_of(h) == EndTag::Parsed {
        assume(Assumption::XmlEmptyStringContent);
    }
    set(h, EndTag::No);
}

/// The child nodes of `h`, for a reader that lists them: an element given an empty string lists none where main listed an
/// empty text node (flagged).
pub(super) fn observed_children(h: &Handle) -> Vec<Handle> {
    if end_tag_of(h) == EndTag::Given {
        assume(Assumption::XmlEmptyStringContent);
    }
    children_of(h)
}

/// IsEmpty of an element: no child node and no mark. A parsed mark answers as main did only for the root of a document without
/// attribute, namespace or prefix (corpus:"LT XmT Element"/IsEmpty_States); every other parsed element is measured only by
/// corpus-pr2393:"LT PnA Xml Empty Text"/Element_Read_EndTagVsSelfClosing_IsEmptyAtAnyDepth (flagged).
pub(super) fn element_is_empty(h: &Handle) -> bool {
    let (tag, plain) = with(h, |d| match d {
        XData::Element {
            end_tag,
            attrs,
            prefix,
            ns,
            ..
        } => (*end_tag, attrs.is_empty() && prefix.is_empty() && ns.is_empty()),
        _ => (EndTag::No, false),
    });
    let childless = children_of(h).is_empty();
    if tag == EndTag::Parsed && childless {
        let root = plain && parent_of(h).is_some_and(|p| with(&p, |d| matches!(d, XData::Document { .. })));
        if !root {
            assume(Assumption::XmlEmptyStringContent);
        }
    }
    tag == EndTag::No && childless
}
