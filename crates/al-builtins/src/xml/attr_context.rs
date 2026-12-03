//! SelectNodes and SelectSingleNode with an attribute as the context node.
//!
//! BC evaluates no XPath from an attribute. A call whose result is used answers false and an empty list, and leaves the
//! last error as it was; the statement form raises `The requested operation is not supported.` with code
//! NotSupportedOperation, also for a path that is no XPath (where an element raises the XPath error). So the receiver
//! is checked before the path is read, and the rule reads no path.
//!
//! Pinned for an XmlAttribute receiver, result used, attached and detached, with and without a namespace manager, for
//! the paths of corpus:"LT P97 Attr Query" ([`PINNED_PATHS`]). Every other shape (an XmlNode holding an attribute,
//! another path, the statement form, the last error) runs through the assumption `xml-xpath-attribute-context`
//! (al-runner issue 10153, corpus PR 1882). An unassigned XmlAttribute raises NotInitialized naming XmlNode in
//! SelectNodes(Path, List) and SelectSingleNode(Path, Node) (corpus:"LT P97 Attr Query"/Select_Uninitialised).

use super::*;

/// The paths corpus:"LT P97 Attr Query" selects from an XmlAttribute with the result used: SelectNodes_Attached,
/// SelectSingleNode_Attached, Select_Detached, Select_InvalidPaths and Select_WithNamespaceManager; every one answers
/// false and an empty list.
const PINNED_PATHS: [&str; 29] = [
    ".",
    "..",
    "../@*",
    "@*",
    "/r",
    "../c",
    "//d",
    "parent::r",
    "ancestor::*",
    "text()",
    "preceding-sibling::*",
    "../zzz",
    "../c[@k='b']",
    "../c[1] | ../c[2]",
    "/",
    "ancestor::r",
    "../c[@k='b']/d",
    "zzz",
    "",
    "[[",
    "///",
    "count(../c)",
    "string(.)",
    "../zz:c",
    "nofunction()",
    " ",
    "../m:c",
    "../n:c",
    "../@m:q",
];

/// The answer of a SelectNodes or SelectSingleNode call whose context node `h` is an attribute: `Some(Ok(None))` (no
/// node, false) when the result is used, the NotSupportedOperation error for the statement form; `None` when `h` is no
/// attribute. `receiver` is the declared type of the receiver.
pub(super) fn select_from_attribute(
    c: &mut dyn Ctx,
    receiver: &str,
    h: &Handle,
    path: &str,
) -> Option<Result<Option<Vec<Handle>>, Signal>> {
    if !with(h, |d| matches!(d, XData::Attribute { .. })) {
        return None;
    }
    // Only these two types can hold an attribute; the probe measures both.
    if !matches!(receiver, "XmlAttribute" | "XmlNode") {
        return Some(unsupported(format!(
            "SelectNodes or SelectSingleNode on an attribute held by a {receiver} (not measured)"
        )));
    }
    let used = c.ret_used();
    if !(used && receiver == "XmlAttribute" && PINNED_PATHS.contains(&path)) {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlXpathAttributeContext);
    }
    Some(if used {
        Ok(None)
    } else {
        Err(error(
            "The requested operation is not supported.",
            "NotSupportedOperation",
        ))
    })
}

/// An unassigned XmlAttribute receiver of SelectNodes(Path, List) or SelectSingleNode(Path, Node) raises NotInitialized
/// naming XmlNode (corpus:"LT P97 Attr Query"/Select_Uninitialised `nodes`, `single`, `nodes_empty`).
pub(super) fn recv_select(r: Option<&mut Value>) -> Result<Handle, Signal> {
    if unassigned(&r, "XmlAttribute") {
        return Err(uninitialized("XmlNode"));
    }
    recv_text_kind_or_uninit(r)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::native::tests::TestCtx;

    #[test]
    fn an_attribute_held_by_another_type_refuses() {
        let at = new_node(XData::Attribute {
            prefix: String::new(),
            local: "x".into(),
            ns: String::new(),
            value: "2".into(),
        });
        let answer = select_from_attribute(&mut TestCtx::default(), "Variant", &at, "..");
        assert!(matches!(answer, Some(Err(Signal::Unsupported(_)))));
    }

    #[test]
    fn a_node_that_is_no_attribute_keeps_the_xpath() {
        let text = new_node(XData::Text("v".into()));
        assert!(select_from_attribute(&mut TestCtx::default(), "XmlNode", &text, "..").is_none());
    }
}
