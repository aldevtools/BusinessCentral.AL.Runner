//! Natives that test node kinds and list children and descendants.

use super::*;
use crate::assumptions::{Assumption, assume};

pub(super) fn as_token(tag: &'static str, r: Option<&mut Value>) -> NResult {
    Ok(tagged(tag, recv(r)?))
}
pub(super) fn as_xml_node(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(node) = unassigned_element::as_xml_node(&r, a, c.ret_used()) {
        return Ok(node);
    }
    // An unassigned document type or declaration converts to an unassigned node (corpus:"LT P83 DocType Errors"/Uninitialised_SettersAndMethods).
    if let Some(Value::Library(name, h)) = r.as_deref() {
        if matches!(&*h.borrow(), LibraryValue::Empty) && matches!(name.as_str(), "XmlDocumentType" | "XmlDeclaration")
        {
            return Ok(tagged("XmlNode", h.clone()));
        }
    }
    as_token("XmlNode", r)
}

macro_rules! node_kind {
    ($is:ident, $as:ident, $kind:literal) => {
        pub(super) fn $is(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
            let h = recv(r)?;
            Ok(Value::Boolean(kind(&h) == $kind))
        }
        pub(super) fn $as(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
            let h = recv(r)?;
            if kind(&h) == $kind {
                Ok(tagged($kind, h))
            } else {
                // corpus:"PA Xml Contracts"/XPath_CountsForPaths (AsXmlElement on an attribute and on a text).
                Err(error(
                    format!(
                        "Unable to convert from Microsoft.Dynamics.Nav.Runtime.Nav{} to Microsoft.Dynamics.Nav.Runtime.Nav{}.",
                        kind(&h),
                        $kind
                    ),
                    "Conversion",
                ))
            }
        }
    };
}
node_kind!(is_attribute, as_attribute, "XmlAttribute");
node_kind!(is_cdata, as_cdata, "XmlCData");
node_kind!(is_comment, as_comment, "XmlComment");
node_kind!(is_declaration, as_declaration, "XmlDeclaration");
node_kind!(is_doctype, as_doctype, "XmlDocumentType");
node_kind!(is_document_node, as_document, "XmlDocument");
node_kind!(is_element_node, as_element_node, "XmlElement");

/// An unassigned or cleared XmlNode is no element, and AsXmlElement of it raises a Conversion error (corpus branch
/// al-runtime-rs-staging-ul b753d3fb7a, corpus:"LT UL Clear Xml Ref"/ClearXmlNode_SecondVariable ClearXmlNode_SecondVariable).
pub(super) fn is_element(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(yes) = unassigned_element::is_xml_element(&r, c.ret_used()) {
        return Ok(yes);
    }
    if unassigned(&r, "XmlNode") {
        // Pinned by corpus:"LT UL Clear Xml Ref" (was assumption `clear-xml-ref`).
        return Ok(Value::Boolean(false));
    }
    is_element_node(c, r, a)
}
pub(super) fn as_element(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if unassigned(&r, "XmlNode") {
        // Pinned by corpus:"LT UL Clear Xml Ref" (was assumption `clear-xml-ref`).
        return Err(error(
            "Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavXmlNode to Microsoft.Dynamics.Nav.Runtime.NavXmlElement.",
            "Conversion",
        ));
    }
    as_element_node(c, r, a)
}
node_kind!(is_pi, as_pi, "XmlProcessingInstruction");

/// `IsXmlText` is true for a text node only; a CDATA section is not text
/// (corpus:"Probe Xml Contracts"/XmlNode_CDataIsNotText).
/// A never-assigned XmlNode is no text and no document, with no error (corpus:"LT XmT Nodes"/Node_Uninitialized Node_Uninitialized
/// `is_text`, `is_doc`; IsXmlText also after a SelectSingleNode that found nothing, corpus:"LT XmT XPath Namespaces"/SelectSingleNode_Missing_Into_Unassigned
/// SelectSingleNode_Missing_Into_Unassigned). A cleared one, and IsXmlDocument after a SelectSingleNode that found nothing,
/// are not measured and answer as before (`emptied`). IsXmlElement has its own pin in `is_element`.
pub(super) fn is_document(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if emptied::never_assigned(&r) {
        return Ok(Value::Boolean(false));
    }
    is_document_node(c, r, a)
}
pub(super) fn is_text(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    if emptied::never_assigned(&r) || emptied::not_found(&r) {
        return Ok(Value::Boolean(false));
    }
    let h = recv(r)?;
    Ok(Value::Boolean(kind(&h) == "XmlText"))
}
pub(super) fn as_text(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let h = recv(r)?;
    if kind(&h) == "XmlText" {
        Ok(tagged("XmlText", h))
    } else {
        Err(error(
            format!(
                "Unable to convert from Microsoft.Dynamics.Nav.Runtime.Nav{} to Microsoft.Dynamics.Nav.Runtime.NavXmlText.",
                kind(&h)
            ),
            "Conversion",
        ))
    }
}

pub(super) fn has_attributes(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    Ok(Value::Boolean(!attrs_of(&recv(r)?).is_empty()))
}

pub(super) fn has_elements(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let h = recv(r)?;
    Ok(Value::Boolean(
        children_of(&h)
            .iter()
            .any(|c| with(c, |d| matches!(d, XData::Element { .. }))),
    ))
}

pub(super) fn is_empty(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::IsEmpty, a, c.ret_used())?;
    let h = recv(r)?;
    // corpus:"LT XmT Element"/IsEmpty_States IsEmpty_States: `<a/>` and `<a x="1"/>` are empty, a parsed root `<a></a>` is not.
    // An element that holds the empty string (`open`: parsed `<a></a>`, or given an empty string, see `element_content`) answers
    // No with its attributes, namespace and prefix, at the root and nested (corpus-pr2393:"LT PnA Xml Empty Text" `c1`..`c11`, `c95`..`c99`,
    // `read3`..`read5`). One that got a child later (`filled`) is not measured and answers from its children, as every other node.
    let (holds_empty_string, held, plain) = with(&h, |d| match d {
        XData::Element {
            open,
            filled,
            held_empty_string,
            attrs,
            prefix,
            ns,
            ..
        } => (
            *open && !*filled,
            *held_empty_string,
            attrs.is_empty() && prefix.is_empty() && ns.is_empty(),
        ),
        _ => (false, false, false),
    });
    let pinned_root = plain && parent_of(&h).is_some_and(|p| with(&p, |d| matches!(d, XData::Document { .. })));
    if holds_empty_string && !held && !pinned_root {
        assume(Assumption::XmlEmptyStringContent);
    }
    Ok(Value::Boolean(!holds_empty_string && children_of(&h).is_empty()))
}

pub(super) fn inner_text_fn(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    // corpus:"LT XmT Element"/Default_Element_Uninitialized Default_Element_Uninitialized `inner`.
    if unassigned(&r, "XmlElement") {
        return Err(uninitialized("XmlElement"));
    }
    let mut s = String::new();
    inner_text(&recv(r)?, &mut s);
    Ok(Value::Text(s.into()))
}

pub(super) fn inner_xml(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::InnerXml, a, c.ret_used())?;
    let h = recv(r)?;
    Ok(Value::Text(serialize_inner(&h)?.into()))
}

pub(super) fn child_elements(h: &Handle, name: Option<(&str, Option<&str>)>) -> Vec<Handle> {
    children_of(h)
        .into_iter()
        .filter(|c| {
            with(c, |d| match (d, name) {
                (XData::Element { .. }, None) => true,
                (XData::Element { local, ns, .. }, Some((n, uri))) => local == n && ns == uri.unwrap_or(""),
                _ => false,
            })
        })
        .collect()
}

pub(super) fn get_child_elements(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::GetChildElements, a, c.ret_used())?;
    let h = recv(r)?;
    Ok(match a.len() {
        0 => list_from(child_elements(&h, None), ListCall::ChildElements, &h),
        1 => {
            let n = arg_text(a, 0)?;
            check_name(&n)?;
            list_from(child_elements(&h, Some((&n, None))), ListCall::ChildElementsNamed, &h)
        }
        _ => {
            let (n, u) = (arg_text(a, 0)?, arg_text(a, 1)?);
            verify_ncname(&n)?;
            list_of(child_elements(&h, Some((&n, Some(&u)))))
        }
    })
}

pub(super) fn get_child_nodes(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::GetChildNodes, a, c.ret_used())?;
    let h = recv(r)?;
    Ok(list_from(observed_children(&h), ListCall::ChildNodes, &h))
}

pub(super) fn all_descendants(h: &Handle, out: &mut Vec<Handle>) {
    for c in observed_children(h) {
        out.push(c.clone());
        all_descendants(&c, out);
    }
}

pub(super) fn get_descendant_nodes(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let mut v = Vec::new();
    all_descendants(&recv(r)?, &mut v);
    Ok(list_of(v))
}

pub(super) fn get_descendant_elements(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    let mut v = Vec::new();
    all_descendants(&h, &mut v);
    let want: Option<(String, String)> = match a.len() {
        0 => None,
        1 => {
            let n = arg_text(a, 0)?;
            check_name(&n)?;
            Some((n, String::new()))
        }
        _ => {
            let (n, u) = (arg_text(a, 0)?, arg_text(a, 1)?);
            verify_ncname(&n)?;
            Some((n, u))
        }
    };
    v.retain(|c| {
        with(c, |d| match (d, &want) {
            (XData::Element { .. }, None) => true,
            (XData::Element { local, ns, .. }, Some((n, u))) => local == n && ns == u,
            _ => false,
        })
    });
    Ok(match want {
        None => list_from(v, ListCall::DescendantElements, &h),
        Some(_) => list_of(v),
    })
}

/// Whether a Variant that holds an XmlNode holds an element (see `native::variant_is`).
pub(crate) fn variant_node_is_element(c: &mut dyn Ctx, r: Option<&mut Value>) -> Result<bool, Signal> {
    Ok(matches!(is_element(c, r, &mut [])?, Value::Boolean(true)))
}
