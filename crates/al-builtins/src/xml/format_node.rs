//! `Format` of an XML value: the markup of the node, or the error of a variable nobody assigned.

use super::*;

/// `Format` of an `XmlDocumentType` or `XmlDeclaration`: its markup. An unassigned variable raises `NotInitialized` naming
/// `XmlNode` (corpus:"LT P83 DocType Errors"/FormatOfUninitialisedAndInitialised). That pin has a type made with four
/// arguments; `Format` of one made with fewer is assumption `xml-document-type-optional-parts`.
pub fn format_node(h: &Handle) -> Result<String, Signal> {
    if matches!(&*h.borrow(), LibraryValue::Empty) {
        return Err(uninitialized("XmlNode"));
    }
    if with(h, |d| matches!(d, XData::DocType { args: 1..=3, .. })) {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlDocumentTypeOptionalParts);
    }
    serialize(h)
}

/// `Format(X)` of an argument typed XmlDocument, XmlElement, XmlAttribute, XmlText or XmlNode (lowering picks
/// `System.FormatXmlNode#1` for it, so a Variant that holds one does not come here). `None` for every state the corpus does not
/// measure; the caller then refuses as for any value without a pinned format.
/// - A variable nobody assigned raises: a document InvalidOperation, an element and a node NotInitialized naming `XmlNode`
///   (corpus:"LT XmT Entities Misc"/Format_Of_Uninitialized). One that Clear emptied, or that a call left empty, is not measured.
/// - An assigned one gives its markup (corpus:"LT XmT Entities Misc"/Format_Of_XmlTypes) for the four nodes [`measured`] names.
pub fn format_typed(v: &Value) -> Option<Result<String, Signal>> {
    let Value::Library(name, h) = v else { return None };
    if matches!(&*h.borrow(), LibraryValue::Empty) {
        return match name.as_str() {
            _ if !emptied::untouched(v) => None,
            "XmlDocument" => Some(serialize(&new_node(XData::Document {
                decl: None,
                children: Vec::new(),
            }))),
            "XmlElement" | "XmlNode" => Some(Err(uninitialized("XmlNode"))),
            _ => None,
        };
    }
    (is_xml(h) && kind(h) == name.as_str() && measured(h)).then(|| serialize(h))
}

/// The nodes Format_Of_XmlTypes formats: `<a/>` read as a document ([`lone_root`]), its root element, and an attribute without a
/// namespace and a text that never had a parent, whose value is written as it is.
fn measured(h: &Handle) -> bool {
    let as_written = |value: &str, escape: fn(&str, &mut String)| {
        let mut out = String::new();
        escape(value, &mut out);
        out == value
            && !value.trim().is_empty()
            && !value
                .chars()
                .any(|c| c.is_control() || matches!(c, '\u{FFFE}' | '\u{FFFF}'))
    };
    match kind(h) {
        "XmlDocument" => lone_root(h).is_some(),
        "XmlElement" => parent_of(h).is_some_and(|doc| lone_root(&doc).is_some()),
        "XmlAttribute" => {
            never_attached(h)
                && attribute_without_namespace(h)
                && with(
                    h,
                    |d| matches!(d, XData::Attribute { value, .. } if as_written(value, escape_attr)),
                )
        }
        "XmlText" => never_attached(h) && with(h, |d| matches!(d, XData::Text(t) if as_written(t, escape_dom_text))),
        _ => false,
    }
}

/// Marks a document `XmlDocument.ReadFrom(Text, var Document)` read, and its root, when it is one bare element.
pub(super) fn mark_read_bare(doc: &Handle) {
    if let Some(root) = bare_root(doc) {
        set_origin(doc, Origin::ReadBare);
        set_origin(&root, Origin::ReadBare);
    }
}

/// The root of a document that was read from text as `<a/>` and that nothing was added to. `None` for every other document, one
/// built by Create and Add among them, and for what is no document.
pub(super) fn lone_root(doc: &Handle) -> Option<Handle> {
    let read = |h: &Handle| matches!(&*h.borrow(), LibraryValue::Xml(c) if c.origin == Origin::ReadBare);
    bare_root(doc).filter(|root| read(doc) && read(root))
}

/// The root of a document without a declaration whose one child is an element without a prefix, a namespace, attributes, child
/// nodes or an end tag of its own.
fn bare_root(doc: &Handle) -> Option<Handle> {
    let LibraryValue::Xml(XmlCell {
        data: XData::Document { decl: None, children },
        ..
    }) = &*doc.borrow()
    else {
        return None;
    };
    let [root] = children.as_slice() else { return None };
    let bare = with(root, |d| {
        matches!(d, XData::Element { prefix, ns, attrs, children, end_tag: EndTag::No, .. }
            if prefix.is_empty() && ns.is_empty() && attrs.is_empty() && children.is_empty())
    });
    bare.then(|| root.clone())
}
