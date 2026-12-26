//! `xml:space` when it is written: BC's writer trims the value and takes `default` and `preserve` only.
//!
//! Every `WriteTo` of a node that holds another value fails: as a statement it raises the argument error, with its result used
//! it answers No, and the Text variable stays as it was. The value itself is not changed, so `Value` and `InnerXml` give the
//! spaces too. Measured by corpus PR 2676 (XmlElement_WriteTo_XmlSpace_EachValue, XmlSpace_InvalidValue_EachWrite,
//! XmlSpace_InvalidValue_ResultUsed, XmlSpace_SpacesAroundTheValue_EachWrite) and run under `xml-created-attribute-prefix`.
//!
//! An invalid value that was read, or that `Value` gave to an attribute that was read, keeps main's result: BC does not read the
//! first, and nobody measured the second. Refused for one that was made: a stream (it keeps
//! the bytes up to the start tag), and InnerXml and the name of a detached attribute, where BC stops the test.

use super::*;
use crate::assumptions::{Assumption, assume};

/// The value of `attr` when it is an `xml:space` attribute.
fn value_of(attr: &Handle) -> Option<String> {
    with(attr, |d| match d {
        XData::Attribute { local, ns, value, .. } if ns == XML_URI && local == "space" => Some(value.to_string()),
        _ => None,
    })
}

/// `value` as `WriteTo` writes it, `None` when it raises. A no-break space is not trimmed.
fn trimmed(value: &str) -> Option<&str> {
    let value = value.trim_matches([' ', '\t', '\r', '\n']);
    matches!(value, "default" | "preserve").then_some(value)
}

/// Whether `attr` is an `xml:space` that was made, not read, with a value `WriteTo` does not take.
fn is_invalid(attr: &Handle) -> bool {
    origin_of(attr) == Origin::Reserved && value_of(attr).is_some_and(|v| trimmed(&v).is_none())
}

/// Whether `h` is or holds such an attribute.
fn holds_invalid(h: &Handle) -> bool {
    is_invalid(h) || attrs_of(h).iter().any(is_invalid) || children_of(h).iter().any(holds_invalid)
}

/// `WriteTo` of `h` into a Text: the answer when it holds an invalid `xml:space`, `None` when it can be written.
pub(super) fn failed_write(h: &Handle, ret_used: bool) -> Option<NResult> {
    if !holds_invalid(h) {
        return None;
    }
    assume(Assumption::XmlCreatedAttributePrefix);
    Some(if ret_used {
        Ok(Value::Boolean(false))
    } else {
        Err(nav_argument())
    })
}

/// The value the writer gives `attr` in place of its own: the trimmed one of an `xml:space` in a `WriteTo`. Refuses an invalid
/// one that [`failed_write`] did not answer.
pub(super) fn written_value(attr: &Handle, write_to: bool) -> Result<Option<String>, Signal> {
    if is_invalid(attr) {
        return unsupported(
            "an xml:space attribute with a value other than default and preserve in a stream or in InnerXml",
        );
    }
    let own = value_of(attr);
    let new = own
        .as_deref()
        .and_then(trimmed)
        .filter(|v| write_to && own.as_deref() != Some(*v));
    if new.is_some() {
        assume(Assumption::XmlCreatedAttributePrefix);
    }
    Ok(new.map(str::to_string))
}

/// Name and NamespacePrefix of `attr`: BC stops the test when it is detached and invalid.
pub(super) fn check_name_read(attr: &Handle) -> Result<(), Signal> {
    if parent_of(attr).is_none() && is_invalid(attr) {
        return unsupported("the name of a detached xml:space attribute with a value other than default and preserve");
    }
    Ok(())
}
