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
        Value::Text(t) | Value::Code(t) if t.trim().is_empty() => new_node(XData::Text(t.to_string())),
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

pub(super) fn element_create_name(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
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
    element_content(&a[1..])?.insert_into(&el, None)?;
    Ok(tagged("XmlElement", el))
}

/// A node as the second argument is content, not a namespace: `Create(Name, Node, ...)` is `Create(Name, content...)`
/// (corpus branch probe-10977-xml-attr-create-cells, not pushed, Create_*;
/// corpus-pr2393:"LT PnA Xml Empty Text"/Element_Create_EmptyStringBesideOtherContent_KeepsOtherContent `c17`, `c18`).
/// Measured on 27.5, 28.5 and 29.0 the same: the second
/// argument an XmlText, XmlElement, XmlComment, XmlCData, XmlProcessingInstruction or XmlAttribute variable, or an XmlNode variable
/// that holds an element, and after it either texts only (none, empty, one, two) or one XmlElement or XmlText variable. Every other
/// call keeps main's path: the second argument is a namespace text (an XmlNodeList, a document, a node of another kind in an
/// XmlNode, a marked text, a Char) and a node there raises as before.
fn node_as_content(a: &[Value]) -> bool {
    let xml = |v: &Value| match v {
        Value::Library(name, h) if is_xml(h) => Some((name.as_str().to_owned(), h.clone())),
        _ => None,
    };
    let Some((name, h)) = a.get(1).and_then(xml) else {
        return false;
    };
    let k = kind(&h);
    let second = matches!(
        k,
        "XmlText" | "XmlElement" | "XmlComment" | "XmlCData" | "XmlProcessingInstruction" | "XmlAttribute"
    ) && (name == k || (name == "XmlNode" && k == "XmlElement"));
    let rest = &a[2..];
    let texts = rest
        .iter()
        .all(|v| matches!(v, Value::Text(t) | Value::Code(t) if !t.has_marker() && !t.has_lone()));
    let one_node = matches!(rest, [v] if matches!(xml(v), Some((n, h)) if n == kind(&h) && matches!(n.as_str(), "XmlText" | "XmlElement")));
    // A text after an XmlText is appended to that node (`appended_to_text_node`): measured for one never attached only.
    let appends = k == "XmlText" && rest.iter().any(|v| !is_empty_string(v));
    second && (texts || one_node) && (!appends || never_attached(&h))
}

/// `Create(Name, XmlText, 'x', ...)`: the texts after the XmlText variable are appended to that node, which holds them afterwards
/// (`Tx.Value` is `tx`; the same node is the one child), and the call goes on without them. Gate: [`node_as_content`].
fn appended_to_text_node(a: &[Value]) -> Vec<Value> {
    let mut args = a.to_vec();
    let Some(Value::Library(name, h)) = a.get(1) else {
        return args;
    };
    let tail: String = a[2..]
        .iter()
        .filter_map(|v| match v {
            Value::Text(t) | Value::Code(t) => Some(t.to_string()),
            _ => None,
        })
        .collect();
    // The texts alone (a second node after the XmlText is not appended to it).
    if name.as_str() == "XmlText"
        && !tail.is_empty()
        && a[2..].iter().all(|v| matches!(v, Value::Text(_) | Value::Code(_)))
    {
        with(h, |d| {
            if let XData::Text(t) = d {
                t.push_str(&tail);
            }
        });
        args.truncate(2);
    }
    args
}

pub(super) fn element_create_ns(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if node_as_content(a) {
        assume(Assumption::XmlEmptyStringContent);
        return element_create_name(c, r, &mut appended_to_text_node(a));
    }
    let (local, ns) = (arg_text(a, 0)?, arg_text(a, 1)?);
    if a.len() == 2 {
        create_names::check_create_name(&local, create_names::Site::ElementNs(&ns))?;
    }
    check_name(&local)?;
    let el = new_node(XData::Element {
        prefix: String::new(),
        local,
        ns,
        attrs: Vec::new(),
        children: Vec::new(),
        end_tag: EndTag::No,
    });
    element_content(&a[2..])?.insert_into(&el, None)?;
    Ok(tagged("XmlElement", el))
}

pub(super) fn plain_attribute(name: String, value: String) -> NResult {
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
    let name = arg_text(a, 0)?;
    create_names::check_create_name(&name, create_names::Site::Attribute)?;
    plain_attribute(name, arg_text(a, 1)?)
}

pub(super) fn attribute_create_ns(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (local, ns, value) = (arg_text(a, 0)?, arg_text(a, 1)?, arg_text(a, 2)?);
    create_names::check_create_name(&local, create_names::Site::AttributeNs(&ns))?;
    if ns.is_empty() {
        return plain_attribute(local, value);
    }
    // The attribute has no prefix of its own: detached it is named `p0:k`, attached it takes the prefix a declaration gives it or
    // the writer makes one up (corpus:"LT TF Xml Ns Prefixes"/Attribute_PrefixNumbering, Decl7208_AttributeInNamespace).
    // A name with a colon or an invalid name is not pinned with a namespace.
    if local.contains(':') {
        return unsupported("XmlAttribute.Create with a namespace and a colon in the name (not pinned)");
    }
    check_name(&local)?;
    Ok(tagged(
        "XmlAttribute",
        new_node(XData::Attribute {
            prefix: String::new(),
            local,
            ns,
            value,
        }),
    ))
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
    if prefix == "xmlns" || prefix == "xml" {
        if uri != "urn:x" {
            return unsupported("CreateNamespaceDeclaration with the prefix xml or xmlns (only urn:x is pinned)");
        }
        return Err(nav_argument());
    }
    let (p, l) = ("xmlns".to_string(), prefix);
    Ok(tagged(
        "XmlAttribute",
        new_node(XData::Attribute {
            prefix: p,
            local: l,
            ns: XMLNS_URI.into(),
            value: uri,
        }),
    ))
}

pub(super) fn text_like_create(tag: &'static str, a: &[Value]) -> NResult {
    let t = arg_text(a, 0)?;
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
    let hex = |c: char| format!("0x{:02X}", u32::from(c));
    for (i, c) in name.chars().enumerate() {
        let start = c == '_' || (colon && c == ':') || c.is_alphabetic();
        let rest = start || c.is_alphanumeric() || c == '-' || c == '.' || c == '\u{B7}';
        let message = if i == 0 && !start {
            format!(
                "Name cannot begin with the '{c}' character, hexadecimal value {}.",
                hex(c)
            )
        } else if !rest {
            format!(
                "The '{c}' character, hexadecimal value {}, cannot be included in a name.",
                hex(c)
            )
        } else {
            continue;
        };
        return Err(xml_data_error(&message, 0, i + 1));
    }
    Ok(())
}

/// `XmlDocumentType.Create(Name, Public, System, Subset)` makes a usable type. `Create(Name)` and `Create(Name, Public,
/// System)` make one whose members raise `MemberNotInitialized` (corpus:"LT P83 DocType Create"/Create_NameOnly, Create_ThreeArguments);
/// the two-argument form is not pinned.
pub(super) fn doctype_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = arg_text(a, 0)?;
    verify_name(&name)?;
    let (public, system, subset, ready) = match a.len() {
        1 => (String::new(), String::new(), String::new(), false),
        // Written `<!DOCTYPE r PUBLIC "pub" "">` (corpus:"LT P104 Write DocType"/P104_Text_Detached#'v2_m1' `v2_m1`,
        // corpus:"LT P104 DocType Create" `doc2`); its getters are not pinned (doctype_get refuses them).
        2 => (arg_text(a, 1)?, String::new(), String::new(), false),
        3 => (arg_text(a, 1)?, arg_text(a, 2)?, String::new(), false),
        4 => (arg_text(a, 1)?, arg_text(a, 2)?, arg_text(a, 3)?, true),
        n => return unsupported(format!("XmlDocumentType.Create with {n} arguments (not pinned)")),
    };
    let args = a.len() as u8;
    Ok(tagged(
        "XmlDocumentType",
        new_node(XData::DocType {
            name,
            public,
            system,
            subset,
            ready,
            args,
        }),
    ))
}

/// The type behind a receiver of a document type method; an unassigned variable raises `NotInitialized`.
pub(super) fn doctype_recv(r: Option<&mut Value>) -> Result<Handle, Signal> {
    recv_or_uninit(r, "XmlDocumentType")
}

macro_rules! doctype_get {
    ($fname:ident, $field:ident) => {
        pub(super) fn $fname(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
            let h = doctype_recv(r)?;
            let (text, ready, args) = with(&h, |d| match d {
                XData::DocType { $field, ready, args, .. } => ($field.clone(), *ready, *args),
                _ => (String::new(), true, 4),
            });
            if args == 2 {
                return unsupported("a getter of a document type made by Create(Name, Public) (not pinned)");
            }
            if !ready {
                return Err(error(
                    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLMemberNotInitializedException' was thrown.",
                    "MemberNotInitialized",
                ));
            }
            a[0] = Value::Text(text.into());
            Ok(Value::Boolean(true))
        }
    };
}
doctype_get!(doctype_get_name, name);
doctype_get!(doctype_get_public, public);
doctype_get!(doctype_get_system, system);
doctype_get!(doctype_get_subset, subset);

macro_rules! doctype_set {
    ($fname:ident, $field:ident, $check:expr) => {
        pub(super) fn $fname(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
            let h = doctype_recv(r)?;
            let v = arg_text(a, 0)?;
            let check: fn(&str) -> Result<(), Signal> = $check;
            check(&v)?;
            let ready = with(&h, |d| match d {
                XData::DocType { ready, .. } => *ready,
                _ => true,
            });
            if !ready {
                return unsupported(
                    "a setter of a document type made by Create(Name) or Create(Name, Public, System) (not pinned)",
                );
            }
            with(&h, |d| {
                if let XData::DocType { $field, .. } = d {
                    *$field = v;
                }
            });
            Ok(Value::Boolean(true))
        }
    };
}
doctype_set!(doctype_set_name, name, verify_name);
doctype_set!(doctype_set_public, public, |_| Ok(()));
doctype_set!(doctype_set_system, system, |_| Ok(()));
doctype_set!(doctype_set_subset, subset, |_| Ok(()));

/// `XmlProcessingInstruction.Create(Target, Data)`: an empty target and `xml` raise an Argument error, a target with a blank the
/// XML name error (corpus:"LT XmT Nodes"/PI_Create `empty_target`, `xml_target`, `space_target`); data holding `?>` is taken (`bad_data`).
/// Other invalid targets are not pinned.
pub(super) fn pi_create(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let target = arg_text(a, 0)?;
    if target == "xml" {
        return Err(nav_argument());
    }
    check_pi_target(&target)?;
    Ok(tagged(
        "XmlProcessingInstruction",
        new_node(XData::Pi {
            target,
            data: arg_text(a, 1)?,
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
        with(&h, |d| match d {
            XData::Attribute { value, .. } => *value = t.to_string(),
            XData::Text(s) | XData::CData(s) | XData::Comment(s) => *s = t.to_string(),
            _ => {}
        });
        return Ok(Value::Null);
    }
    Ok(Value::Text(
        with(&h, |d| match d {
            XData::Attribute { value, .. } => value.clone(),
            XData::Text(s) | XData::CData(s) | XData::Comment(s) => s.clone(),
            _ => String::new(),
        })
        .into(),
    ))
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
    if with(&h, |d| matches!(d, XData::Pi { data, .. } if data.contains("?>"))) {
        return unsupported("XmlProcessingInstruction.GetData of data holding `?>` (not pinned)");
    }
    a[0] = Value::Text(
        with(&h, |d| match d {
            XData::Pi { data, .. } => data.clone(),
            _ => String::new(),
        })
        .into(),
    );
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
            *data = v;
        }
    });
    Ok(Value::Null)
}
