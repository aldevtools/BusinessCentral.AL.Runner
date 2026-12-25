//! How `XmlElement.InnerXml` writes a character XML 1.0 does not allow: the kind of node that holds it decides, whatever stands
//! beside it and however deep it is. A text and an attribute value write a character reference; a comment, CDATA or processing
//! instruction keeps the character (`Writer::node` writes those).
//!
//! - The only child of the element, a text: pinned (corpus:"Xml Invalid Chars Paths"/ElemText_u0001_AllPaths,
//!   /TextNode_u0001_AllPaths; corpus:"Xml Invalid Chars Elem Paths"/ElemText_InnerXml_Disallowed).
//! - A text beside other nodes, and a text or attribute inside a child element: assumption `xml-innerxml-char-refs`.
//! - An element with a prefix or attributes above the value, another character or another attribute shape: not measured, the
//!   character stays as it was given.

use super::declared_encoding::DeclaredEncoding;
use super::parse::is_invalid_xml_char;
use super::*;
use crate::assumptions::{Assumption, assume};

/// The characters XML 1.0 does not allow that the corpus wrote as the text of an element on every path
/// (corpus:"Xml Invalid Chars Elem Paths"). Half of a surrogate pair is refused when the element is made.
pub(super) const MEASURED_IN_TEXT: &[char] = &['\u{1}', '\u{8}', '\u{B}', '\u{C}', '\u{1F}', '\u{FFFE}', '\u{FFFF}'];

/// Those corpus PR 2644 wrote beside other nodes and in child elements.
const MEASURED_INSIDE: &[char] = &['\u{1}', '\u{1F}', '\u{FFFE}'];

/// Which values the writer writes with character references.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum CharRefs {
    /// None: not `InnerXml`, or below an element that is not measured.
    No,
    /// The text that is all the element holds.
    OnlyText,
    /// Every text, and the attribute of a child element that has nothing else.
    Content,
    /// Not `InnerXml`: in every text of an element, the characters up to U+FFFF the encoding has no byte for
    /// (`declared_encoding::with_references`).
    Unheld(DeclaredEncoding),
}

impl CharRefs {
    /// For the content of the element `h` that `InnerXml` is read from.
    pub(super) fn of_inner(h: &Handle) -> CharRefs {
        let children = children_of(h);
        let only_text = matches!(children.as_slice(), [c] if with(c, |d| matches!(d, XData::Text(_))));
        with(h, |d| match d {
            XData::Element { prefix, ns, attrs, .. } if prefix.is_empty() && ns.is_empty() && attrs.is_empty() => {
                if only_text {
                    CharRefs::OnlyText
                } else {
                    CharRefs::Content
                }
            }
            _ => CharRefs::No,
        })
    }

    /// For the content of a child element: measured without a prefix and without attributes, with or without a namespace.
    pub(super) fn inside(self, prefix: &str, attrs: &[Handle]) -> CharRefs {
        if matches!(self, CharRefs::Unheld(_)) || (prefix.is_empty() && attrs.is_empty()) {
            self
        } else {
            CharRefs::No
        }
    }

    /// The text `s`, already escaped.
    pub(super) fn text(self, s: String) -> String {
        match self {
            CharRefs::No => s,
            CharRefs::Unheld(enc) => {
                let mut out = String::with_capacity(s.len());
                for c in s.chars() {
                    if enc.holds(c) || c > '\u{FFFF}' {
                        out.push(c);
                    } else {
                        push_ref(c, &mut out);
                    }
                }
                out
            }
            CharRefs::OnlyText => with_refs(&s, MEASURED_IN_TEXT).unwrap_or(s),
            CharRefs::Content => match with_refs(&s, MEASURED_INSIDE) {
                Some(written) => {
                    assume(Assumption::XmlInnerXmlCharRefs);
                    written
                }
                None => s,
            },
        }
    }

    /// The value of the attribute `a` of the element with `prefix`, `attrs` and `children`, escaped. `InnerXml` keeps a tab
    /// that `WriteTo` writes as `&#x9;` (corpus PR 2644, `child attribute u0009`), when the element has no prefix, no content and
    /// no other attribute, with or without a namespace, whatever stands beside it (corpus PRs 2644 and 2688).
    pub(super) fn attribute(self, a: &str, prefix: &str, attrs: &[Handle], children: &[Handle]) -> String {
        let mut s = String::new();
        escape_attr(a, &mut s);
        let plain = |a: &Handle| {
            with(a, |d| {
                matches!(d, XData::Attribute { prefix, local, ns, .. }
                    if prefix.is_empty() && ns.is_empty() && local != "xmlns")
            })
        };
        let measured = self == CharRefs::Content
            && prefix.is_empty()
            && children.is_empty()
            && matches!(attrs, [only] if plain(only));
        if !measured {
            return s;
        }
        let written = with_refs(&s, MEASURED_INSIDE);
        if written.is_none() && (!a.contains('\t') || a.chars().any(is_invalid_xml_char)) {
            return s;
        }
        assume(Assumption::XmlInnerXmlCharRefs);
        // An ampersand of the value is written `&amp;`, so each `&#x9;` here is a tab.
        written.unwrap_or(s).replace("&#x9;", "\t")
    }
}

/// `c` as a character reference in capital hex digits.
fn push_ref(c: char, out: &mut String) {
    out.push_str(&format!("&#x{:X};", u32::from(c)));
}

/// `s` with each character of `measured` as a character reference in capital hex digits, `&#x1;`, `&#x1F;`. `None` when it holds
/// none of them, or also another character XML 1.0 does not allow: such a value is not measured.
fn with_refs(s: &str, measured: &[char]) -> Option<String> {
    let mut found = false;
    let mut out = String::with_capacity(s.len());
    for c in s.chars() {
        if measured.contains(&c) {
            found = true;
            push_ref(c, &mut out);
        } else if is_invalid_xml_char(c) {
            return None;
        } else {
            out.push(c);
        }
    }
    found.then_some(out)
}
