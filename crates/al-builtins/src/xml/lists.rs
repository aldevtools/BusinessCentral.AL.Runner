//! `XmlNodeList` natives and the `Variant.Is*` checks.

use super::*;

/// The nodes of an `XmlNodeList` as `XmlNode` values, for `foreach`. `None` for any other value.
pub fn node_list_items(v: &Value) -> Option<Vec<Value>> {
    let Value::Library(name, h) = v else { return None };
    match &*h.borrow() {
        // A never-assigned XmlNodeList (also the unassigned named return value of a procedure, called directly or through an
        // interface) runs zero times (corpus:"LT Y44 Foreach Fresh NodeList"/ForeachNodeList_NeverAssigned ForeachNodeList_NeverAssigned,
        // corpus:"LT Y44 Foreach Fresh NodeList"/ForeachNodeList_InterfaceEmptyReturn ForeachNodeList_InterfaceEmptyReturn, corpus:"LT Y44 Foreach Fresh NodeList"/ForeachNodeList_LocalEmptyReturn ForeachNodeList_LocalEmptyReturn).
        LibraryValue::Empty if name.eq_ignore_ascii_case("XmlNodeList") => Some(Vec::new()),
        LibraryValue::XmlList(items, _) => Some(items.iter().map(|n| tagged("XmlNode", n.clone())).collect()),
        // An XmlAttributeCollection gives its XmlAttributes in document order (corpus:"PV Label Foreach Probe",
        // staging 8217373).
        LibraryValue::XmlAttrs(owner) => Some(attrs_of(owner).into_iter().map(|a| tagged("XmlAttribute", a)).collect()),
        _ => None,
    }
}

pub(super) fn list_items(r: Option<&mut Value>) -> Result<Vec<Handle>, Signal> {
    match r {
        Some(Value::Library(_, h)) => match &*h.borrow() {
            LibraryValue::XmlList(v, _) => Ok(v.clone()),
            LibraryValue::Empty => Ok(Vec::new()),
            _ => unsupported("XmlNodeList method on something else"),
        },
        _ => unsupported("XmlNodeList method without a receiver"),
    }
}

pub(super) fn list_count(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    Ok(Value::Integer(list_items(r)?.len() as i32))
}

/// The call that made the list in `r`; [`ListOrigin::OTHER`] for a list nobody assigned.
fn list_origin(r: &Option<&mut Value>) -> ListOrigin {
    match r {
        Some(Value::Library(_, h)) => match &*h.borrow() {
            LibraryValue::XmlList(_, origin) => *origin,
            _ => ListOrigin::OTHER,
        },
        _ => ListOrigin::OTHER,
    }
}

/// The lists whose `Get` out of range the corpus pins: the call, the kind of node it was called on, the count and the indexes.
const PINNED_GET: &[(ListCall, &str, i32, &[i32])] = &[
    // corpus:"LT DE XmlNodeList Get"/Get_WithoutBoolean_Indexes Get_WithoutBoolean_Indexes: `Root.GetChildElements('b')` of three.
    (ListCall::ChildElementsNamed, "XmlElement", 3, &[-1, 0, 4]),
    // corpus:"LT DE XmlNodeList Get"/Get_WithoutBoolean_EmptyList Get_WithoutBoolean_EmptyList: `Root.GetChildNodes()` of an empty element.
    (ListCall::ChildNodes, "XmlElement", 0, &[1]),
];

/// The lists corpus PR 1856 measured (assumed `xml-list-get-out-of-range`): the call, the kind of node it was called on (an
/// `XmlNode` that holds an element is an element) and the counts. Each was called with the indexes of [`is_measured_get_index`].
const MEASURED_GET: &[(ListCall, &str, &[i32])] = &[
    // XmlListGetBounds.al:214; XmlListGetReceivers.al:149, :171, :189.
    (ListCall::ChildElementsNamed, "XmlElement", &[3]),
    (ListCall::ChildElements, "XmlElement", &[0, 1, 3]),
    // XmlListGetBounds.al:184; XmlListGetReceivers.al:209, :231 (elements and text nodes).
    (ListCall::ChildNodes, "XmlElement", &[0, 1, 3]),
    // XmlListGetReceivers.al:251, :274, :295 (a comment and the root).
    (ListCall::ChildNodes, "XmlDocument", &[0, 1, 2]),
    // XmlListGetBounds.al:133, :158; XmlListGetReceivers.al:320, :346, :370, :398.
    (ListCall::SelectNodes, "XmlDocument", &[0, 1]),
    (ListCall::SelectNodes, "XmlElement", &[0, 1]),
    // XmlListGetReceivers.al:424, :457.
    (ListCall::SelectNodesNs, "XmlDocument", &[2]),
    (ListCall::DescendantElements, "XmlElement", &[3]),
];

/// `XmlNodeList.Get(Index, var Node)` out of range as a statement raises, with the code `IndexOutOfBounds`: index 0 the text
/// `The parameter index must have a value greater than zero.`, any other index `Index out of bounds.`. The Boolean form returns
/// false and leaves the variable (the caller). Pinned for [`PINNED_GET`], assumed for [`MEASURED_GET`]; every other list or
/// index keeps its refusal.
fn out_of_range(origin: ListOrigin, count: usize, i: i32) -> NResult {
    let count = i32::try_from(count).unwrap_or(i32::MAX);
    let pinned = PINNED_GET
        .iter()
        .any(|(call, on, n, idx)| (*call, *on, *n) == (origin.call, origin.on, count) && idx.contains(&i));
    let measured = MEASURED_GET
        .iter()
        .any(|(call, on, counts)| (*call, *on) == (origin.call, origin.on) && counts.contains(&count))
        && is_measured_get_index(count, i);
    if !pinned && !measured {
        return unsupported("XmlNodeList.Get out of range of a list the corpus does not measure, result unused");
    }
    if !pinned {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlListGetOutOfRange);
    }
    match i {
        0 => crate::native::raise(
            "The parameter index must have a value greater than zero.",
            "IndexOutOfBounds",
        ),
        _ => crate::native::raise("Index out of bounds.", "IndexOutOfBounds"),
    }
}

pub(super) fn list_get(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let never_assigned = matches!(&r, Some(Value::Library(_, h)) if matches!(&*h.borrow(), LibraryValue::Empty));
    let origin = list_origin(&r);
    let items = list_items(r)?;
    let Value::Integer(i) = a[0] else {
        return unsupported("node list index that is not an Integer");
    };
    match usize::try_from(i - 1).ok().and_then(|i| items.get(i).cloned()) {
        Some(n) => {
            a[1] = tagged("XmlNode", n);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // Get as a statement on a never-assigned list raises (corpus:"LT Y44 Foreach Fresh NodeList"/NodeList_NeverAssigned_Members NodeList_NeverAssigned_Members).
        None if never_assigned => crate::native::raise("Index out of bounds.", "IndexOutOfBounds"),
        None => out_of_range(origin, items.len(), i),
    }
}

// ---------------------------------------------------------- Variant.Is*

/// A Variant holding an `XmlNode` reports the kind of the node it holds, never `XmlNode` itself (types/variant/
/// corpus:"LT P89 Is Xml Nodes"/Node_FromEachKind, NodeVsSpecific_Casting: `IsXmlDocument` for a document node, `IsXmlNode` No).
/// The XmlNode that AsXmlNode of an unassigned XmlElement returned is refused: not measured in a Variant
/// (`unassigned_element.rs`).
pub(super) fn variant_has(v: &Value, tag: &str) -> Result<bool, Signal> {
    Ok(match v {
        Value::Library(n, h) if n.eq_ignore_ascii_case("XmlNode") && is_xml(h) => tag != "XmlNode" && kind(h) == tag,
        v if unassigned_element::is_node_of_unassigned_element(v) => {
            return unsupported(format!(
                "Variant.Is{tag} of the XmlNode that AsXmlNode of an unassigned XmlElement returned (not measured)"
            ));
        }
        v => v.is(tag),
    })
}

macro_rules! variant_is {
    ($($fname:ident => $tag:literal),* $(,)?) => {
        $(pub(super) fn $fname(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
            Ok(Value::Boolean(match r {
                Some(v) => variant_has(v, $tag)?,
                None => false,
            }))
        })*

        pub(super) fn variant_is_fn(method: &str) -> Option<NativeFn> {
            Some(match method {
                $(concat!("Is", $tag) => $fname,)*
                _ => return None,
            })
        }
    };
}
variant_is! {
    v_is_xml_attribute => "XmlAttribute",
    v_is_xml_attribute_collection => "XmlAttributeCollection",
    v_is_xml_cdata => "XmlCData",
    v_is_xml_comment => "XmlComment",
    v_is_xml_declaration => "XmlDeclaration",
    v_is_xml_document => "XmlDocument",
    v_is_xml_document_type => "XmlDocumentType",
    v_is_xml_element => "XmlElement",
    v_is_xml_name_table => "XmlNameTable",
    v_is_xml_namespace_manager => "XmlNamespaceManager",
    v_is_xml_node => "XmlNode",
    v_is_xml_node_list => "XmlNodeList",
    v_is_xml_pi => "XmlProcessingInstruction",
    v_is_xml_read_options => "XmlReadOptions",
    v_is_xml_text => "XmlText",
    v_is_xml_write_options => "XmlWriteOptions",
    v_is_json_array => "JsonArray",
    v_is_json_object => "JsonObject",
    v_is_json_token => "JsonToken",
    v_is_json_value => "JsonValue",
}
