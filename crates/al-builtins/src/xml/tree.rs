//! Natives that add, remove, replace and navigate to nodes.

use super::*;
use crate::assumptions::{Assumption, assume};
use std::borrow::Cow;

// ----- structure

pub(super) fn add(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // Add of one node to an unassigned XmlElement raises NotInitialized (corpus:"LT XmT Element"/Default_Element_Uninitialized Default_Element_Uninitialized
    // `add`, an XmlText); other arguments are not pinned and stay refused below.
    if unassigned(&r, "XmlElement") && matches!(a, [Value::Library(_, v)] if is_xml(v)) {
        return Err(uninitialized("XmlElement"));
    }
    let h = recv(r)?;
    reject_unassigned_element_content(&h, a, "Add")?;
    // A document type with no value before it raises before a later value is read: the call is handled as it is given.
    let value_before_type = a
        .iter()
        .position(is_document_type)
        .map(|t| a[..t].iter().any(is_converted));
    let converted = match value_before_type {
        Some(false) => Cow::Borrowed(&*a),
        _ => as_content(&h, a)?,
    };
    let type_behind_value = kind(&h) == "XmlElement" && value_before_type == Some(true);
    let a = &*converted;
    let had_empty = a.iter().any(is_empty_string);
    // A text given as a string joins the text node it follows; an XmlText node is its own node
    // (corpus:"PA Xml Contracts"/AdjacentTextNodes_NotMerged).
    let single_element = is_single_element(a);
    let last = a.len().saturating_sub(1);
    let mut empty_string = false;
    for (i, arg) in a.iter().enumerate() {
        // An XmlWriteOptions after a node, given to Add of a document or an element, is accepted and adds nothing
        // (writer TV, corpus branch al-runtime-rs-staging-tv 8ae7ac0b, corpus:"LT DE Xml Declaration Encoding"/TV_XmlWriteOptions_AsContent_DocumentAdd
        // and corpus:"LT DE Xml Declaration Encoding"/TV_XmlWriteOptions_AsContent_ElementAdd: one child, written as before).
        if i == last
            && i > 0
            && matches!(arg, Value::Library(name, _) if name.as_str() == "XmlWriteOptions")
            && matches!(kind(&h), "XmlDocument" | "XmlElement")
        {
            // Pinned by corpus:"LT DE Xml Declaration Encoding" TV_WriteToOutStream_BuiltWithoutDeclaration_Options, TV_WriteToOutStream_Utf8Declaration_OtherStreams, TV_WriteToOutStream_Utf16AndNoEncodingDeclarations, TV_XmlWriteOptions_AsContent_DocumentAdd (was assumption `xml-write-to-outstream-built`).
            continue;
        }
        if let Some(done) = add_value_to_document(c.ret_used(), &h, a) {
            return done;
        }
        // A document type after a value raises in the loop, the value written (`cut_at_refused`); only that form is measured.
        if type_behind_value && is_document_type(arg) && (c.ret_used() || had_empty) {
            return unsupported(
                "a document type behind a value in Add, result used or with an empty value (not measured)",
            );
        }
        if doc_blank_text(&h, arg)? {
            continue;
        }
        if let Value::Text(t) | Value::Code(t) = arg {
            let last = children_of(&h).last().cloned();
            if let Some(last) = last.filter(|l| with(l, |d| matches!(d, XData::Text(_)))) {
                with(&last, |d| {
                    if let XData::Text(x) = d {
                        lone_halves::append(x, t);
                    }
                });
                continue;
            }
        }
        let content = element_content(&h, std::slice::from_ref(arg))?;
        empty_string |= content.empty_string;
        let nodes: Vec<Handle> = content
            .nodes
            .into_iter()
            .map(|n| self_copy(&h, n, single_element, !c.ret_used()))
            .collect();
        reject_declaration_in_document(&h, &nodes)?;
        insert(&h, None, nodes)?;
    }
    settle_empty_string(&h, empty_string);
    Ok(Value::Boolean(true))
}

/// One argument, typed XmlElement.
fn is_single_element(a: &[Value]) -> bool {
    matches!(a, [Value::Library(n, _)] if n.as_str() == "XmlElement")
}

/// `E.Add(E)` and `E.AddFirst(E)`, one argument typed XmlElement, of a [`lone_created_element`] add a copy of `E` as it was before
/// the call, with no error, as a statement and with the result used (Yes): corpus:"LT XmT Element"/Add_Self_Error Add_Self_Error
/// (`<a>` then holds `<a />`), and for the states of `lone_created_element` XmlEmptyStringStates.al
/// `Element_RemoveAndAddSelf_*` (the copy keeps the mark and the text). An element with a parent is already copied by
/// `content_nodes`; every other self add is not pinned and keeps `check_fits`'s refusal.
/// Only `Add` as a statement of an element with no child and no mark (`pinned_call`) is pinned; every other state or call is flagged.
fn self_copy(container: &Handle, node: Handle, single_element: bool, pinned_call: bool) -> Handle {
    if single_element && Rc::ptr_eq(container, &node) && lone_created_element(&node) {
        if !(pinned_call && lone_pin_state(&node)) {
            assume(Assumption::XmlEmptyStringContent);
        }
        deep_clone(&node)
    } else {
        node
    }
}

/// The element the pins of a lone element have (corpus:"LT XmT Element"/Add_Self_Error Add_Self_Error, corpus:"LT XmT Element"/Remove_Root_Lone
/// Remove_Root_Lone, and XmlEmptyStringStates.al `Element_RemoveAndAddSelf_*`: `Create(Name)`, `Create(Name, '')`, `Create(Name, '', '')`,
/// `Create(Name)` then `Add('')`, `Create(Name, '', 'x')`): created and never attached; no prefix, no namespace, no attribute, and no
/// child node or one text node. The end-tag mark does not matter. Elements with attributes or other children are not measured.
fn lone_created_element(h: &Handle) -> bool {
    never_attached(h)
        && with(h, |d| {
            matches!(d, XData::Element { prefix, ns, attrs, children, .. }
            if prefix.is_empty() && ns.is_empty() && attrs.is_empty()
                && match children.as_slice() {
                    [] => true,
                    [only] => with(only, |c| matches!(c, XData::Text(_))),
                    _ => false,
                })
        })
}

/// The state both pins have: no child node and no end-tag mark. Every other [`lone_created_element`] is measured by the corpus
/// branch p1219-probe-train only (flagged).
fn lone_pin_state(h: &Handle) -> bool {
    end_tag_of(h) == EndTag::No && children_of(h).is_empty()
}

/// `Add` of an XML declaration to a document raises (a declaration comes with `Create` or `SetDeclaration`:
/// corpus:"LT PnA Xml NodeAdds" `declaration-into-document`, an Argument error).
pub(super) fn reject_declaration_in_document(container: &Handle, nodes: &[Handle]) -> Result<(), Signal> {
    if kind(container) == "XmlDocument" && nodes.iter().any(|n| kind(n) == "XmlDeclaration") {
        return Err(nav_argument());
    }
    Ok(())
}

/// An attribute is not a sibling: `AddAfterSelf`, `AddBeforeSelf` and `ReplaceWith` of an attribute raise an Argument error
/// (xml/lt-xml-cdata-comment-pi-text/P90*Edit.al:AfterSelf_Attached_InvalidKinds `k6`).
pub(super) fn reject_attributes(nodes: &[Handle]) -> Result<(), Signal> {
    if nodes.iter().any(|n| kind(n) == "XmlAttribute") {
        return Err(nav_argument());
    }
    Ok(())
}

pub(super) fn add_first(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    reject_unassigned_element_content(&h, a, "AddFirst")?;
    let single_element = is_single_element(a);
    let (Content { nodes, empty_string }, refused) = cut_element_content(&h, a, Some(Writes::AddFirst))?;
    reject_declaration_in_document(&h, &nodes)?;
    if let Some(refused) = refused {
        insert(&h, Some(0), nodes)?;
        return raise_cut(c.ret_used(), Writes::AddFirst, refused);
    }
    if never_attached(&h) && attribute_refused(&h, &nodes, a) {
        // The pin: an element with child nodes and an attribute, the attribute the only argument; the statement form.
        return attribute_refusal(
            c,
            a.len() == 1 && !children_of(&h).is_empty() && !attrs_of(&h).is_empty(),
        );
    }
    let nodes: Vec<Handle> = nodes
        .into_iter()
        .map(|n| self_copy(&h, n, single_element, false))
        .collect();
    insert(&h, Some(0), nodes)?;
    settle_empty_string(&h, empty_string);
    Ok(Value::Boolean(true))
}

/// What `AddFirst` and `AddAfterSelf` of an [`attribute_refused`] attribute do: raise an Argument error as a statement, and answer No
/// with the result used (nothing is added either way).
fn attribute_refusal(c: &mut dyn Ctx, pinned: bool) -> NResult {
    if c.ret_used() || !pinned {
        assume(Assumption::XmlEmptyStringContent);
    }
    if c.ret_used() {
        Ok(Value::Boolean(false))
    } else {
        Err(nav_argument())
    }
}

/// `AddFirst` of an attribute to an element, and `AddAfterSelf` of one next to an element, raise an Argument error as a statement and
/// answer No with the result used, adding nothing, in every state of the element measured: with and without an attribute, with a
/// text, element, comment, CDATA or processing instruction child, with the end-tag mark, and in an element with siblings. The
/// attribute may stand alone or next to empty strings, before or after them (1 to 5 arguments)
/// (corpus:"LT XmT Element"/Add_Basic Add_Basic `af296`, `addfirstattr`; XmlEmptyStringStates.al `Element_AddAttribute_*`;
/// corpus PR 2406 (merged), tests/al-language/xml/XmlEmptyStringAttrCreate.al, AddFirst_* and AddAfterSelf_* and More_*). The gate checks:
/// - the element `h`: no prefix or namespace, and its attributes none with one (callers add where it stands: `AddFirst` on one
///   never attached, `AddAfterSelf` on one inside an element);
/// - the arguments as written `a`: one XmlAttribute and nothing but empty strings otherwise (the nodes `nodes` are the one
///   attribute, as `element_content` dropped the empty strings);
/// - the attribute `k2`: made by `XmlAttribute.Create`, never had a parent, no prefix or namespace, and no
///   attribute of the element has its name.
///
/// Every other shape keeps main's path (the attribute is added, or a duplicate name raises).
fn attribute_refused(h: &Handle, nodes: &[Handle], a: &[Value]) -> bool {
    let [n] = nodes else { return false };
    let only_attribute = a.iter().filter(|v| !is_empty_string(v)).count() == 1
        && a.iter()
            .any(|v| matches!(v, Value::Library(name, _) if name.as_str() == "XmlAttribute"));
    let element_plain = with(
        h,
        |d| matches!(d, XData::Element { prefix, ns, .. } if prefix.is_empty() && ns.is_empty()),
    );
    let attrs = attrs_of(h);
    let name = |a: &Handle| {
        with(a, |d| match d {
            XData::Attribute { local, .. } => local.clone(),
            _ => String::new(),
        })
    };
    only_attribute
        && element_plain
        && attrs.iter().all(attribute_without_namespace)
        && kind(n) == "XmlAttribute"
        && never_attached(n)
        && attribute_without_namespace(n)
        && !attrs.iter().any(|a| name(a) == name(n))
}

/// An Integer from 0 to 999 next to a receiver that is no element, document or attribute becomes its text:
/// corpus:"LT P104 Tree1 CData"/P104_AddAfterSelf_Contents#'c8' `c8` AddAfterSelf(42), corpus:"LT P104 Tree1 CData"/P104_AddBeforeSelf_Contents#'c8' AddBeforeSelf(42); corpus:"LT P104 Tree2 Text"/P104_ReplaceWith_Contents#'c8'
/// ReplaceWith(42).
fn is_narrow_integer(h: &Handle, a: &Value) -> bool {
    matches!(a, Value::Integer(n) if (0..=999).contains(n))
        && !matches!(kind(h), "XmlElement" | "XmlDocument" | "XmlAttribute")
}

/// The content of a sibling operation. An empty text adds nothing for a text, CDATA, comment, processing instruction,
/// document type or declaration (corpus:"LT P104 Tree1 Comment"/P104_AddAfterSelf_Contents#'c15', corpus:"LT P104 Tree1 Comment"/P104_AddBeforeSelf_Contents#'c15' `c15`; corpus:"LT P104 Tree2 Comment"/P104_ReplaceWith_Contents#'c15' `c15`).
///
/// An element whose parent is an element takes an empty string as `Create`, `Add` and the others do (`element_content`;
/// corpus-pr2393:"LT PnA Xml Empty Text" `c70`..`c80`): it adds nothing, and `ReplaceWith` of the only child leaves the parent holding
/// the empty string. Another value there becomes its text first (`as_content`, by the parent of the receiver).
///
/// Next to a node of an element, a call with a value among its arguments appends a string to the text node before it,
/// makes one node of strings in a row (corpus PR 2762, `TextReceiver_IntegerAndTextSiblings_NodeCount`;
/// `append_strings_to_text`, `at` is the child position the content lands at) and writes up to the node it cannot take
/// (`cut_at_refused`, its kind is the second result). A call without one (strings, nodes, an [`is_narrow_integer`]) does
/// none of that: its strings stay nodes of their own. BC joins them too; that is al-runner issue 11782.
///
/// For other parents no value is pinned: content_nodes refuses it, and an empty text is refused here.
pub(super) fn sibling_content_nodes(
    h: &Handle,
    parent: &Handle,
    at: usize,
    args: &[Value],
) -> Result<(Content, Option<&'static str>), Signal> {
    let pinned = with(h, |d| {
        !matches!(
            d,
            XData::Element { .. } | XData::Document { .. } | XData::Attribute { .. }
        )
    });
    let element_in_element = kind(h) == "XmlElement" && parent_of(h).is_some_and(|p| kind(&p) == "XmlElement");
    let has_value = kind(parent) == "XmlElement" && args.iter().any(|a| is_converted(a) && !is_narrow_integer(h, a));
    // A declaration on a text, CDATA, comment or processing instruction receiver is not measured: strings keep main's
    // answer.
    let declaration_on_text = is_text_like(h) && args.iter().any(|a| declaration_markup(a).is_some());
    if declaration_on_text && args.iter().any(|a| is_converted(a) && !is_narrow_integer(h, a)) {
        return unsupported("an XML declaration next to a value in a sibling operation of a text node (not measured)");
    }
    // A narrow Integer was served before `as_content` and stays unflagged.
    let args: Vec<Value> = args
        .iter()
        .map(|a| match a {
            Value::Integer(n) if is_narrow_integer(h, a) => Value::Text(n.to_string().into()),
            other => other.clone(),
        })
        .collect();
    // With `has_value` the receiver is not one the refusal above concerns.
    let content = if has_value {
        as_content(parent, &args)?
    } else {
        Cow::Borrowed(args.as_slice())
    };
    let mut conv: Vec<Value> = Vec::with_capacity(args.len());
    let mut empty_string = false;
    let mut had_empty = false;
    for a in content.iter() {
        conv.push(match a {
            a if is_empty_string(a) => {
                had_empty = true;
                if element_in_element {
                    assume(Assumption::XmlEmptyStringContent);
                    empty_string = true;
                } else if !pinned {
                    return unsupported(format!(
                        "an empty text as sibling content of a {} (not pinned)",
                        kind(h)
                    ));
                }
                continue;
            }
            other => other.clone(),
        });
    }
    if has_value {
        conv = join_strings(&conv);
    }
    let mut nodes = content_nodes(&conv)?;
    let mut refused = None;
    if has_value {
        refused = cut_at_refused(Writes::Sibling, had_empty, &conv, &mut nodes)?;
        let previous = at.checked_sub(1).and_then(|k| children_of(parent).get(k).cloned());
        nodes = append_strings_to_text(previous, &conv, nodes);
    }
    Ok((Content { nodes, empty_string }, refused))
}

/// The sibling operation `cut_at_refused` cut: what stands before the refused argument goes into `parent` at `at`, then
/// the call raises.
fn write_cut(used: bool, parent: &Handle, at: usize, nodes: Vec<Handle>, refused: &str) -> NResult {
    insert(parent, Some(at), nodes)?;
    raise_cut(used, Writes::Sibling, refused)
}

fn is_document_type(a: &Value) -> bool {
    matches!(a, Value::Library(_, v) if is_xml(v) && kind(v) == "XmlDocumentType")
}

/// A text, CDATA, comment or processing instruction whose sibling operation gets one unassigned `XmlNode` raises
/// `NotInitialized` and changes nothing, attached or detached (xml/lt-xml-cdata-comment-pi-text/P90*Edit.al:
/// AfterSelf_UninitialisedArgument, BeforeSelf_UninitialisedArgument, ReplaceWith_UninitialisedArgument, corpus:"LT P90 CData Edit"/AfterSelf_UninitialisedArgument).
/// Several arguments with an unassigned one among them are not pinned (the content content_nodes refuses).
pub(super) fn reject_unassigned_sibling_arg(h: &Handle, a: &[Value]) -> Result<(), Signal> {
    if let [Value::Library(name, v)] = a {
        if name == "XmlNode"
            && matches!(&*v.borrow(), LibraryValue::Empty)
            && with(h, |d| {
                matches!(
                    d,
                    XData::Text(_) | XData::CData(_) | XData::Comment(_) | XData::Pi { .. }
                )
            })
        {
            return Err(uninitialized("XmlNode"));
        }
    }
    Ok(())
}

pub(super) fn is_text_like(h: &Handle) -> bool {
    with(h, |d| {
        matches!(
            d,
            XData::Text(_) | XData::CData(_) | XData::Comment(_) | XData::Pi { .. }
        )
    })
}

/// Inserts the content of a sibling operation of a text, CDATA, comment or processing instruction. An attribute among
/// the nodes raises an Argument error after the nodes before it are in (xml/xml/
/// corpus:"LT P90 CData Edit"/AfterSelf_ThreeNodes_OneInvalid AfterSelf_ThreeNodes_OneInvalid `t1_6_3` keeps `e1`, `t1_3_6` keeps `e1` and `c3`, `t6_1_3` adds nothing).
/// Other receivers refuse attributes before inserting anything (reject_attributes).
pub(super) fn insert_siblings(h: &Handle, p: &Handle, at: usize, nodes: Vec<Handle>) -> Result<(), Signal> {
    // A declaration next to a document type raises an Argument error, as `Add` of one to a document does
    // (corpus:"LT P104 Tree1 DocType"/P104_AddAfterSelf_Contents `c12`, corpus:"LT P104 Tree1 DocType"/P104_AddBeforeSelf_Contents; corpus:"LT P104 Tree2 DocType"/P104_ReplaceWith_Contents).
    if with(h, |d| matches!(d, XData::DocType { .. })) {
        reject_declaration_in_document(p, &nodes)?;
    }
    if !is_text_like(h) {
        reject_attributes(&nodes)?;
        return insert(p, Some(at), nodes);
    }
    match nodes.iter().position(|n| kind(n) == "XmlAttribute") {
        Some(k) => {
            insert(p, Some(at), nodes[..k].to_vec())?;
            Err(nav_argument())
        }
        None => insert(p, Some(at), nodes),
    }
}

/// An element whose `Add`, `AddFirst`, `AddAfterSelf` or `AddBeforeSelf` gets one unassigned `XmlNode` raises
/// `Microsoft.Dynamics.Nav.Runtime.NavXmlNode variable not initialized.` (NotInitialized) and changes nothing; an unassigned
/// `XmlElement` given to `Add` or `AddAfterSelf` names NavXmlElement (corpus:"LT WD Xml Empty Ns"
/// WD_XmlNode_Unassigned_AsContent, WD_XmlElement_Unassigned_AsContent; corpus branch al-runtime-rs-staging-1030c, al-runner
/// issue 6303). Other receivers, methods and argument lists are not pinned (content_nodes refuses them).
pub(super) fn reject_unassigned_element_content(h: &Handle, a: &[Value], method: &str) -> Result<(), Signal> {
    if let [Value::Library(name, v)] = a {
        let pinned = match name.as_str() {
            "XmlNode" => matches!(method, "Add" | "AddFirst" | "AddAfterSelf" | "AddBeforeSelf"),
            "XmlElement" => matches!(method, "Add" | "AddAfterSelf"),
            _ => false,
        };
        if pinned && matches!(&*v.borrow(), LibraryValue::Empty) && with(h, |d| matches!(d, XData::Element { .. })) {
            return Err(uninitialized(name));
        }
    }
    Ok(())
}

pub(super) fn add_after_self(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv_text_kind_or_uninit(r)?;
    reject_unassigned_sibling_arg(&h, a)?;
    reject_unassigned_element_content(&h, a, "AddAfterSelf")?;
    let (p, i) = position_in_parent(&h, a)?;
    let (Content { nodes, .. }, refused) = sibling_content_nodes(&h, &p, i + 1, a)?;
    if let Some(refused) = refused {
        return write_cut(c.ret_used(), &p, i + 1, nodes, refused);
    }
    if kind(&h) == "XmlElement" && kind(&p) == "XmlElement" && attribute_refused(&h, &nodes, a) {
        // Main raised for the attribute as the only argument: the statement form is its answer (the arguments as written).
        return attribute_refusal(c, a.len() == 1);
    }
    insert_siblings(&h, &p, i + 1, nodes)?;
    Ok(Value::Boolean(true))
}

pub(super) fn add_before_self(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv_text_kind_or_uninit(r)?;
    reject_unassigned_sibling_arg(&h, a)?;
    reject_unassigned_element_content(&h, a, "AddBeforeSelf")?;
    let (p, i) = position_in_parent(&h, a)?;
    let (Content { nodes, .. }, refused) = sibling_content_nodes(&h, &p, i, a)?;
    if let Some(refused) = refused {
        return write_cut(c.ret_used(), &p, i, nodes, refused);
    }
    insert_siblings(&h, &p, i, nodes)?;
    Ok(Value::Boolean(true))
}

pub(super) fn remove(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::Remove, a, c.ret_used())?;
    let element_receiver = matches!(r.as_deref(), Some(Value::Library(n, _)) if n.as_str() == "XmlElement");
    let h = recv_or_uninit(r, "XmlNode")?;
    // A declaration cannot be removed, from its document or detached; the document keeps it (xml/xml/
    // corpus:"LT P104 Tree2 Decl"/P104_Remove_InDoc).
    if with(&h, |d| matches!(d, XData::Declaration { .. })) {
        if c.ret_used() {
            return unsupported("Remove of an XmlDeclaration with the result used (not pinned)");
        }
        return Err(error(
            "The requested operation cannot be performed in this context.",
            "InvalidOperation",
        ));
    }
    if parent_of(&h).is_none() {
        // A node of these kinds without a parent (corpus:"LT P83 DocType Node"/Remove_DetachedDocType, P90*Edit.al:Remove_Detached_Twice).
        // An attribute created alone or already removed from its element, statement form (corpus:"LT P97 Attr Misc"/Remove_Detached
        // Remove_Detached `remove`, corpus:"LT P97 Attr Misc"/Remove_Attached Remove_Attached `remove_twice`; corpus:"LT XmT Attributes"/Attribute_Parent_Remove Attribute_Parent_Remove
        // `lone_remove`).
        // Each pin's attribute has no prefix and no namespace.
        let lone_attribute = attribute_without_namespace(&h);
        // A [`lone_created_element`] through an XmlElement variable, statement form (corpus:"LT XmT Element"/Remove_Root_Lone
        // Remove_Root_Lone `lone_remove`).
        let lone_element = element_receiver && lone_created_element(&h);
        if lone_element && !c.ret_used() && !lone_pin_state(&h) {
            assume(Assumption::XmlEmptyStringContent);
        }
        if (detached_is_invalid(&h) || lone_attribute || lone_element) && !c.ret_used() {
            return Err(error(
                "The requested operation cannot be performed in this context.",
                "InvalidOperation",
            ));
        }
        return if c.ret_used() {
            Ok(Value::Boolean(false))
        } else {
            unsupported("Remove of a node without a parent, result unused (error text not pinned yet)")
        };
    }
    detach(&h);
    Ok(Value::Boolean(true))
}

pub(super) fn replace_with(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv_text_kind_or_uninit(r)?;
    if let Some(v) = attr_replace::replace_attribute(c, &h, a) {
        return Ok(v);
    }
    reject_unassigned_sibling_arg(&h, a)?;
    if parent_of(&h).is_none() && with(&h, |d| matches!(d, XData::DocType { .. })) {
        // corpus:"LT P83 DocType Node"/ReplaceWith_DetachedDocType.
        return Err(error(
            "The requested operation cannot be performed in this context.",
            "InvalidOperation",
        ));
    }
    let (p, i) = position_in_parent(&h, a)?;
    // A comment or a processing instruction of a document that cannot be replaced is gone all the same, whether the nodes
    // are refused as an argument or in the document (corpus:"LT P90 Comment Read":
    // DocLevel_BeforeSelf_AndReplace, corpus:"LT P90 PI Read").
    if kind(&p) == "XmlDocument" && with(&h, |d| matches!(d, XData::Comment(_) | XData::Pi { .. })) {
        detach(&h);
        // A document takes no value, so nothing is cut here.
        let nodes = sibling_content_nodes(&h, &p, i, a)?.0.nodes;
        reject_attributes(&nodes)?;
        for n in &nodes {
            check_fits(&p, n, &[], Some(i))?;
        }
        insert(&p, Some(i), nodes)?;
        return Ok(Value::Boolean(true));
    }
    // A text, CDATA, comment or processing instruction of an element is removed first, then the content is read and
    // added, so a failing argument leaves it removed and a node that is its own argument goes back in its place
    // (corpus:"LT P90 CData Edit"/ReplaceWith_Attached_InvalidKinds ReplaceWith_Attached_InvalidKinds `k6`..`k9`,
    // ReplaceWith_Attached_ExistingNodes `k11`, ReplaceWith_ThreeNodes_OneInvalid `t1_6_3`).
    if is_text_like(&h) {
        // The parent is read before the receiver goes.
        let in_element = kind(&p) == "XmlElement";
        detach(&h);
        let (Content { nodes, .. }, refused) = sibling_content_nodes(&h, &p, i, a)?;
        if let Some(refused) = refused {
            return write_cut(c.ret_used(), &p, i, nodes, refused);
        }
        insert_siblings(&h, &p, i, nodes)?;
        if in_element && children_of(&p).is_empty() && as_content(&p, a)?.iter().any(is_empty_string) {
            // The only child gone for an empty string or value: the element holds the empty string (corpus PR 2762,
            // `ReplaceWith_EmptyValueOfOnlyChild_LeavesEmptyContent`; flagged). With siblings left both answer the same
            // (corpus:"LT P104 Tree2 Text"/P104_ReplaceWith_Contents `c15`).
            assume(Assumption::XmlEmptyStringContent);
            settle_empty_string(&p, true);
        }
        return Ok(Value::Boolean(true));
    }
    let (Content { nodes, empty_string }, refused) = sibling_content_nodes(&h, &p, i, a)?;
    if let Some(refused) = refused {
        // The receiver is removed before the call raises.
        detach(&h);
        insert(&p, Some(i), nodes)?;
        return raise_cut(c.ret_used(), Writes::Sibling, refused);
    }
    reject_attributes(&nodes)?;
    // A document type that cannot be replaced is removed all the same (corpus:"LT P83 DocType Node"/ReplaceWith_Element: the document
    // is `<a />` afterwards).
    if with(&h, |d| matches!(d, XData::DocType { .. })) {
        detach(&h);
        reject_declaration_in_document(&p, &nodes)?;
        for n in &nodes {
            check_fits(&p, n, &[], Some(i))?;
        }
        insert(&p, Some(i), nodes)?;
        return Ok(Value::Boolean(true));
    }
    for n in &nodes {
        check_fits(&p, n, std::slice::from_ref(&h), Some(i))?;
    }
    detach(&h);
    insert(&p, Some(i), nodes)?;
    settle_empty_string(&p, empty_string);
    Ok(Value::Boolean(true))
}

pub(super) fn remove_nodes(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let h = recv(r)?;
    for c in children_of(&h) {
        detach(&c);
    }
    clear(&h);
    Ok(Value::Null)
}

pub(super) fn replace_nodes(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    let (content, refused) = cut_element_content(&h, a, Some(Writes::ReplaceNodes))?;
    if refused.is_some() && content.nodes.is_empty() {
        return unsupported("ReplaceNodes with a document type before a value (not measured)");
    }
    let old = children_of(&h);
    for n in &content.nodes {
        check_fits(&h, n, &old, None)?;
    }
    remove_nodes(c, Some(&mut tagged("XmlElement", h.clone())), &mut [])?;
    content.insert_into(&h, None)?;
    match refused {
        Some(refused) => raise_cut(c.ret_used(), Writes::ReplaceNodes, refused),
        None => Ok(Value::Boolean(true)),
    }
}

pub(super) fn get_root(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    emptied::mark_output(&a[0]);
    // The statement form on an unassigned or cleared document raises XmlNodeNotFound (corpus branch al-runtime-rs-staging-ul
    // b753d3fb7a, corpus:"LT UL Clear Xml Ref"/ClearXmlDocument_SecondVariable ClearXmlDocument_SecondVariable `cleared doc|root`).
    if !c.ret_used() && unassigned(&r, "XmlDocument") {
        // Pinned by corpus:"LT UL Clear Xml Ref" (was assumption `clear-xml-ref`).
        return Err(error("The XML node is not set.", "XmlNodeNotFound"));
    }
    let h = recv(r)?;
    let root = children_of(&h)
        .into_iter()
        .find(|k| with(k, |d| matches!(d, XData::Element { .. })));
    match root {
        Some(e) => {
            a[0] = tagged("XmlElement", e);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // Every rootless document raises: emptied by `RemoveNodes` or `Root.Remove`, or with only a comment, a declaration, a
        // processing instruction or a document type (corpus PR 2737, the `GetRoot_ResultUnused_` tests of codeunit 69451). The
        // created document of corpus:"Probe Property Assign Forms"/Y29_XmlDocument_GetRoot_AssignForm is in the same state as an emptied one, so it is flagged with them.
        None => {
            assume(Assumption::XmlGetrootWithoutRootUnused);
            Err(error("The XML node is not set.", "XmlNodeNotFound"))
        }
    }
}

pub(super) fn get_declaration(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    let d = with(&h, |d| match d {
        XData::Document { decl, .. } => decl.clone(),
        _ => None,
    });
    match d {
        Some(x) => {
            a[0] = tagged("XmlDeclaration", x);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // corpus:"LT P83 DocType Errors"/Uninitialised_DocumentMembers (an unassigned document answers the same).
        None => Err(error("The XML node is not set.", "XmlNodeNotFound")),
    }
}

pub(super) fn set_declaration(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    if let Value::Library(_, d) = &a[0] {
        if matches!(&*d.borrow(), LibraryValue::Empty) {
            return Err(uninitialized("XmlDeclaration"));
        }
    }
    let d = node_of(&a[0])?;
    if kind(&d) != "XmlDeclaration" {
        return unsupported("SetDeclaration with something that is not an XmlDeclaration");
    }
    let d = if parent_of(&d).is_some() { deep_clone(&d) } else { d };
    if let Some(old) = with(&h, |x| match x {
        XData::Document { decl, .. } => decl.take(),
        _ => None,
    }) {
        set_parent(&old, None);
    }
    with(&h, |x| {
        if let XData::Document { decl, .. } = x {
            *decl = Some(d.clone());
        }
    });
    set_parent(&d, Some(&h));
    Ok(Value::Boolean(true))
}

/// The document type of a document: the one a program added (reading a document drops its DOCTYPE, so a read document has
/// none: corpus:"LT P83 DocType Read"). The Boolean form is false without one and the statement form
/// raises (corpus:"Probe Xml Contracts"/XmlDocument_GetDocumentType_WithoutDoctype, corpus:"LT P83 DocType In Doc"/GetDocumentType_Statement).
pub(super) fn get_document_type(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    match children_of(&h)
        .into_iter()
        .find(|k| with(k, |d| matches!(d, XData::DocType { .. })))
    {
        Some(dt) => {
            a[0] = tagged("XmlDocumentType", dt);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        None => Err(error("The XML node is not set.", "XmlNodeNotFound")),
    }
}

pub(super) fn get_document(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    emptied::mark_output(&a[0]);
    let h = recv_or_uninit(r, "XmlNode")?;
    let root = root_of(&h);
    // BC keeps the document of a node alive after the last document variable is gone and answers Yes (corpus:"LT XmT Element"/Navigation_Parent_Document
    // Navigation_Parent_Document, corpus:"LT XmT Nodes"/Node_Navigation Node_Navigation): a node holds its parent strongly (`cycles`).
    // A declaration belongs to no document as far as GetDocument goes (corpus:"LT P104 Tree2 Decl":
    // P104_Remove_InDoc `document1`).
    if with(&h, |d| !matches!(d, XData::Declaration { .. })) && with(&root, |d| matches!(d, XData::Document { .. })) {
        a[0] = tagged("XmlDocument", root);
        Ok(Value::Boolean(true))
    } else if c.ret_used() {
        Ok(Value::Boolean(false))
    } else {
        // corpus:"PA Xml Contracts"/GetDocument_Detached_Statement
        Err(error("The XML node is not set.", "XmlNodeNotFound"))
    }
}

pub(super) fn get_parent(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    emptied::mark_output(&a[0]);
    // GetParent of an unassigned XmlNode raises NotInitialized naming XmlNode (corpus:"LT XmT Nodes"/Node_Uninitialized Node_Uninitialized
    // `parent`, corpus:"LT XmT Nodes"/Node_Uninitialized, the result used); the statement form, a cleared node and one a SelectSingleNode found nothing for
    // are not pinned and answer as before (`emptied`).
    if emptied::never_assigned(&r) && c.ret_used() {
        return Err(uninitialized("XmlNode"));
    }
    let h = recv_or_uninit(r, "XmlNode")?;
    match parent_of(&h).filter(|p| with(p, |d| matches!(d, XData::Element { .. }))) {
        Some(p) => {
            a[0] = tagged("XmlElement", p);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // corpus:"PA Xml Contracts"/GetParent_Root_Statement
        None => Err(error("The XML node is not set.", "XmlNodeNotFound")),
    }
}
