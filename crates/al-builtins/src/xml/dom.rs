//! The node tree: cell and data types, handles, the shared helpers on them and namespace lookup.

use super::*;

pub const XMLNS_URI: &str = "http://www.w3.org/2000/xmlns/";
pub(super) const XML_URI: &str = "http://www.w3.org/XML/1998/namespace";

#[derive(Debug)]
pub struct XmlCell {
    pub data: XData,
    /// Held strongly, as BC keeps a node's document alive (`cycles` frees the cycle this makes).
    pub parent: Option<Handle>,
    /// Set the first time the node gets a parent and never cleared: a node taken off its parent is not a new one
    /// (`never_attached`).
    pub had_parent: bool,
    /// The call that made the node, where a measured rule asks for it; a copy keeps only that its prefix is a reserved one.
    pub origin: Origin,
    /// A document that a member call put into a variable nobody assigned ([`node_of`]). BC keeps one such document for all
    /// elements of an array, the runner one for each: `search_eq` does not tell two of them apart.
    pub filled_unassigned: bool,
}

/// The call that made a node.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Origin {
    /// Copied, or made by any call the other values do not name.
    Other,
    /// `XmlAttribute.Create(Name, NamespaceUri, Value)` (`prefixes::attached_prefix`).
    Create,
    /// `XmlElement.SetAttribute(Name, NamespaceUri, Value)` (`attrs::set_by_set_attribute`).
    SetAttribute,
    /// Made by `XmlAttribute.Create`, `XmlElement.SetAttribute` or `XmlAttributeCollection.Set` with the XML or the xmlns namespace, or by CreateNamespaceDeclaration with the XML
    /// namespace: its prefix is a reserved one, which only the open probe measures (`prefixes::reserved_prefix`).
    Reserved,
    /// `XmlDocument.ReadFrom(Text, var Document)` of a document that is one bare element, and that element, until a node is
    /// added to it (`format_node::lone_root`).
    ReadBare,
}

pub(super) fn set_origin(h: &Handle, origin: Origin) {
    if let LibraryValue::Xml(c) = &mut *h.borrow_mut() {
        c.origin = origin;
    }
}

#[derive(Debug)]
pub enum XData {
    Document {
        decl: Option<Handle>,
        children: Vec<Handle>,
    },
    Element {
        prefix: String,
        local: String,
        ns: String,
        attrs: Vec<Handle>,
        children: Vec<Handle>,
        /// Whether the end tag is written although the element has no child node (`end_tag.rs`).
        end_tag: EndTag,
    },
    Attribute {
        prefix: String,
        local: String,
        ns: String,
        value: Txt,
    },
    Text(Txt),
    CData(Txt),
    Comment(Txt),
    Pi {
        target: String,
        data: Txt,
    },
    /// `XmlDocumentType`. The two identifiers and the subset are each absent or present (`''` is present): `Create` makes
    /// the ones it has an argument for, a setter makes its own.
    DocType {
        name: String,
        public: Option<String>,
        system: Option<String>,
        subset: Option<String>,
        /// How many arguments `Create` had: the members of a type made with four are the pinned ones (`node_types`).
        args: u8,
        /// `SetSystemId('')` wrote the system identifier last, which the pins do not show on three arguments.
        system_emptied: bool,
    },
    Declaration {
        version: String,
        encoding: String,
        standalone: String,
        /// Made by `XmlDeclaration.Create`: the encoding and standalone attributes are written even when empty
        /// (corpus:"PA Xml Contracts"/WriteTo_DeclarationAndIndent).
        explicit: bool,
    },
}

/// `Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException' was thrown.` (code `Argument`).
pub(super) fn nav_argument() -> Signal {
    error(
        "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException' was thrown.",
        "Argument",
    )
}

pub(super) fn error(message: impl Into<String>, code: &str) -> Signal {
    Signal::Error(Box::new(crate::native::AlError {
        message: message.into(),
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The `Xml:Xml` error BC reports a failure of its XML reader or writer with: the reader's `message`, then the `line` and
/// `pos` it gives (corpus:"LT XmT Doc ReadWrite"/ReadFrom_Invalid).
pub(super) fn xml_data_failure(message: &str, line: usize, pos: usize) -> crate::native::AlError {
    crate::native::AlError {
        message: format!(
            "The following exception was encountered when processing XML data: '{message}' at line {line} and position {pos}."
        ),
        code: "Xml:Xml".into(),
        call_stack: String::new(),
        ..Default::default()
    }
}

/// [`xml_data_failure`], raised.
pub(super) fn xml_data_error(message: &str, line: usize, pos: usize) -> Signal {
    Signal::Error(Box::new(xml_data_failure(message, line, pos)))
}

/// `Microsoft.Dynamics.Nav.Runtime.NavXmlDocumentType variable not initialized.` (code NotInitialized): a variable nobody assigned,
/// used where the type is known (corpus:"LT P83 DocType Errors" Uninitialised_*).
pub fn uninitialized(nav_type: &str) -> Signal {
    error(
        format!("Microsoft.Dynamics.Nav.Runtime.Nav{nav_type} variable not initialized."),
        "NotInitialized",
    )
}

/// The node behind a receiver that may be a variable nobody assigned: the node-level methods (`WriteTo`, `Remove`) name
/// `XmlNode` in the error, the type's own methods name the type. Pinned for a document type and a declaration
/// (corpus:"LT P83 DocType Errors"/Uninitialised_SettersAndMethods, corpus:"LT P104 Write Decl"/P104_WriteTo_Uninitialised), and for a text, CDATA section, comment
/// and processing instruction (xml/xml/P90{Text,CData,Comment,PI}Read.al UninitialisedVariable_2 and _3: Remove, AddAfterSelf,
/// AddBeforeSelf, GetDocument, GetParent, ReplaceWith, SelectNodes, SelectSingleNode and WriteTo name `XmlNode`; Value,
/// GetData and SetData name the type; P104TreeB{Text,CData,Comment,PI}.al P104_Remove_Uninitialised).
pub(super) fn recv_or_uninit(r: Option<&mut Value>, nav_type: &str) -> Result<Handle, Signal> {
    if let Some(Value::Library(name, h)) = r.as_deref() {
        if matches!(&*h.borrow(), LibraryValue::Empty)
            && matches!(
                name.as_str(),
                "XmlDocumentType"
                    | "XmlDeclaration"
                    | "XmlText"
                    | "XmlCData"
                    | "XmlComment"
                    | "XmlProcessingInstruction"
            )
        {
            return Err(uninitialized(nav_type));
        }
    }
    recv(r)
}

/// The node behind the receiver of a node-level method that only the text kinds pin for an unassigned variable (AddAfterSelf,
/// AddBeforeSelf, ReplaceWith, SelectNodes, SelectSingleNode; xml/xml/P90{Text,CData,Comment,PI}Read.al
/// UninitialisedVariable_2): an unassigned text, CDATA section, comment or processing instruction raises `NotInitialized`
/// naming `XmlNode`; another unassigned kind is refused as before.
pub(super) fn recv_text_kind_or_uninit(r: Option<&mut Value>) -> Result<Handle, Signal> {
    if let Some(Value::Library(name, h)) = r.as_deref() {
        if matches!(&*h.borrow(), LibraryValue::Empty)
            && matches!(
                name.as_str(),
                "XmlText" | "XmlCData" | "XmlComment" | "XmlProcessingInstruction"
            )
        {
            return Err(uninitialized("XmlNode"));
        }
    }
    recv(r)
}

/// The node behind the receiver of `WriteTo`: an unassigned node of the kinds [`recv_or_uninit`] names, or an unassigned
/// `XmlNode`, raises `NotInitialized` naming `XmlNode` (corpus:"LT P104 Write Node"/P104_WriteTo_Uninitialised,
/// `WriteTo(Text)`, `WriteTo(XmlWriteOptions, Text)`, `WriteTo(OutStream)` and `WriteTo(XmlWriteOptions, OutStream)`; the
/// same for a document type, corpus:"LT P104 Write DocType"/P104_WriteTo_Uninitialised).
pub(super) fn recv_write_to(r: Option<&mut Value>) -> Result<Handle, Signal> {
    if unassigned(&r, "XmlNode") {
        return Err(uninitialized("XmlNode"));
    }
    recv_or_uninit(r, "XmlNode")
}

pub(super) fn new_node(data: XData) -> Handle {
    let h = Rc::new(RefCell::new(LibraryValue::Xml(XmlCell {
        data,
        parent: None,
        had_parent: false,
        origin: Origin::Other,
        filled_unassigned: false,
    })));
    adopt_children(&h);
    h
}

pub(super) fn tagged(name: &str, h: Handle) -> Value {
    Value::Library(name.into(), h)
}

pub(super) fn is_xml(h: &Handle) -> bool {
    matches!(&*h.borrow(), LibraryValue::Xml(_))
}

/// The node behind an XML handle value.
pub(super) fn node_of(v: &Value) -> Result<Handle, Signal> {
    match v {
        Value::Library(name, h) => {
            if is_xml(h) {
                Ok(h.clone())
            } else if matches!(&*h.borrow(), LibraryValue::Empty) {
                // An XmlDocument variable that was never assigned is an empty document
                // (corpus:"Probe Xml Contracts"/XmlDocument_Add_SecondRoot_Throws adds to one).
                if name == "XmlDocument" {
                    *h.borrow_mut() = LibraryValue::Xml(XmlCell {
                        data: XData::Document {
                            decl: None,
                            children: Vec::new(),
                        },
                        parent: None,
                        had_parent: false,
                        origin: Origin::Other,
                        filled_unassigned: true,
                    });
                    Ok(h.clone())
                } else {
                    unsupported(format!("use of an unassigned {name}"))
                }
            } else if super::unassigned_element::is_node_of_unassigned_element(v) {
                // `unassigned_element.rs` admits IsXmlElement and WriteTo(Text) on this node before this; every other use refuses.
                unsupported("use of the XmlNode that AsXmlNode of an unassigned XmlElement returned (not measured)")
            } else {
                unsupported(format!("{name} used as an XML node"))
            }
        }
        other => unsupported(format!("{} used as an XML node", other.describe())),
    }
}

pub(super) fn recv(r: Option<&mut Value>) -> Result<Handle, Signal> {
    match r {
        Some(v) => node_of(v),
        None => unsupported("XML method without a receiver"),
    }
}

pub(super) fn with<T>(h: &Handle, f: impl FnOnce(&mut XData) -> T) -> T {
    match &mut *h.borrow_mut() {
        LibraryValue::Xml(c) => f(&mut c.data),
        _ => unreachable!("checked by node_of"),
    }
}

pub(super) fn parent_of(h: &Handle) -> Option<Handle> {
    match &*h.borrow() {
        LibraryValue::Xml(c) => c.parent.clone(),
        _ => None,
    }
}

pub(super) fn set_parent(child: &Handle, parent: Option<&Handle>) {
    if let LibraryValue::Xml(c) = &mut *child.borrow_mut() {
        c.parent = parent.cloned();
        c.had_parent |= parent.is_some();
    }
    if let Some(parent) = parent {
        if let LibraryValue::Xml(c) = &mut *parent.borrow_mut() {
            if c.origin == Origin::ReadBare {
                c.origin = Origin::Other;
            }
        }
        super::cycles::note(child);
    }
}

/// Whether `h` is an attribute without a prefix and without a namespace.
pub(super) fn attribute_without_namespace(h: &Handle) -> bool {
    with(
        h,
        |d| matches!(d, XData::Attribute { prefix, ns, .. } if prefix.is_empty() && ns.is_empty()),
    )
}

/// Whether `h` was made by a Create (or a copy) and never had a parent: neither attached now nor taken off one.
pub(super) fn never_attached(h: &Handle) -> bool {
    match &*h.borrow() {
        LibraryValue::Xml(c) => c.parent.is_none() && !c.had_parent,
        _ => false,
    }
}

pub(super) fn adopt_children(h: &Handle) {
    let (kids, extra): (Vec<Handle>, Vec<Handle>) = with(h, |d| match d {
        XData::Document { decl, children } => (children.clone(), decl.iter().cloned().collect()),
        XData::Element { attrs, children, .. } => (children.clone(), attrs.clone()),
        _ => (Vec::new(), Vec::new()),
    });
    for k in kids.iter().chain(&extra) {
        set_parent(k, Some(h));
    }
}

pub(super) fn children_of(h: &Handle) -> Vec<Handle> {
    with(h, |d| match d {
        XData::Document { children, .. } | XData::Element { children, .. } => children.clone(),
        _ => Vec::new(),
    })
}

/// The attributes of an element. Whoever reads them reads a reserved prefix among them too (`prefixes::note_reserved`).
pub(super) fn attrs_of(h: &Handle) -> Vec<Handle> {
    let attrs = with(h, |d| match d {
        XData::Element { attrs, .. } => attrs.clone(),
        _ => Vec::new(),
    });
    attrs.iter().for_each(note_reserved);
    attrs
}

pub(super) fn kind(h: &Handle) -> &'static str {
    with(h, |d| match d {
        XData::Document { .. } => "XmlDocument",
        XData::Element { .. } => "XmlElement",
        XData::Attribute { .. } => "XmlAttribute",
        XData::Text(_) => "XmlText",
        XData::CData(_) => "XmlCData",
        XData::Comment(_) => "XmlComment",
        XData::Pi { .. } => "XmlProcessingInstruction",
        XData::Declaration { .. } => "XmlDeclaration",
        XData::DocType { .. } => "XmlDocumentType",
    })
}

pub(super) fn origin_of(h: &Handle) -> Origin {
    match &*h.borrow() {
        LibraryValue::Xml(c) => c.origin,
        _ => Origin::Other,
    }
}

pub(super) fn deep_clone(h: &Handle) -> Handle {
    lone_halves::not_measured(h);
    let data = with(h, |d| match d {
        XData::Document { decl, children } => XData::Document {
            decl: decl.as_ref().map(deep_clone),
            children: children.iter().map(deep_clone).collect(),
        },
        XData::Element {
            prefix,
            local,
            ns,
            attrs,
            children,
            end_tag,
        } => XData::Element {
            prefix: prefix.clone(),
            local: local.clone(),
            ns: ns.clone(),
            attrs: attrs.iter().map(deep_clone).collect(),
            children: children.iter().map(deep_clone).collect(),
            end_tag: *end_tag,
        },
        XData::Attribute {
            prefix,
            local,
            ns,
            value,
        } => XData::Attribute {
            prefix: prefix.clone(),
            local: local.clone(),
            ns: ns.clone(),
            value: value.clone(),
        },
        XData::Text(t) => XData::Text(t.clone()),
        XData::CData(t) => XData::CData(t.clone()),
        XData::Comment(t) => XData::Comment(t.clone()),
        XData::Pi { target, data } => XData::Pi {
            target: target.clone(),
            data: data.clone(),
        },
        XData::Declaration {
            version,
            encoding,
            standalone,
            explicit,
        } => XData::Declaration {
            version: version.clone(),
            encoding: encoding.clone(),
            standalone: standalone.clone(),
            explicit: *explicit,
        },
        XData::DocType {
            name,
            public,
            system,
            subset,
            args,
            system_emptied,
        } => XData::DocType {
            name: name.clone(),
            public: public.clone(),
            system: system.clone(),
            subset: subset.clone(),
            args: *args,
            system_emptied: *system_emptied,
        },
    });
    let copy = new_node(data);
    if origin_of(h) == Origin::Reserved {
        set_origin(&copy, Origin::Reserved);
    }
    copy
}

pub(super) fn root_of(h: &Handle) -> Handle {
    let mut cur = h.clone();
    while let Some(p) = parent_of(&cur) {
        cur = p;
    }
    cur
}

pub(super) fn is_ancestor_or_self(maybe_ancestor: &Handle, h: &Handle) -> bool {
    let mut cur = Some(h.clone());
    while let Some(c) = cur {
        if Rc::ptr_eq(&c, maybe_ancestor) {
            return true;
        }
        cur = parent_of(&c);
    }
    false
}

// ------------------------------------------------------------- names

pub(super) fn is_name_start(c: char) -> bool {
    c.is_alphabetic() || c == '_'
}

pub(super) fn is_name_char(c: char) -> bool {
    c.is_alphanumeric() || matches!(c, '_' | '-' | '.' | '\u{b7}')
}

pub(super) fn is_ncname(s: &str) -> bool {
    let mut it = s.chars();
    it.next().is_some_and(is_name_start) && it.all(is_name_char)
}

pub(super) fn qname(prefix: &str, local: &str) -> String {
    if prefix.is_empty() {
        local.to_string()
    } else {
        format!("{prefix}:{local}")
    }
}

pub(super) fn is_xmlns_decl(h: &Handle) -> bool {
    with(h, |d| matches!(d, XData::Attribute { ns, .. } if ns == XMLNS_URI))
}

/// Declared namespace of `prefix` as seen from `h` (walking up through ancestors).
pub(super) fn lookup_namespace(h: &Handle, prefix: &str) -> Option<String> {
    let mut cur = Some(h.clone());
    while let Some(c) = cur {
        for a in attrs_of(&c) {
            let hit = with(&a, |d| match d {
                XData::Attribute {
                    prefix: p,
                    local,
                    ns,
                    value,
                } if ns == XMLNS_URI => {
                    // `xmlns="u"` is local `xmlns` with no prefix; `xmlns:p="u"` is prefix `xmlns`, local `p`.
                    let declared = if p.is_empty() && local == "xmlns" {
                        Some("")
                    } else if p == "xmlns" {
                        Some(local.as_str())
                    } else {
                        None
                    };
                    declared.filter(|d| *d == prefix).map(|_| value.to_string())
                }
                _ => None,
            });
            if hit.is_some() {
                return hit;
            }
        }
        cur = parent_of(&c);
    }
    None
}
