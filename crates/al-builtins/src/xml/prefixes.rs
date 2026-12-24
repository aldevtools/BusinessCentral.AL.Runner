//! Which prefix a namespace is written and named with: the declarations on an element, its ancestors and the writer's scope.
//! Issue 7208 (al-runner): corpus:"LT TF Xml Ns Prefixes" Decl7208_* and Attribute_PrefixNumbering.

use super::*;
use crate::assumptions::{Assumption, assume};

/// The prefix an attribute made with the namespace `uri` has by itself: `xml` and `xmlns` stand for their namespaces without a
/// declaration (corpus PR 2676, XmlAttribute_Name_XmlNamespace_HasPrefixXml and XmlAttribute_Create_XmlnsNamespace_IsNamedAndWrittenAsDeclaration), every
/// other namespace gives none. A name the xmlns namespace could not declare is not measured and gets none.
pub(super) fn reserved_prefix(uri: &str, local: &str) -> &'static str {
    match uri {
        XML_URI => "xml",
        XMLNS_URI if !matches!(local, "xml" | "xmlns") => "xmlns",
        _ => "",
    }
}

/// Whether an attribute in the xmlns namespace with this value is a declaration XML allows for a prefix other than `xml`.
pub(super) fn is_declarable(uri: &str) -> bool {
    !uri.is_empty() && uri != XML_URI
}

/// The prefix of `attr` is read: flags the test when only the open probe measures that prefix.
pub(super) fn note_reserved(attr: &Handle) {
    if matches!(origin_of(attr), Origin::ReservedCreate | Origin::Reserved) {
        assume(Assumption::XmlCreatedAttributePrefix);
    }
}

/// Whether `attr` is `xml:space` with a value other than the two it takes.
fn is_invalid_xml_space(attr: &Handle) -> bool {
    with(attr, |d| {
        matches!(d, XData::Attribute { local, ns, value, .. }
            if ns == XML_URI && local == "space" && !matches!(value.as_str(), "default" | "preserve"))
    })
}

/// The one write of an invalid `xml:space` that is measured: `XmlElement.WriteTo(Text)` of an element without a prefix, a
/// namespace, a parent or a child, whose only attribute `XmlAttribute.Create` made. It raises (corpus PR 2676,
/// XmlElement_WriteTo_XmlSpaceInvalidValue_Throws). [`check_reserved`] refuses the others.
pub(super) fn check_xml_space(h: &Handle) -> Result<(), Signal> {
    let only = with(h, |d| match d {
        XData::Element {
            prefix,
            ns,
            attrs,
            children,
            ..
        } if prefix.is_empty() && ns.is_empty() && children.is_empty() && attrs.len() == 1 => attrs.first().cloned(),
        _ => None,
    });
    match only {
        Some(attr)
            if parent_of(h).is_none() && origin_of(&attr) == Origin::ReservedCreate && is_invalid_xml_space(&attr) =>
        {
            assume(Assumption::XmlCreatedAttributePrefix);
            Err(nav_argument())
        }
        _ => Ok(()),
    }
}

/// The writer meets `attr`. One that was read, or that has no reserved prefix, is written as before.
pub(super) fn check_reserved(attr: &Handle) -> Result<(), Signal> {
    if !matches!(origin_of(attr), Origin::ReservedCreate | Origin::Reserved) {
        return Ok(());
    }
    assume(Assumption::XmlCreatedAttributePrefix);
    if is_invalid_xml_space(attr) {
        return unsupported("writing an xml:space attribute with a value other than default and preserve (not pinned)");
    }
    let undeclarable = with(attr, |d| {
        matches!(d, XData::Attribute { local, ns, value, .. }
            if ns == XMLNS_URI && local != "xml" && !is_declarable(value))
    });
    if undeclarable {
        return unsupported("writing a declaration of an empty or the XML namespace (not pinned)");
    }
    Ok(())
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
/// `None` for every other shape.
pub(super) fn attached_prefix(h: &Handle) -> Option<String> {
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
