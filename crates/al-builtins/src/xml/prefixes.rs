//! Which prefix a namespace is written and named with: the declarations on an element, its ancestors and the writer's scope.
//! Issue 7208 (al-runner): corpus:"LT TF Xml Ns Prefixes" Decl7208_* and Attribute_PrefixNumbering.

use super::*;
use crate::assumptions::{Assumption, assume};

/// The prefix an attribute made with the namespace `uri` has by itself: `xml` and `xmlns` stand for their namespaces without a
/// declaration, whether `XmlAttribute.Create`, `XmlElement.SetAttribute` or `XmlAttributeCollection.Set` made it (corpus PR 2676,
/// XmlAttribute_Name_XmlNamespace_HasPrefixXml, XmlAttribute_Create_XmlnsNamespace_IsNamedAndWrittenAsDeclaration,
/// XmlAttributeCollection_Set_Namespace_NamesTheAttribute); every other namespace gives none.
pub(super) fn reserved_prefix(uri: &str) -> Option<&'static str> {
    match uri {
        XML_URI => Some("xml"),
        XMLNS_URI => Some("xmlns"),
        _ => None,
    }
}

/// Whether XML allows an attribute `local` in the xmlns namespace to declare `uri`: no default declaration, `xml` for its own
/// namespace only, and no other prefix for an empty or a reserved namespace. BC raises the argument error for the others
/// (corpus PR 2676, XmlAttribute_Create_ReservedNamespace_EachShape, XmlElement_SetAttribute_InvalidDeclaration_Throws).
pub(super) fn is_declarable(local: &str, uri: &str) -> bool {
    local != "xmlns" && !uri.is_empty() && uri != XMLNS_URI && (local == "xml") == (uri == XML_URI)
}

/// The prefix of `attr` is read: flags the test when only the open probe measures that prefix.
pub(super) fn note_reserved(attr: &Handle) {
    if origin_of(attr) == Origin::Reserved {
        assume(Assumption::XmlCreatedAttributePrefix);
    }
}

/// The prefix of the first declaration for `uri` that is in scope of `h`, the element's own declarations in the order they were
/// added first, then its ancestors' (`XElement.GetPrefixOfNamespace`). A default namespace declaration gives the empty prefix
/// (corpus:"Probe Xml Contracts"/XmlElement_NamespaceLookups). `None` when no element declares it.
pub(super) fn declared_prefix(h: &Handle, uri: &str) -> Option<String> {
    let mut cur = Some(h.clone());
    while let Some(e) = cur {
        for at in attrs_of(&e) {
            let hit = with(&at, |d| match d {
                XData::Attribute {
                    prefix,
                    local,
                    ns,
                    value,
                } if ns == XMLNS_URI && value == uri => Some(if prefix == "xmlns" {
                    local.clone()
                } else {
                    String::new()
                }),
                _ => None,
            });
            if hit.is_some() {
                return hit;
            }
        }
        cur = parent_of(&e);
    }
    None
}

/// The `Name` of an element or attribute that has a namespace but no prefix of its own (made by `Create`): the prefix a
/// declaration in scope gives it, else a colon alone (corpus:"LT TF Xml Ns Prefixes" Decl7208_* `*_name`, `*_k2`,
/// Attribute_PrefixNumbering `names_after_add`). An attribute that has no parent yet is named with `p0`
/// (Attribute_PrefixNumbering `detached`); one that is attached and finds a declaration: [`attached_prefix`].
pub(super) fn unprefixed_name(h: &Handle, local: &str, ns: &str, is_attribute: bool) -> Result<String, Signal> {
    if is_attribute {
        let Some(parent) = parent_of(h) else {
            return Ok(format!("p0:{local}"));
        };
        return match declared_prefix(&parent, ns) {
            None => Ok(format!(":{local}")),
            Some(_) => match attached_prefix(h) {
                Some(p) => Ok(format!("{p}:{local}")),
                None => unsupported("Name of an attached attribute whose namespace is declared (not pinned)"),
            },
        };
    }
    // An element read with a prefix is named by the first declaration too, not by the prefix it was written with
    // (Decl7208_TwoPrefixes `pq_rtname`: `<q:name xmlns:p="urn:x" xmlns:q="urn:x" />` reads `p:name`).
    let own = with(h, |d| match d {
        XData::Element { prefix, .. } => prefix.clone(),
        _ => String::new(),
    });
    Ok(match declared_prefix(h, ns) {
        Some(p) if !p.is_empty() => format!("{p}:{local}"),
        None if !own.is_empty() => format!("{own}:{local}"),
        _ => format!(":{local}"),
    })
}

/// The prefix BC names the attached attribute `h` with, when `XmlAttribute.Create(Name, NamespaceUri, Value)` made it and it
/// sits on an element without a prefix, a namespace or a parent: the first declaration of its namespace on the element, else none.
/// Pinned without a declaration and with one that was there before the attribute
/// (corpus:"LT XmT Attributes"/Attribute_Create_Namespace_Prefixes `two_ns_names`, `declared_name`, `declared_get`); one added after it,
/// two, or one of another namespace is measured by corpus PR 2676, XmlAttribute_NamespacePrefix_IsTheFirstDeclarationOfItsNamespace.
///
/// Every other shape of an attribute `Create` or `SetAttribute` made is named by the declarations in scope, as it is written
/// ([`looked_up_prefix`]). `None` for the rest.
pub(super) fn attached_prefix(h: &Handle) -> Option<String> {
    create_on_bare_element(h).or_else(|| looked_up_prefix(h))
}

/// What the declarations of an element and its ancestors give an attribute in the namespace `uri`.
pub(super) enum Declared {
    /// No prefix is declared for it; a default namespace declaration never names an attribute.
    No,
    /// One prefix, not bound again closer to the element.
    One(String),
    /// Two declarations, or one whose prefix is bound again closer: not measured.
    Unclear,
}

/// The prefix declared for an attribute in `uri` on `from` or an ancestor (assumed `xml-made-up-prefix`, corpus PR 3069,
/// X10, X12, X13).
pub(super) fn declared_for_attribute(from: &Handle, uri: &str) -> Declared {
    match &declarations_of(from, uri)[..] {
        [] => Declared::No,
        [(prefix, false)] => Declared::One(prefix.clone()),
        _ => Declared::Unclear,
    }
}

/// The prefixes declared for `uri` on `from` and its ancestors, the nearest element's first and on one element in the
/// order they were added; each with whether its prefix is bound again closer to `from`.
pub(super) fn declarations_of(from: &Handle, uri: &str) -> Vec<(String, bool)> {
    let (mut bound, mut found) = (Vec::<String>::new(), Vec::new());
    let mut cur = Some(from.clone());
    while let Some(e) = cur {
        for at in attrs_of(&e) {
            let declaration = with(&at, |d| match d {
                XData::Attribute {
                    prefix,
                    local,
                    ns,
                    value,
                } if ns == XMLNS_URI && prefix == "xmlns" => Some((local.clone(), value == uri)),
                _ => None,
            });
            let Some((p, ours)) = declaration else { continue };
            if ours {
                found.push((p.clone(), bound.contains(&p)));
            }
            bound.push(p);
        }
        cur = parent_of(&e);
    }
    found
}

/// The prefix of an attached attribute that has none of its own, looked up when it is read: the declared one, else empty
/// (assumed `xml-made-up-prefix`, corpus PR 3069, X01, X03, X06, X10, X20).
fn looked_up_prefix(h: &Handle) -> Option<String> {
    if !matches!(origin_of(h), Origin::Create | Origin::SetAttribute) {
        return None;
    }
    let uri = with(h, |d| match d {
        XData::Attribute { prefix, ns, .. } if prefix.is_empty() && !ns.is_empty() => Some(ns.clone()),
        _ => None,
    })?;
    let prefix = match declared_for_attribute(&parent_of(h)?, &uri) {
        Declared::No => String::new(),
        Declared::One(p) => p,
        Declared::Unclear => return None,
    };
    assume(Assumption::XmlMadeUpPrefix);
    Some(prefix)
}

fn create_on_bare_element(h: &Handle) -> Option<String> {
    if origin_of(h) != Origin::Create {
        return None;
    }
    let owner = parent_of(h).filter(|e| parent_of(e).is_none())?;
    if !with(
        &owner,
        |d| matches!(d, XData::Element { prefix, ns, .. } if prefix.is_empty() && ns.is_empty()),
    ) {
        return None;
    }
    let uri = with(h, |d| match d {
        XData::Attribute { ns, .. } => ns.clone(),
        _ => String::new(),
    });
    let attrs = attrs_of(&owner);
    let at = attrs.iter().position(|a| Rc::ptr_eq(a, h))?;
    let declarations: Vec<usize> = (0..attrs.len()).filter(|&i| is_xmlns_decl(&attrs[i])).collect();
    let prefix = declared_prefix(&owner, &uri);
    // An element without a namespace has no default declaration.
    if prefix.as_deref() == Some("") {
        return None;
    }
    let pinned = declarations.is_empty() || (declarations.len() == 1 && declarations[0] < at && prefix.is_some());
    if !pinned {
        assume(Assumption::XmlCreatedAttributePrefix);
    }
    Some(prefix.unwrap_or_default())
}

/// The prefix the writer uses for `uri` from its scope: the last declaration that is still visible and has a prefix
/// (corpus:"LT TF Xml Ns Prefixes"/Decl7208_TwoPrefixes `pq_txt`, `qp_txt`).
pub(super) fn scope_prefix(scope: &[(String, String)], uri: &str) -> Option<String> {
    scope
        .iter()
        .rev()
        .find(|(p, u)| {
            !p.is_empty() && u == uri && scope.iter().rev().find(|(q, _)| q == p).map(|(_, v)| v.as_str()) == Some(uri)
        })
        .map(|(p, _)| p.clone())
}
