//! Members of an XmlElement nothing assigned (or cleared: a cleared one is an unassigned one, corpus:"LT UL Clear Xml Ref"/ClearXmlElement_NeverAssigned)
//! that corpus:"LT UH Unassigned XmlElement" measures (codeunit 66992; al-runner issue 7760). Every other
//! member, form and argument goes on to its native, which refuses an unassigned element (`dom.rs` `node_of`).
//!
//! `AsXmlNode` is not in [`measured`]: the probe's step (corpus:"LT UH Unassigned XmlElement"/Try, test corpus:"LT UH Unassigned XmlElement"/Unassigned_AsXmlNode) is `N := E.AsXmlNode(); N.WriteTo(T)`, so it
//! does not show which call raised; corpus:"LT UH AsXmlNode Unassigned" measures that `AsXmlNode` returns. See
//! [`as_xml_node`].

use super::*;

/// A member of XmlElement the probe called on an unassigned variable.
#[derive(Clone, Copy)]
pub(super) enum Member {
    InnerXml,
    SetAttribute,
    GetChildElements,
    Attributes,
    GetChildNodes,
    IsEmpty,
    Remove,
}

/// How far the corpus measures the arguments of `SetAttribute` on an unassigned XmlElement.
#[derive(PartialEq)]
enum SetAttributeShape {
    /// A valid name and a non-empty value, both Text: the pinned shape (corpus:"LT UH Unassigned XmlElement"/Try
    /// `('a', 'b')`). An invalid name has its own error on an assigned element and no pin says which check comes first.
    Pinned,
    /// Two or three Text or Code arguments with any value (an empty one, an invalid name, a namespace, an empty namespace):
    /// measured by the open probe (assumption `unassigned-setters`, corpus PR 2015, P10419UnassignedSetters.al codeunit 58414,
    /// tests Unassigned_SetAttribute, Unassigned_SetAttribute_EmptyInvalid, Unassigned_SetAttribute_Labels; Label constants
    /// reach the call as Text), the same on BC 27.5, 28.5 and 29.0.
    Probed,
    /// Any other argument count or type (an Integer, which BC does not compile; a Variant-held Label): not measured.
    Other,
}

fn set_attribute_shape(a: &[Value]) -> SetAttributeShape {
    let text = |v: &Value| matches!(v, Value::Text(_) | Value::Code(_));
    match a {
        [Value::Text(n), Value::Text(v)] if is_ncname(n) && !v.is_empty() => SetAttributeShape::Pinned,
        [x, y] if text(x) && text(y) => SetAttributeShape::Probed,
        [x, y, z] if text(x) && text(y) && text(z) => SetAttributeShape::Probed,
        _ => SetAttributeShape::Other,
    }
}

/// The type the error names for `member` called as the probe called it (`used`: whether the result is used, `a`: the
/// arguments), or `None` for another form. Each line cites the probe's step and its test.
fn measured(member: Member, a: &[Value], used: bool) -> Option<&'static str> {
    use Member::*;
    let none = a.is_empty();
    match member {
        // :28-29 `innerxml`, test :94; :35-39 `getchildelements` (Count of the list), test :114; :65-69 `getchildnodes`,
        // test :184; :72-73 `isempty`, test :204. The result is used.
        InnerXml | GetChildElements | GetChildNodes | IsEmpty if used && none => Some("XmlElement"),
        // :30-34 `setattribute`, `E.SetAttribute('a', 'b')` as a statement, test :104. The error names the attribute
        // collection the call goes through, so the argument values are not part of the shape (al-runner issue 7760,
        // `E.SetAttribute('Name', 'Value')` and `SetAttribute(Name, Format(Value, 0, 9))`). See [`set_attribute_shape`].
        SetAttribute if !used && set_attribute_shape(a) != SetAttributeShape::Other => Some("XmlAttributeCollection"),
        // :40-44 `attributes` and :70-71 `hasattributes` (`E.Attributes().Count()`), tests :124, :194. The result is used.
        Attributes if used && none => Some("XmlAttributeCollection"),
        // :74-78 `remove`, a statement, test :214.
        Remove if !used && none => Some("XmlNode"),
        _ => None,
    }
}

/// The error of `member` on the receiver `r` when `r` is an unassigned XmlElement and the call is a measured form; `Ok` to go on.
pub(super) fn check(r: &Option<&mut Value>, member: Member, a: &[Value], used: bool) -> Result<(), Signal> {
    if !unassigned(r, "XmlElement") {
        return Ok(());
    }
    match measured(member, a, used) {
        Some(nav) => {
            if matches!(member, Member::SetAttribute) && set_attribute_shape(a) == SetAttributeShape::Probed {
                crate::assumptions::assume(crate::assumptions::Assumption::UnassignedSetters);
            }
            Err(uninitialized(nav))
        }
        None => Ok(()),
    }
}

/// `N := E.AsXmlNode()` on an unassigned XmlElement `r` (the result used, no arguments): the XmlNode it returns, which holds
/// [`LibraryValue::XmlNodeOfUnassignedElement`]. `None` for any other receiver or form, which goes on as before.
///
/// Pinned by corpus:"LT UH AsXmlNode Unassigned": the call returns, directly (corpus:"LT UH AsXmlNode Unassigned"/AsXmlNode_Unassigned_Direct, test corpus:"LT UH AsXmlNode Unassigned"/AsXmlNode_Unassigned_Direct), in a TryFunction (corpus:"LT UH AsXmlNode Unassigned"/Try, test
/// corpus:"LT UH AsXmlNode Unassigned"/AsXmlNode_Unassigned) and on a cleared element (corpus:"LT UH AsXmlNode Unassigned"/Try, test corpus:"LT UH AsXmlNode Unassigned"/AsXmlNode_Cleared), the same on every supported major.
pub(super) fn as_xml_node(r: &Option<&mut Value>, a: &[Value], used: bool) -> Option<Value> {
    if !(unassigned(r, "XmlElement") && used && a.is_empty()) {
        return None;
    }
    Some(tagged(
        "XmlNode",
        Rc::new(RefCell::new(LibraryValue::XmlNodeOfUnassignedElement)),
    ))
}

/// Whether `v` is an XmlNode that holds the node [`as_xml_node`] returned (any copy of it shares the handle). Generic readers
/// that would answer a value on it (the Variant Is* checks, the List searches) refuse through this.
pub fn is_node_of_unassigned_element(v: &Value) -> bool {
    matches!(v, Value::Library(name, h)
        if name.as_str() == "XmlNode" && matches!(&*h.borrow(), LibraryValue::XmlNodeOfUnassignedElement))
}

fn is_its_node(r: &Option<&mut Value>) -> bool {
    r.as_deref().is_some_and(is_node_of_unassigned_element)
}

/// `B := N.IsXmlElement()` on the node [`as_xml_node`] returned (the result used; the overload has no arguments): Yes
/// (corpus:"LT UH AsXmlNode Unassigned"/Try, test corpus:"LT UH AsXmlNode Unassigned"/AsXmlNode_Unassigned_IsXmlElement, the same on every supported major). `None` for any other receiver or the statement form, which goes on as before (refused, `dom.rs`).
pub(super) fn is_xml_element(r: &Option<&mut Value>, used: bool) -> Option<Value> {
    if !(is_its_node(r) && used) {
        return None;
    }
    Some(Value::Boolean(true))
}

/// `N.WriteTo(T)` as a statement on the node [`as_xml_node`] returned: `NotInitialized` naming `XmlNode`
/// (corpus:"LT UH AsXmlNode Unassigned"/Try, test corpus:"LT UH AsXmlNode Unassigned"/AsXmlNode_Unassigned_WriteTo). `Ok` for every other receiver. The used form
/// (`Ok := N.WriteTo(T)`) is refused: not measured.
pub(super) fn write_to_text(r: &Option<&mut Value>, used: bool) -> Result<(), Signal> {
    if !is_its_node(r) {
        return Ok(());
    }
    if used {
        return unsupported(
            "the result of XmlNode.WriteTo(Text) on the XmlNode of an unassigned XmlElement (not measured)",
        );
    }
    Err(uninitialized("XmlNode"))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn node() -> Value {
        tagged(
            "XmlNode",
            Rc::new(RefCell::new(LibraryValue::XmlNodeOfUnassignedElement)),
        )
    }

    /// The statement raises NotInitialized (corpus:"LT UH AsXmlNode Unassigned"/AsXmlNode_Unassigned_WriteTo); the used form is refused.
    #[test]
    fn write_to_text_raises_and_refuses_the_used_form() {
        let mut n = node();
        assert!(matches!(write_to_text(&Some(&mut n), false), Err(Signal::Error(_))));
        assert!(matches!(
            write_to_text(&Some(&mut n), true),
            Err(Signal::Unsupported(_))
        ));
    }
}
