//! Inserting, detaching and replacing nodes in a tree.

use super::*;
use crate::assumptions::{Assumption, assume};
use crate::refusal::keys;
use crate::refuse;

/// Nodes from `Content: Any*` arguments; a node that already has a parent is copied.
pub(super) fn content_nodes(args: &[Value]) -> Result<Vec<Handle>, Signal> {
    let mut out = Vec::new();
    for a in args {
        let h = match a {
            Value::Library(name, h)
                if matches!(&*h.borrow(), LibraryValue::Empty)
                    && matches!(name.as_str(), "XmlDocumentType" | "XmlDeclaration") =>
            {
                return Err(uninitialized(name));
            }
            Value::Library(_, h) if is_xml(h) => h.clone(),
            // Text is accepted as content and becomes a text node
            // (corpus:"Probe Xml Contracts"/XmlElement_Add_Text_IsAccepted_AndAdjacentTextsMerge).
            // The XML tree holds Rust strings: half of a surrogate pair cannot be kept in it (ADR-068). BC raises on
            // WriteTo of such a text (corpus:"LT XmT Doc ReadWrite"/WriteTo_Char_Not_Allowed_In_Xml); what its other readers give is not pinned.
            Value::Text(t) | Value::Code(t) if t.has_lone() => {
                return unsupported("a text with half of a surrogate pair as XML content (not pinned)");
            }
            Value::Text(t) | Value::Code(t) => {
                out.push(new_node(XData::Text(t.to_string())));
                continue;
            }
            other => {
                return unsupported(format!(
                    "{} as XML content (only XML nodes and text are pinned)",
                    other.describe()
                ));
            }
        };
        if with(&h, |d| matches!(d, XData::Document { .. })) {
            // corpus:"PA Xml Contracts"/Add_NodeIntoWrongContainer_Error, `document_into_element_via_add_node`.
            return Err(nav_argument());
        }
        out.push(if parent_of(&h).is_some() { deep_clone(&h) } else { h });
    }
    Ok(out)
}

/// Nodes of content arguments given to an element, and whether one of them was an empty string.
///
/// An empty string gives an element no node: BC keeps the element without child nodes, and an element that ends with no
/// child node, no matter where the empty string stood, holds the empty string as its content: it is written `<P></P>` and
/// `IsEmpty` is No (`open`; `Create`, `Add`, `AddFirst`, `ReplaceNodes` and `ReplaceWith` of the only child, measured on
/// 27.5, 28.5 and 29.0 by corpus-pr2393:"LT PnA Xml Empty Text" `c1`..`c69` and `c72`). Next to other content the empty string
/// leaves no trace (`c5`, `c36`, `c38`, `c80`).
/// A document drops it too and holds nothing for it (`c100`..`c107`, `c109`; `Create` and `Add` also corpus:"LT PnA Xml NodeAdds"
/// TT_EmptyOrBlankTextIntoXmlDocument).
pub(super) struct Content {
    pub(super) nodes: Vec<Handle>,
    pub(super) empty_string: bool,
}

pub(super) fn is_empty_string(a: &Value) -> bool {
    matches!(a, Value::Text(t) | Value::Code(t) if t.is_empty())
}

pub(super) fn element_content(args: &[Value]) -> Result<Content, Signal> {
    // Strings given one after the other make one text node (an XmlText node stays its own; corpus-pr2393:"LT PnA Xml Empty Text"
    // `c7`, `c110`..`c116`).
    let mut joined: Vec<Value> = Vec::with_capacity(args.len());
    let mut strings = 0;
    for a in args.iter().filter(|a| !is_empty_string(a)) {
        strings += usize::from(matches!(a, Value::Text(_) | Value::Code(_)));
        match (joined.last_mut(), a) {
            (Some(Value::Text(prev) | Value::Code(prev)), Value::Text(t) | Value::Code(t))
                if !prev.has_lone() && !t.has_lone() =>
            {
                *prev = format!("{prev}{t}").into();
            }
            _ => joined.push(a.clone()),
        }
    }
    let empty_string = args.iter().any(is_empty_string);
    let strings_joined = joined
        .iter()
        .filter(|a| matches!(a, Value::Text(_) | Value::Code(_)))
        .count()
        < strings;
    if strings_joined {
        assume(Assumption::XmlEmptyStringContent);
    }
    Ok(Content {
        empty_string,
        nodes: content_nodes(&joined)?,
    })
}

impl Content {
    /// Inserts the nodes, then lets the empty string settle (`settle_empty_string`).
    pub(super) fn insert_into(self, container: &Handle, at: Option<usize>) -> Result<(), Signal> {
        insert(container, at, self.nodes)?;
        settle_empty_string(container, self.empty_string);
        Ok(())
    }
}

/// An element that was given an empty string and has no child node now holds it as its content (`Content`). Its written text
/// and its IsEmpty answer are what main answered for the empty text node it kept (corpus:"LT XmT Element"/IsEmpty_States
/// `create_empty_text`), so a run that only writes it or asks IsEmpty stays unflagged (`held_empty_string`). An empty string
/// next to other content, or into a container that has children, is a difference main shows in the written text (flagged).
pub(super) fn settle_empty_string(container: &Handle, empty_string: bool) {
    if !empty_string {
        return;
    }
    let held = children_of(container).is_empty()
        && with(container, |d| {
            if let XData::Element {
                open,
                filled,
                held_empty_string,
                ..
            } = d
            {
                *open = true;
                *filled = false;
                *held_empty_string = true;
                true
            } else {
                false
            }
        });
    if !held {
        assume(Assumption::XmlEmptyStringContent);
    }
}

/// The child nodes of `h`, for a reader that lists them: an element that holds an empty string lists none where main listed an
/// empty text node (flagged).
pub(super) fn observed_children(h: &Handle) -> Vec<Handle> {
    if with(h, |d| {
        matches!(
            d,
            XData::Element {
                held_empty_string: true,
                ..
            }
        )
    }) {
        assume(Assumption::XmlEmptyStringContent);
    }
    children_of(h)
}

/// Whether `node` may be added to `container`. `removed` are children that go first (a replace).
pub(super) fn check_fits(
    container: &Handle,
    node: &Handle,
    removed: &[Handle],
    at: Option<usize>,
) -> Result<(), Signal> {
    if is_ancestor_or_self(node, container) {
        return unsupported("adding an XML node to itself or its own descendant");
    }
    let c_kind = kind(container);
    let n_kind = kind(node);
    let ok = match (c_kind, n_kind) {
        ("XmlDocument", "XmlComment" | "XmlProcessingInstruction" | "XmlDeclaration") => true,
        // One document type, before the root element (corpus:"LT P83 DocType In Doc" DocumentAdd_*).
        ("XmlDocument", "XmlDocumentType") => {
            let kids: Vec<Handle> = children_of(container);
            let keep = |c: &&Handle| !removed.iter().any(|r| Rc::ptr_eq(r, c));
            let has_type = kids
                .iter()
                .filter(keep)
                .any(|c| with(c, |d| matches!(d, XData::DocType { .. })));
            let before: Vec<&Handle> = match at {
                Some(i) => kids.iter().take(i).filter(keep).collect(),
                None => kids.iter().filter(keep).collect(),
            };
            let root_before = before.iter().any(|c| with(c, |d| matches!(d, XData::Element { .. })));
            if has_type || root_before {
                return Err(error(
                    "The requested operation cannot be performed in this context.",
                    "InvalidOperation",
                ));
            }
            true
        }
        ("XmlElement", "XmlDocumentType") => return Err(nav_argument()),
        // An XML declaration added to an element becomes its text (corpus:"LT P90 CData Edit"/AfterSelf_Attached_InvalidKinds `k7`).
        ("XmlElement", "XmlDeclaration") => true,
        ("XmlDocument", "XmlElement") => {
            let has_root = children_of(container)
                .iter()
                .filter(|c| !removed.iter().any(|r| Rc::ptr_eq(r, c)))
                .any(|c| with(c, |d| matches!(d, XData::Element { .. })));
            if has_root {
                // corpus:"Probe Xml Contracts"/XmlDocument_Add_SecondRoot_Throws
                return Err(error(
                    "The requested operation cannot be performed in this context.",
                    "InvalidOperation",
                ));
            }
            true
        }
        ("XmlElement", "XmlElement" | "XmlText" | "XmlCData" | "XmlComment" | "XmlProcessingInstruction") => true,
        ("XmlElement", "XmlAttribute") => true,
        _ => false,
    };
    if ok {
        Ok(())
    } else {
        match (c_kind, n_kind) {
            // An empty or blank text at document level is not pinned (.NET takes white space there): every pin below adds a
            // non-blank text (corpus:"PA Xml Contracts"/Add_NodeIntoWrongContainer_Error, xml/XmlDocReadWrite.al:556, corpus:"LT PnA Xml NodeAdds"/TryOp).
            ("XmlDocument", "XmlText") if with(node, |d| matches!(d, XData::Text(t) if t.trim().is_empty())) => {
                unsupported("an empty or blank text added to an XmlDocument (not pinned)")
            }
            // corpus:"PA Xml Contracts"/Add_NodeIntoWrongContainer_Error: a text or an attribute into a document.
            ("XmlDocument", "XmlText" | "XmlCData" | "XmlAttribute") => Err(nav_argument()),
            _ => unsupported(format!("adding {n_kind} to {c_kind} (error text not pinned yet)")),
        }
    }
}

/// Inserts `nodes` into `container` at child position `at` (`None` appends).
pub(super) fn insert(container: &Handle, at: Option<usize>, nodes: Vec<Handle>) -> Result<(), Signal> {
    for n in &nodes {
        check_fits(container, n, &[], at)?;
    }
    // An XML declaration added to an element is written as text: its markup (escaped on output, corpus:"LT P90 CData Edit" `k7`).
    let nodes: Vec<Handle> = if kind(container) == "XmlElement" {
        nodes
            .into_iter()
            .map(|n| {
                match with(&n, |d| match d {
                    XData::Declaration {
                        version,
                        encoding,
                        standalone,
                        explicit,
                    } => Some(declaration_text(version, encoding, standalone, *explicit)),
                    _ => None,
                }) {
                    Some(markup) => new_node(XData::Text(markup)),
                    None => n,
                }
            })
            .collect()
    } else {
        nodes
    };
    let mut at = at;
    for n in nodes {
        match kind(&n) {
            "XmlAttribute" => {
                let dup = attrs_of(container).iter().any(|a| same_attr_name(a, &n));
                if dup {
                    // corpus:"PA Xml Contracts"/Add_AttributeTwice_Error (the same name, and the same instance)
                    return Err(error(
                        "The requested operation cannot be performed in this context.",
                        "InvalidOperation",
                    ));
                }
                with(container, |d| {
                    if let XData::Element { attrs, .. } = d {
                        attrs.push(n.clone());
                    }
                });
            }
            "XmlDeclaration" => {
                with(container, |d| {
                    if let XData::Document { decl, .. } = d {
                        *decl = Some(n.clone());
                    }
                });
            }
            _ => with(container, |d| {
                if let XData::Element {
                    filled,
                    held_empty_string,
                    ..
                } = d
                {
                    *filled = true;
                    if std::mem::take(held_empty_string) {
                        assume(Assumption::XmlEmptyStringContent);
                    }
                }
                if let XData::Document { children, .. } | XData::Element { children, .. } = d {
                    let pos = at.unwrap_or(children.len()).min(children.len());
                    children.insert(pos, n.clone());
                    at = Some(pos + 1);
                }
            }),
        }
        set_parent(&n, Some(container));
    }
    Ok(())
}

pub(super) fn same_attr_name(a: &Handle, b: &Handle) -> bool {
    let key = |h: &Handle| {
        with(h, |d| match d {
            XData::Attribute { local, ns, .. } => (local.clone(), ns.clone()),
            _ => (String::new(), String::new()),
        })
    };
    key(a) == key(b)
}

pub(super) fn detach(h: &Handle) {
    let Some(p) = parent_of(h) else { return };
    with(&p, |d| match d {
        XData::Document { decl, children } => {
            children.retain(|c| !Rc::ptr_eq(c, h));
            if decl.as_ref().is_some_and(|x| Rc::ptr_eq(x, h)) {
                *decl = None;
            }
        }
        XData::Element { attrs, children, .. } => {
            children.retain(|c| !Rc::ptr_eq(c, h));
            attrs.retain(|c| !Rc::ptr_eq(c, h));
        }
        _ => {}
    });
    set_parent(h, None);
}

/// A text, CDATA, comment, processing instruction or document type without a parent: every sibling operation and `Remove` on it
/// raises `InvalidOperation` (corpus:"LT P90 CData Edit", "LT P90 Text Edit", "LT P90 PI Edit" and "LT P90 Comment Edit" AfterSelf_Detached_*, BeforeSelf_Detached_*,
/// ReplaceWith_Detached_*, Remove_Detached_Twice; corpus:"LT P83 DocType Node"). Other kinds are not pinned.
pub(super) fn detached_is_invalid(h: &Handle) -> bool {
    with(h, |d| {
        matches!(
            d,
            XData::Text(_)
                | XData::CData(_)
                | XData::Comment(_)
                | XData::Pi { .. }
                | XData::DocType { .. }
                | XData::Declaration { .. }
        )
    })
}

/// Why a sibling operation on an element, attribute or document without a parent fails, before its arguments are read.
/// - A detached attribute raises `InvalidOperation` whatever the arguments are, an unassigned `XmlNode` and an Integer
///   included (corpus:"LT P97 Attr Edit"/AddAfterSelf_Detached_Kinds `k1`..`k18`, *_Detached_Typed).
/// - A document raises `InvalidOperation` for every argument kind, except that an unassigned `XmlNode` argument raises
///   `NotInitialized` first (corpus:"LT P97 Doc Edit":*_Kinds `k14`, *_Typed `t1`..`t11`; corpus:"LT P97 Doc Misc"/Uninitialised_Document_Edits).
/// - An element without a parent raises `InvalidOperation` for element arguments (corpus:"LT XmT Element"/AddAfterSelf_Root_Error
///   AddAfterSelf_Root_Error `lone_after`, `lone_before`; corpus:"LT XmT Element"/ReplaceWith_Root_Unparented `lone`); other arguments are
///   not pinned.
pub(super) fn unparented_sibling_error(h: &Handle, args: &[Value]) -> Signal {
    let invalid = || {
        error(
            "The requested operation cannot be performed in this context.",
            "InvalidOperation",
        )
    };
    match kind(h) {
        "XmlAttribute" => invalid(),
        "XmlDocument" => {
            for a in args {
                if let Value::Library(name, v) = a {
                    if matches!(&*v.borrow(), LibraryValue::Empty) {
                        if name == "XmlNode" {
                            return uninitialized("XmlNode");
                        }
                        return Signal::unsupported(format!(
                            "a sibling operation on a document with an unassigned {name} argument (not pinned)"
                        ));
                    }
                }
            }
            invalid()
        }
        "XmlElement"
            if !args.is_empty()
                && args
                    .iter()
                    .all(|a| matches!(a, Value::Library(_, v) if is_xml(v) && kind(v) == "XmlElement")) =>
        {
            invalid()
        }
        _ => Signal::Unsupported(
            "a sibling operation on an element without a parent with an argument other than an element (not pinned)"
                .into(),
        ),
    }
}

pub(super) fn position_in_parent(h: &Handle, args: &[Value]) -> Result<(Handle, usize), Signal> {
    let Some(p) = parent_of(h) else {
        if detached_is_invalid(h) {
            return Err(error(
                "The requested operation cannot be performed in this context.",
                "InvalidOperation",
            ));
        }
        return Err(unparented_sibling_error(h, args));
    };
    let pos = children_of(&p).iter().position(|c| Rc::ptr_eq(c, h));
    match pos {
        Some(i) => Ok((p, i)),
        // A declaration is no child of its document (corpus:"LT P104 Tree2 Decl" P104_ReplaceWith_*).
        None if with(h, |d| matches!(d, XData::Declaration { .. })) => Err(error(
            "The requested operation cannot be performed in this context.",
            "InvalidOperation",
        )),
        None => unsupported(refuse!(
            keys::XML_SIBLING_ATTRIBUTE_OR_DECLARATION,
            "a sibling operation on an attribute or declaration"
        )),
    }
}
