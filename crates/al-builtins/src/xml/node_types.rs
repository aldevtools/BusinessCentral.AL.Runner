//! Constructors and properties of the document, name, text, doctype, declaration and processing-instruction nodes.

use super::*;
use crate::assumptions::{Assumption, assume};

pub(super) fn doc_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let doc = new_node(XData::Document {
        decl: None,
        children: Vec::new(),
    });
    for arg in a.iter() {
        if doc_blank_text(&doc, arg)? {
            continue;
        }
        insert(&doc, None, content_nodes(std::slice::from_ref(arg))?)?;
    }
    Ok(tagged("XmlDocument", doc))
}

/// `XmlDocument.Create` and `Add` of an empty or blank text to a document (corpus:"LT PnA Xml NodeAdds"
/// TT_EmptyOrBlankTextIntoXmlDocument on corpus writer TT's branch al-runtime-rs-staging-tt; former assumption `xml-doc-blank-text` (pinned on corpus master since bump 1030)): an
/// empty Text adds no node; a blank Text, or an empty or blank XmlText, is appended as a node before or after the root, and
/// `WriteTo` writes it as it is. A second text node in the document is not pinned. `false` for any other argument.
pub(super) fn doc_blank_text(doc: &Handle, arg: &Value) -> Result<bool, Signal> {
    if kind(doc) != "XmlDocument" {
        return Ok(false);
    }
    let node = match arg {
        Value::Text(t) | Value::Code(t) if t.is_empty() => {
            // Pinned by corpus:"LT PnA Xml NodeAdds" TT_EmptyOrBlankTextIntoXmlDocument (was assumption `xml-doc-blank-text`).
            return Ok(true);
        }
        Value::Text(t) | Value::Code(t) if t.trim().is_empty() => new_node(XData::Text(t.clone())),
        Value::Library(_, h)
            if is_xml(h)
                && parent_of(h).is_none()
                && with(h, |d| matches!(d, XData::Text(t) if t.trim().is_empty())) =>
        {
            h.clone()
        }
        _ => return Ok(false),
    };
    if children_of(doc)
        .iter()
        .any(|c| with(c, |d| matches!(d, XData::Text(_))))
    {
        return unsupported("a second empty or blank text added to an XmlDocument (not pinned)");
    }
    // Pinned by corpus:"LT PnA Xml NodeAdds" TT_EmptyOrBlankTextIntoXmlDocument (was assumption `xml-doc-blank-text`).
    with(doc, |d| {
        if let XData::Document { children, .. } = d {
            children.push(node.clone());
        }
    });
    set_parent(&node, Some(doc));
    Ok(true)
}

pub(super) fn check_name(n: &str) -> Result<(), Signal> {
    if is_ncname(n) {
        Ok(())
    } else {
        unsupported(format!("XML name `{n}` (only plain names without a prefix are pinned)"))
    }
}

pub(super) fn element_create_name(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // A list among the content is new; a node alone is main's path and gives what `Add` gives.
    if a[1..].iter().any(|v| list_nodes(v).is_some()) && node_as_content(a) {
        assume(Assumption::XmlEmptyStringContent);
        return create_with_node_content(c, a);
    }
    let name = arg_txt(a, 0)?;
    if a.len() == 1 {
        create_names::check_forbidden(&name)?;
    }
    let name = String::from(name);
    if a.len() == 1 {
        create_names::check_create_name(&name, create_names::Site::Element)?;
    }
    check_name(&name)?;
    let el = new_node(XData::Element {
        prefix: String::new(),
        local: name,
        ns: String::new(),
        attrs: Vec::new(),
        children: Vec::new(),
        end_tag: EndTag::No,
    });
    element_content(&el, &a[1..])?.insert_into(&el, None)?;
    Ok(tagged("XmlElement", el))
}

/// A node as the second argument is content, not a namespace: `Create(Name, Node, Content...)` is `Create(Name)` then
/// `Add(Node, Content...)`, the owner of what content does ([`add`]). Measured on 27.5, 28.5 and 29.0, the same (corpus
/// PR 2410 (branch p1220-probe-train-c), tests/al-language/xml/XmlEmptyStringCreateVsAdd.al, codeunit "LT Xml CreateVsAdd
/// Tests", 339 cells: each run as `Create` and as `Add` on a new element, the same in every cell): the node kind (XmlText,
/// XmlElement, XmlComment, XmlCData, XmlProcessingInstruction, XmlAttribute, an XmlNode that holds one of them); the node never
/// attached, attached in another tree, attached then removed, the root of a document (a node with a parent is copied, the others
/// are taken over, so the variable points into the new element); the same variable more than once (the later ones are copies);
/// nothing, an empty string, a text, an element or a text node after it (a text after a text node is appended to that node); more
/// nodes after it. An assigned XmlNodeList is content too ([`list_content`]). Gate: the second argument is such a node or list and
/// each other argument is such a node, a list or a text without marker. Every other call keeps main's path: a namespace text, an
/// unassigned XmlNodeList, a document, a node of another kind in an XmlNode, a marked text, a Char.
fn node_as_content(a: &[Value]) -> bool {
    a.get(1).is_some_and(is_content_node) && a[2..].iter().all(|v| is_content_node(v) || is_plain_text(v))
}

/// An XML node variable of a kind measured as content: typed as its own kind, or an XmlNode that holds one of those kinds; or an
/// XmlNodeList that was assigned ([`list_content`]).
fn is_content_node(v: &Value) -> bool {
    let Value::Library(name, h) = v else { return false };
    if list_nodes(v).is_some() {
        return true;
    }
    if !is_xml(h) {
        return false;
    }
    let k = kind(h);
    let measured = matches!(
        k,
        "XmlText" | "XmlElement" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlAttribute"
    );
    measured && (name.as_str() == "XmlNode" || name.as_str() == k)
}

/// The nodes of an assigned XmlNodeList; `None` for every other value, also a list nobody assigned.
fn list_nodes(v: &Value) -> Option<Vec<Handle>> {
    match v {
        Value::Library(name, h) if name.as_str() == "XmlNodeList" => match &*h.borrow() {
            LibraryValue::XmlList(items, _) => Some(items.clone()),
            _ => None,
        },
        _ => None,
    }
}

/// An XmlNodeList as content is the text of its nodes, each written as by `WriteTo(Text)` and joined, added as text (an empty list
/// adds nothing, not even the end-tag mark); a text node of the list stays one text (cells `L.*`, `S.L*`, `C.*L*`). That holds for
/// every kind of member, none is refused or copied as a node: an element, text, CDATA, comment, processing instruction, attribute,
/// a document type, and the document itself (written with its declaration), from `GetChildNodes()` of a document or from XPath; also
/// followed by a text, an element, an attribute or a second list, and after an element (corpus branch p1220-review-cells,
/// tests/al-language/xml/XmlElementCreateNodeList.al, "LT Xml CreateList Cells" DocList_* and XPath_*, BC 27.5, 28.5, 29.0, the same;
/// `no-open-probe:XmlElementCreateNodeList`).
fn list_content(nodes: &[Handle]) -> Result<Option<Value>, Signal> {
    if nodes.is_empty() {
        return Ok(None);
    }
    let mut text = String::new();
    for n in nodes {
        match serialize_checked(n, true)? {
            Ok(t) => text.push_str(&t),
            Err(_) => {
                return unsupported(
                    "a node with a character XML 1.0 does not allow in an XmlNodeList given as content (not pinned)",
                );
            }
        }
    }
    Ok(Some(Value::Text(text.into())))
}

fn is_plain_text(v: &Value) -> bool {
    matches!(v, Value::Text(t) | Value::Code(t) if !t.has_marker() && !t.has_lone())
}

pub(super) fn element_create_ns(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if node_as_content(a) {
        assume(Assumption::XmlEmptyStringContent);
        return create_with_node_content(c, a);
    }
    let half = lone_halves::text_content(a)?;
    let (local, ns) = (arg_text(a, 0)?, arg_text(a, 1)?);
    if a.len() == 2 {
        create_names::check_create_name(&local, create_names::Site::ElementNs(&ns))?;
    }
    check_name(&local)?;
    let content = if half.is_some() {
        Vec::new()
    } else {
        ns_list_content(a)?
    };
    let el = new_node(XData::Element {
        prefix: String::new(),
        local,
        ns,
        attrs: Vec::new(),
        children: Vec::new(),
        end_tag: EndTag::No,
    });
    match half {
        Some(text) => insert(&el, None, vec![text])?,
        None => element_content(&el, &content)?.insert_into(&el, None)?,
    }
    Ok(tagged("XmlElement", el))
}

/// `Create(Name, Namespace, List)`: the text second argument is the namespace and the assigned, non-empty list is the content, the text
/// of its members as for a list after a node ([`list_content`]); measured with the namespaces `x` and the empty text (cells F7, F8 of
/// corpus branch p1220-review-cells, tests/al-language/xml/XmlElementCreateNodeList.al, `no-open-probe:XmlElementCreateNodeList`).
/// Any other call with a list after a namespace (an empty list, more content, a text with a marker) keeps main's answer.
fn ns_list_content(a: &[Value]) -> Result<Vec<Value>, Signal> {
    if let [_, ns, list] = a
        && is_plain_text(ns)
        && let Some(nodes) = list_nodes(list)
        && let Some(text) = list_content(&nodes)?
    {
        assume(Assumption::XmlEmptyStringContent);
        return Ok(vec![text]);
    }
    Ok(a[2..].to_vec())
}

/// `Create(Name, Node, Content...)` as `Create(Name)` then `Add(Node, Content...)` (see [`node_as_content`]).
fn create_with_node_content(c: &mut dyn Ctx, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    check_name(&name)?;
    let mut el = tagged(
        "XmlElement",
        new_node(XData::Element {
            prefix: String::new(),
            local: name,
            ns: String::new(),
            attrs: Vec::new(),
            children: Vec::new(),
            end_tag: EndTag::No,
        }),
    );
    let mut content = Vec::with_capacity(a.len() - 1);
    for v in &a[1..] {
        match list_nodes(v) {
            Some(nodes) => content.extend(list_content(&nodes)?),
            None => content.push(v.clone()),
        }
    }
    add(c, Some(&mut el), &mut content)?;
    Ok(el)
}

pub(super) fn plain_attribute(name: String, value: Txt) -> NResult {
    check_name(&name)?;
    Ok(tagged(
        "XmlAttribute",
        new_node(XData::Attribute {
            prefix: String::new(),
            local: name,
            ns: String::new(),
            value,
        }),
    ))
}

pub(super) fn attribute_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_txt(a, 0)?;
    create_names::check_forbidden(&name)?;
    let name = String::from(name);
    create_names::check_create_name(&name, create_names::Site::Attribute)?;
    plain_attribute(name, lone_halves::value_arg(a, 1)?)
}

pub(super) fn attribute_create_ns(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (local, ns, value) = (arg_text(a, 0)?, arg_text(a, 1)?, arg_text(a, 2)?);
    create_names::check_create_name(&local, create_names::Site::AttributeNs(&ns))?;
    if ns.is_empty() {
        return plain_attribute(local, value.into());
    }
    // The attribute has no prefix of its own: detached it is named `p0:k`, attached it takes the prefix a declaration gives it or
    // the writer makes one up (corpus:"LT TF Xml Ns Prefixes"/Attribute_PrefixNumbering, Decl7208_AttributeInNamespace).
    // A name with a colon or an invalid name is not pinned with a namespace.
    if local.contains(':') {
        return unsupported("XmlAttribute.Create with a namespace and a colon in the name (not pinned)");
    }
    check_name(&local)?;
    let origin = match reserved_prefix(&ns) {
        Some(_) => Origin::Reserved,
        None => Origin::Create,
    };
    if origin == Origin::Reserved {
        assume(Assumption::XmlCreatedAttributePrefix);
        if ns == XMLNS_URI && !is_declarable(&local, &value) {
            return Err(nav_argument());
        }
    }
    let prefix = reserved_prefix(&ns).unwrap_or_default();
    let attr = new_node(XData::Attribute {
        prefix: prefix.into(),
        local,
        ns,
        value: value.into(),
    });
    set_origin(&attr, origin);
    Ok(tagged("XmlAttribute", attr))
}

pub(super) fn attribute_create_ns_decl(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // corpus:"Test Xml Deep" XmlAttribute_CreateNamespaceDeclaration_HasPrefixAndUri: prefix `xmlns`.
    let (prefix, uri) = (arg_text(a, 0)?, arg_text(a, 1)?);
    // The call itself raises, before any Add: an empty prefix or namespace is an argument error, a colon in the prefix the XML
    // name error, and the prefixes `xmlns` and `xml` an argument error with another namespace
    // (corpus:"LT TF Xml Ns Prefixes"/Decl_EmptyPrefixOrNamespace Decl_EmptyPrefixOrNamespace; corpus:"LT XmT XPath Namespaces"/Namespaces_SetDefault_Via_Attribute af476).
    verify_ncname(&prefix)?;
    if uri.is_empty() {
        return Err(nav_argument());
    }
    // `xml` can be declared for its own namespace, which no other prefix can stand for (corpus PR 2676,
    // XmlAttribute_Name_XmlNamespaceDeclared_HasPrefixXml, XmlAttribute_CreateNamespaceDeclaration_XmlNamespaceOtherPrefix_Throws).
    if uri == XML_URI {
        assume(Assumption::XmlCreatedAttributePrefix);
        if prefix != "xml" {
            return Err(nav_argument());
        }
    } else if prefix == "xmlns" || prefix == "xml" {
        if uri != "urn:x" {
            return unsupported("CreateNamespaceDeclaration with the prefix xml or xmlns (only urn:x is pinned)");
        }
        return Err(nav_argument());
    }
    let declares_xml = uri == XML_URI;
    let attr = new_node(XData::Attribute {
        prefix: "xmlns".into(),
        local: prefix,
        ns: XMLNS_URI.into(),
        value: uri.into(),
    });
    if declares_xml {
        set_origin(&attr, Origin::Reserved);
    }
    Ok(tagged("XmlAttribute", attr))
}

pub(super) fn text_like_create(tag: &'static str, a: &[Value]) -> NResult {
    let t = lone_halves::value_arg(a, 0)?;
    Ok(tagged(
        tag,
        new_node(match tag {
            "XmlText" => XData::Text(t),
            "XmlCData" => XData::CData(t),
            _ => XData::Comment(t),
        }),
    ))
}
pub(super) fn text_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    text_like_create("XmlText", a)
}
pub(super) fn cdata_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    text_like_create("XmlCData", a)
}
pub(super) fn comment_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    text_like_create("XmlComment", a)
}

/// The name of a document type, as `XmlConvert.VerifyName` takes it: an empty name is an argument error, a bad character
/// the XML exception with its place (corpus:"LT P83 DocType Errors"/Create_InvalidNames, corpus:"LT P83 DocType Setters"/SetName).
pub(super) fn verify_name(name: &str) -> Result<(), Signal> {
    verify_name_with(name, true)
}

/// [`verify_name`] for a name without a prefix (`XmlConvert.VerifyNCName`): a colon is refused too (xml/xml/
/// corpus:"LT P97 Doc Query"/GetChildElements_LocalNameAndNamespace `*` and `b:r`).
pub(super) fn verify_ncname(name: &str) -> Result<(), Signal> {
    verify_name_with(name, false)
}

pub(super) fn verify_name_with(name: &str, colon: bool) -> Result<(), Signal> {
    if name.is_empty() {
        return Err(nav_argument());
    }
    for (i, c) in name.chars().enumerate() {
        let start = c == '_' || (colon && c == ':') || c.is_alphabetic();
        let rest = start || c.is_alphanumeric() || c == '-' || c == '.' || c == '\u{B7}';
        let message = if i == 0 && !start {
            format!(
                "Name cannot begin with the '{c}' character, hexadecimal value 0x{:02X}.",
                u32::from(c)
            )
        } else if !rest {
            create_names::not_in_a_name(c, u32::from(c))
        } else {
            continue;
        };
        return Err(xml_data_error(&message, 0, i + 1));
    }
    Ok(())
}

/// `XmlDocumentType.Create(Name[, Public[, System[, Subset]]])`: the arguments after the name make those properties
/// present (corpus:"LT P83 DocType Create"/Create_NameOnly, Create_ThreeArguments, Create_FourArguments).
pub(super) fn doctype_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    verify_name(&name)?;
    if !(1..=4).contains(&a.len()) {
        return unsupported(format!(
            "XmlDocumentType.Create with {} arguments (not pinned)",
            a.len()
        ));
    }
    let optional = |i| (i < a.len()).then(|| arg_text(a, i)).transpose();
    Ok(tagged(
        "XmlDocumentType",
        new_node(XData::DocType {
            name,
            public: optional(1)?,
            system: optional(2)?,
            subset: optional(3)?,
            args: a.len() as u8,
            system_emptied: false,
        }),
    ))
}

/// The markup of a document type (corpus:"LT P104 Write DocType"/P104_Text_Detached, corpus:"LT P104 DocType Create",
/// corpus:"LT P83 DocType Setters"/WriteToVariants). `None` for a public identifier with a quote, which raises; a quote
/// in the system identifier is written as it is. Assumption `xml-document-type-optional-parts` for such a system
/// identifier, for a type of one to three arguments outside [`pinned_parts`] or with a quote, and for one of three with a
/// part missing whose public identifier is empty or whose system identifier `SetSystemId('')` made empty (`system_emptied`).
pub(super) fn doctype_markup(
    name: &str,
    public: Option<&str>,
    system: Option<&str>,
    subset: Option<&str>,
    args: u8,
    system_emptied: bool,
) -> Option<String> {
    let quoted = |id: Option<&str>| id.is_some_and(|i| i.contains('"'));
    let all = public.is_some() && system.is_some() && subset.is_some();
    // Two arguments with '' are pinned (corpus:"LT P142 DocType Args"/P142_Create_TwoArguments), three are not.
    let pinned = args == 4
        || (pinned_parts(args, public.is_some(), system.is_some(), subset.is_some())
            && !(args == 3 && !all && (public == Some("") || system_emptied))
            && !quoted(public));
    if !pinned || (quoted(system) && !quoted(public)) {
        assume(Assumption::XmlDocumentTypeOptionalParts);
    }
    if quoted(public) {
        return None;
    }
    let id = match (public, system) {
        (Some(p), s) => format!("PUBLIC \"{p}\" \"{}\"", s.unwrap_or("")),
        (None, Some(s)) => format!("SYSTEM \"{s}\""),
        (None, None) => String::new(),
    };
    let subset = subset.map_or(String::new(), |i| format!("[{i}]"));
    Some(format!("<!DOCTYPE {name} {id}{subset}>"))
}

/// The type behind a receiver of a document type method; an unassigned variable raises `NotInitialized`.
pub(super) fn doctype_recv(r: Option<&mut Value>) -> Result<Handle, Signal> {
    recv_or_uninit(r, "XmlDocumentType")
}

/// Whether the pins show a type of one to three arguments with these parts present: all three, which the setters make
/// (corpus:"LT P142 DocType Args"/P142_Setters_On_OneArgument, P142_Setters_On_TwoArguments, P142_Setters_On_ThreeArguments,
/// P142_Setters_On_ThreeArguments_EmptyValues), or the ones `Create` made (corpus:"LT P142 DocType Args"/P142_Create_TwoArguments,
/// P142_Getters_On_NewTypes_BeforeSetters). The setters themselves are pinned; a getter or a write of any other state
/// is assumption `xml-document-type-optional-parts`.
pub(super) fn pinned_parts(args: u8, public: bool, system: bool, subset: bool) -> bool {
    (public && system && subset) || (!subset && public == (args >= 2) && system == (args >= 3))
}

/// The getter of the name (`which` 0), public identifier (1), system identifier (2) or internal subset (3). A present
/// property answers true; an absent one answers false where the result is used, and raises as a statement
/// (corpus:"LT P83 DocType Create"/Create_NameOnly, Create_ThreeArguments). Every member of a type made with four
/// arguments is pinned. Of one to three, the statement form on a [`pinned_parts`] state is, except an empty value of three
/// arguments that no setter completed; the rest is assumption `xml-document-type-optional-parts`.
fn doctype_get(c: &mut dyn Ctx, r: Option<&mut Value>, out: &mut Value, which: usize) -> NResult {
    let h = doctype_recv(r)?;
    let (property, pinned) = with(&h, |d| match d {
        XData::DocType {
            name,
            public,
            system,
            subset,
            args,
            ..
        } => {
            let property = [Some(&*name), public.as_ref(), system.as_ref(), subset.as_ref()][which];
            let all = public.is_some() && system.is_some() && subset.is_some();
            let parts = pinned_parts(*args, public.is_some(), system.is_some(), subset.is_some());
            let empty_of_three = *args == 3 && !all && property.is_some_and(String::is_empty);
            let pinned = *args == 4 || (parts && !empty_of_three);
            (property.cloned(), pinned)
        }
        _ => (None, true),
    });
    let four = with(&h, |d| matches!(d, XData::DocType { args: 4, .. }));
    if !pinned || (!four && c.ret_used()) {
        assume(Assumption::XmlDocumentTypeOptionalParts);
    }
    match property {
        Some(text) => {
            *out = Value::Text(text.into());
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        None => Err(error(
            "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLMemberNotInitializedException' was thrown.",
            "MemberNotInitialized",
        )),
    }
}

macro_rules! doctype_get {
    ($fname:ident, $which:literal) => {
        pub(super) fn $fname(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
            doctype_get(c, r, &mut a[0], $which)
        }
    };
}
doctype_get!(doctype_get_name, 0);
doctype_get!(doctype_get_public, 1);
doctype_get!(doctype_get_system, 2);
doctype_get!(doctype_get_subset, 3);

macro_rules! doctype_set {
    ($fname:ident, $field:ident, $check:expr, $value:expr) => {
        pub(super) fn $fname(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
            let h = doctype_recv(r)?;
            let v = arg_text(a, 0)?;
            let check: fn(&str) -> Result<(), Signal> = $check;
            if let Err(e) = check(&v) {
                // `SetName('')` with a used result answers false on a type made with three arguments
                // (corpus:"LT P142 DocType Args"/P142_Setters_On_ThreeArguments_EmptyValues).
                let three = with(&h, |d| matches!(d, XData::DocType { args: 3, .. }));
                if three && v.is_empty() && c.ret_used() {
                    return Ok(Value::Boolean(false));
                }
                return Err(e);
            }
            with(&h, |d| {
                if let XData::DocType { $field, .. } = d {
                    *$field = $value(v);
                }
            });
            Ok(Value::Boolean(true))
        }
    };
}
doctype_set!(doctype_set_name, name, verify_name, std::convert::identity);
doctype_set!(doctype_set_public, public, |_| Ok(()), Some);
doctype_set!(doctype_set_system_value, system, |_| Ok(()), Some);
doctype_set!(doctype_set_subset, subset, |_| Ok(()), Some);

/// `SetSystemId`, which also notes whether it left the system identifier empty ([`doctype_markup`]).
pub(super) fn doctype_set_system(c: &mut dyn Ctx, mut r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = doctype_recv(r.as_deref_mut())?;
    let answer = doctype_set_system_value(c, r, a)?;
    with(&h, |d| {
        if let XData::DocType {
            system,
            system_emptied,
            ..
        } = d
        {
            *system_emptied = system.as_deref() == Some("");
        }
    });
    Ok(answer)
}

/// `XmlProcessingInstruction.Create(Target, Data)`: an empty target and `xml` raise an Argument error, a target with a blank the
/// XML name error (corpus:"LT XmT Nodes"/PI_Create `empty_target`, `xml_target`, `space_target`); data holding `?>` is taken (`bad_data`).
/// Other invalid targets are not pinned.
pub(super) fn pi_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let target = arg_txt(a, 0)?;
    create_names::check_forbidden(&target)?;
    let target = String::from(target);
    if target == "xml" {
        return Err(nav_argument());
    }
    check_pi_target(&target)?;
    Ok(tagged(
        "XmlProcessingInstruction",
        new_node(XData::Pi {
            target,
            data: lone_halves::value_arg(a, 1)?,
        }),
    ))
}

pub(super) fn decl_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    Ok(tagged(
        "XmlDeclaration",
        new_node(XData::Declaration {
            version: arg_text(a, 0)?,
            encoding: arg_text(a, 1)?,
            standalone: arg_text(a, 2)?,
            explicit: true,
        }),
    ))
}

macro_rules! decl_prop {
    ($name:ident, $field:ident) => {
        pub(super) fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
            let h = recv_or_uninit(r, "XmlDeclaration")?;
            if let Some(v) = a.first() {
                let t = crate::native::text_of(v)
                    .ok_or_else(|| Signal::Unsupported("non-text declaration value".into()))?;
                with(&h, |d| {
                    if let XData::Declaration { $field, .. } = d {
                        *$field = t.to_string();
                    }
                });
                return Ok(Value::Null);
            }
            Ok(Value::Text(
                with(&h, |d| match d {
                    XData::Declaration { $field, .. } => $field.clone(),
                    _ => String::new(),
                })
                .into(),
            ))
        }
    };
}
decl_prop!(decl_version, version);
decl_prop!(decl_encoding, encoding);
decl_prop!(decl_standalone, standalone);

pub(super) fn value_prop(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // Reading the Value of an unassigned XmlAttribute raises NotInitialized (corpus:"LT XmT Attributes"/Attribute_Uninitialized Attribute_Uninitialized).
    if a.is_empty() && unassigned(&r, "XmlAttribute") {
        return Err(uninitialized("XmlAttribute"));
    }
    // A text, CDATA section or comment names its type, read or set (`recv_or_uninit`).
    let own = match r.as_deref() {
        Some(Value::Library(name, _)) => name.to_string(),
        _ => String::new(),
    };
    let h = recv_or_uninit(r, &own)?;
    if let Some(v) = a.first() {
        let t = crate::native::text_of(v).ok_or_else(|| Signal::Unsupported("non-text XML value".into()))?;
        let undeclarable = origin_of(&h) == Origin::Reserved
            && with(
                &h,
                |d| matches!(d, XData::Attribute { local, ns, .. } if ns == XMLNS_URI && !is_declarable(local, &t)),
            );
        if undeclarable {
            // BC stops the test (corpus PR 2676, the comment on these calls in XmlAttributes.al).
            return unsupported("a declaration given the value of a namespace its prefix cannot stand for");
        }
        with(&h, |d| match d {
            XData::Attribute { value, .. } => lone_halves::replace(value, t.to_string().into()),
            XData::Text(s) | XData::CData(s) | XData::Comment(s) => lone_halves::replace(s, t.to_string().into()),
            _ => {}
        });
        return Ok(Value::Null);
    }
    let value = with(&h, |d| match d {
        XData::Attribute { value, .. } => value.clone(),
        XData::Text(s) | XData::CData(s) | XData::Comment(s) => s.clone(),
        _ => Txt::default(),
    });
    Ok(Value::Text(lone_halves::read(&h, value)))
}

pub(super) fn pi_get_target(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    a[0] = Value::Text(
        with(&h, |d| match d {
            XData::Pi { target, .. } => target.clone(),
            _ => String::new(),
        })
        .into(),
    );
    Ok(Value::Boolean(true))
}

pub(super) fn pi_get_data(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv_or_uninit(r, "XmlProcessingInstruction")?;
    // What GetData reads of data holding the end marker is not pinned (only how it is written).
    if with(
        &h,
        |d| matches!(d, XData::Pi { data, .. } if data.audited_str().contains("?>")),
    ) {
        return unsupported("XmlProcessingInstruction.GetData of data holding `?>` (not pinned)");
    }
    let data = with(&h, |d| match d {
        XData::Pi { data, .. } => data.clone(),
        _ => Txt::default(),
    });
    a[0] = Value::Text(lone_halves::read(&h, data));
    Ok(Value::Boolean(true))
}

/// A processing instruction target: an empty one raises an Argument error and one with a blank (after a valid start) the XML
/// name error (corpus:"LT P90 PI Read"/PI_GetSetTargetAndData, corpus:"LT XmT Nodes"/PI_Create); another valid name is taken. Other invalid names, and `xml` in
/// any case, are not pinned (Create raises for `xml` itself).
pub(super) fn check_pi_target(name: &str) -> Result<(), Signal> {
    if let Err(e) = verify_name(name) {
        let chars: Vec<char> = name.chars().collect();
        let first_bad = chars.iter().position(|c| !is_name_char(*c));
        let pinned = chars.is_empty()
            || (chars.first().copied().is_some_and(is_name_start) && first_bad.is_some_and(|i| chars[i] == ' '));
        if pinned {
            return Err(e);
        }
        return unsupported(format!("the processing instruction target `{name}` (not pinned)"));
    }
    if name.eq_ignore_ascii_case("xml") {
        return unsupported(format!("the processing instruction target `{name}` (not pinned)"));
    }
    Ok(())
}

/// `XmlProcessingInstruction.SetTarget(Name)` (corpus:"LT P90 PI Read"/PI_GetSetTargetAndData PI_GetSetTargetAndData):
/// `t2` is written `<?t2 data1?>`; an empty name raises an Argument error and a name with a blank the XML name error, both
/// leaving the target as it was. Other invalid names, and names starting with `xml`, are not pinned.
pub(super) fn pi_set_target(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    let name = arg_text(a, 0)?;
    check_pi_target(&name)?;
    with(&h, |d| {
        if let XData::Pi { target, .. } = d {
            *target = name;
        }
    });
    Ok(Value::Null)
}

/// `XmlProcessingInstruction.SetData(Data)`: an empty text leaves `<?t2?>` and GetData reads it empty (corpus:"LT P90 PI Read"/PI_GetSetTargetAndData
/// `doc-after-empty-data`; corpus:"LT XmT Nodes"/PI_Create `setdata`); `?>` is taken and written `? >` (corpus:"LT P90 PI Read"/SetValue_Special_2 `pi-end-doc`).
pub(super) fn pi_set_data(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv_or_uninit(r, "XmlProcessingInstruction")?;
    let v = arg_text(a, 0)?;
    with(&h, |d| {
        if let XData::Pi { data, .. } = d {
            lone_halves::replace(data, v.into());
        }
    });
    Ok(Value::Null)
}
