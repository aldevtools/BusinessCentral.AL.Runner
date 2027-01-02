//! Attribute and `XmlAttributeCollection` natives.

use super::*;
use crate::assumptions::{Assumption, assume};

// ----- attributes

/// `XmlElement.SetAttribute(Name, Value)`.
pub(super) fn set_attribute(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::SetAttribute, a, c.ret_used())?;
    let h = recv(r)?;
    let name = arg_txt(a, 0)?;
    create_names::check_set_attribute(&name)?;
    set_plain_attribute(&h, name.into(), lone_halves::value_arg(a, 1)?)
}

/// Gives `h` the attribute `name` without a namespace, or the one it has the value.
fn set_plain_attribute(h: &Handle, name: String, value: Txt) -> NResult {
    // `SetAttribute('xmlns:q', ..)` raises the XML name error at the colon and adds nothing
    // (corpus:"LT XmT Attributes"/Attribute_Xmlns_Handling Attribute_Xmlns_Handling `af404`, `set_xmlns_q`). Other prefixed names are not pinned.
    if name.strip_prefix("xmlns:").is_some_and(is_ncname) {
        verify_ncname(&name)?;
    }
    check_name(&name)?;
    let existing = attrs_of(h).into_iter().find(|x| {
        with(
            x,
            |d| matches!(d, XData::Attribute { local, ns, .. } if *local == name && ns.is_empty()),
        )
    });
    match existing {
        Some(x) => with(&x, |d| {
            if let XData::Attribute { value: v, .. } = d {
                lone_halves::replace(v, value);
            }
        }),
        None => {
            let at = new_node(XData::Attribute {
                prefix: String::new(),
                local: name,
                ns: String::new(),
                value,
            });
            insert(h, None, vec![at])?;
        }
    }
    Ok(Value::Null)
}

pub(super) fn remove_attribute(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = recv(r)?;
    let target = match a.first() {
        // An attribute object names the attribute to remove from the receiver by its name: one that belongs to another element
        // removes nothing there and leaves its own element alone, and one that no element holds removes the receiver's attribute of
        // that name; removing it again is silent (corpus:"LT XML RemoveAttr Obj":
        // RemoveAttribute_ByObject).
        Some(Value::Library(..)) => {
            let attr = node_of(&a[0])?;
            let key = with(&attr, |d| match d {
                XData::Attribute { local, ns, .. } => Some((local.clone(), ns.clone())),
                _ => None,
            });
            let Some((name, ns)) = key else {
                return unsupported("RemoveAttribute with something that is no attribute");
            };
            let found = attrs_of(&h).into_iter().find(|x| {
                with(
                    x,
                    |d| matches!(d, XData::Attribute { local, ns: n, .. } if *local == name && *n == ns),
                )
            });
            match found {
                Some(x) => x,
                None => return Ok(Value::Null),
            }
        }
        _ => {
            let name = arg_text(a, 0)?;
            let ns = if a.len() > 1 { arg_text(a, 1)? } else { String::new() };
            match find_attribute_to_remove(&h, &name, &ns)? {
                Some(x) => x,
                None => return Ok(Value::Null),
            }
        }
    };
    detach(&target);
    Ok(Value::Null)
}

/// The attribute `RemoveAttribute(Name)` or `RemoveAttribute(LocalName, NamespaceUri)` takes off `h`: the name is a local
/// name without a prefix (`p:a` raises the XML name error, corpus:"LT AY Xml Remove Ns Attribute"/RemoveAttribute_ByName_PrefixedPA
/// RemoveAttribute_ByName_PrefixedPA, corpus:"LT AY Xml Remove Ns Attribute"/RemoveAttribute_ByLocalNameAndNamespace_3 `ns_prefixed_local`), matched with the namespace (none for the one-argument form:
/// `b` leaves `p:b`, corpus:"LT AY Xml Remove Ns Attribute"/RemoveAttribute_ByName_LocalB RemoveAttribute_ByName_LocalB; corpus:"LT AY Xml Remove Ns Attribute"/RemoveAttribute_ByLocalNameAndNamespace_1 `ns_a_p`, `ns_a_empty`). A name nothing matches removes nothing
/// (corpus:"LT XmT Attributes"/RemoveAttribute RemoveAttribute `remove_missing`; corpus:"LT AY Xml Remove Ns Attribute"/RemoveAttribute_ByLocalNameAndNamespace_3 `ns_unknown`). Other invalid
/// names are not pinned.
pub(super) fn find_attribute_to_remove(h: &Handle, name: &str, ns: &str) -> Result<Option<Handle>, Signal> {
    if let Err(e) = verify_ncname(name) {
        let chars: Vec<char> = name.chars().collect();
        let first_bad = chars.iter().position(|c| !is_name_char(*c));
        if chars.first().copied().is_some_and(is_name_start) && first_bad.is_some_and(|i| chars[i] == ':') {
            return Err(e);
        }
        return unsupported(format!("RemoveAttribute of the name `{name}` (not pinned)"));
    }
    Ok(attrs_of(h).into_iter().find(|x| {
        with(
            x,
            |d| matches!(d, XData::Attribute { local, ns: n, .. } if local == name && n == ns),
        )
    }))
}

/// `XmlAttributeCollection.Remove`: by attribute (one this element holds: xml/xml/
/// corpus:"LT P104 AttrCollection"/P104_Remove_Attribute P104_Remove_Attribute, its value stays readable), by name or by local name and namespace (corpus:"LT P104 AttrCollection"/P104_Remove_ByName_Overloads
/// P104_Remove_ByName_Overloads; a missing one removes nothing). An attribute of another element, and a name with a prefix,
/// are not pinned.
pub(super) fn attrs_remove(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let owner = owner_of(r)?;
    if let Some(Value::Library(..)) = a.first() {
        let attr = node_of(&a[0])?;
        if !attrs_of(&owner).iter().any(|x| Rc::ptr_eq(x, &attr)) {
            return unsupported("XmlAttributeCollection.Remove of an attribute its element does not hold (not pinned)");
        }
        detach(&attr);
        return Ok(Value::Null);
    }
    let name = arg_text(a, 0)?;
    if !is_ncname(&name) {
        return unsupported(format!(
            "XmlAttributeCollection.Remove of the name `{name}` (not pinned)"
        ));
    }
    let ns = if a.len() > 1 { arg_text(a, 1)? } else { String::new() };
    if let Some(x) = find_attribute_to_remove(&owner, &name, &ns)? {
        detach(&x);
    }
    Ok(Value::Null)
}

pub(super) fn remove_all_attributes(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let h = recv(r)?;
    for a in attrs_of(&h) {
        detach(&a);
    }
    Ok(Value::Null)
}

pub(super) fn attributes(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::Attributes, a, c.ret_used())?;
    let h = recv(r)?;
    Ok(Value::Library(
        "XmlAttributeCollection".into(),
        Rc::new(RefCell::new(LibraryValue::XmlAttrs(h))),
    ))
}

pub(super) fn owner_of(r: Option<&mut Value>) -> Result<Handle, Signal> {
    match r {
        Some(Value::Library(_, h)) => match &*h.borrow() {
            LibraryValue::XmlAttrs(o) => Ok(o.clone()),
            _ => unsupported("XmlAttributeCollection method on something else"),
        },
        _ => unsupported("XmlAttributeCollection method without a receiver"),
    }
}

pub(super) fn attrs_count(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    Ok(Value::Integer(attrs_of(&owner_of(r)?).len() as i32))
}

/// `Set(Name, Value)` adds the attribute or gives the one of that name the value, as `XmlElement.SetAttribute` does
/// (corpus:"LT XmT Attributes"/Collection_Set Collection_Set `set`, `reset`; corpus:"LT P104 AttrCollection"/P104_RemoveAll `set_after`).
pub(super) fn attrs_set(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    set_plain_attribute(&owner_of(r)?, arg_text(a, 0)?, arg_text(a, 1)?.into())
}

/// `Set(Name, NamespaceUri, Value)` adds an attribute in that namespace; the writer gives it a generated prefix
/// (corpus:"LT XmT Attributes"/Collection_Set Collection_Set `set_ns`, see `Writer::element`). Pinned only on an element with no
/// namespace in scope and no other attribute in a namespace; giving an existing one a new value is not pinned.
pub(super) fn attrs_set_ns(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let owner = owner_of(r)?;
    if let Some((name, value)) = empty_namespace_args(&owner, a)? {
        return set_plain_attribute(&owner, name, value.into());
    }
    add_namespaced_attribute(owner, a, false)
}

/// `Set(Name, '', Value)` and `SetAttribute(Name, '', Value)` are the two-argument forms: the attribute has no namespace and
/// replaces the one of that name in place (corpus:"LT WD Xml Empty Ns" WD_XmlAttrCollection_Set_EmptyNamespace,
/// WD_XmlElement_SetAttribute_EmptyNamespace; corpus branch al-runtime-rs-staging-1030c, al-runner issue 6303). Pinned for a
/// plain name on an element without a namespace; a qualified name or an element in a namespace stays refused.
pub(super) fn empty_namespace_args(owner: &Handle, a: &[Value]) -> Result<Option<(String, String)>, Signal> {
    let (name, ns) = (arg_text(a, 0)?, arg_text(a, 1)?);
    if !ns.is_empty() {
        return Ok(None);
    }
    let in_ns = with(owner, |d| matches!(d, XData::Element { ns, .. } if !ns.is_empty()));
    if name.contains(':') || in_ns {
        return unsupported(
            "XmlAttributeCollection.Set with an empty namespace URI and a qualified name or on an element in a namespace (not pinned)",
        );
    }
    Ok(Some((name, arg_text(a, 2)?)))
}

/// `XmlElement.SetAttribute(Name, NamespaceUri, Value)`: as `XmlAttributeCollection.Set` with a namespace
/// (corpus:"LT P104 AttrCollection"/Three, corpus:"LT P104 AttrCollection"/P104_Remove_Attribute `<e a="1" p1:c="3" xmlns:p1="urn:x" />`).
pub(super) fn set_attribute_ns(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    unassigned_element::check(&r, unassigned_element::Member::SetAttribute, a, c.ret_used())?;
    let owner = recv(r)?;
    if let Some((name, value)) = empty_namespace_args(&owner, a)? {
        return set_plain_attribute(&owner, name, value.into());
    }
    add_namespaced_attribute(owner, a, true)
}

/// `RemoveAll()` of the collection takes every attribute off its element and leaves the children
/// (corpus:"LT P104 AttrCollection"/P104_RemoveAll, P104_RemoveAll_KeepsChildren).
pub(super) fn attrs_remove_all(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    for a in attrs_of(&owner_of(r)?) {
        detach(&a);
    }
    Ok(Value::Null)
}

/// Whether `owner` or an ancestor has a namespace, or an ancestor has an attribute in one (a declaration is one).
fn namespace_in_scope(owner: &Handle) -> bool {
    let mut at = Some(owner.clone());
    let mut ancestor = false;
    while let Some(h) = at {
        if with(&h, |d| matches!(d, XData::Element { ns, .. } if !ns.is_empty()))
            || ancestor
                && attrs_of(&h)
                    .iter()
                    .any(|x| with(x, |d| matches!(d, XData::Attribute { ns, .. } if !ns.is_empty())))
        {
            return true;
        }
        ancestor = true;
        at = parent_of(&h);
    }
    false
}

/// `by_set_attribute`: called for `XmlElement.SetAttribute`, whose attribute keeps that origin (`set_by_set_attribute`).
pub(super) fn add_namespaced_attribute(owner: Handle, a: &mut [Value], by_set_attribute: bool) -> NResult {
    let (name, ns, value) = (arg_text(a, 0)?, arg_text(a, 1)?, arg_txt(a, 2)?);
    lone_halves::check_namespaced(&value, by_set_attribute && ns == "urn:x")?;
    check_name(&name)?;
    if ns.is_empty() {
        return unsupported("XmlAttributeCollection.Set with an empty namespace URI (not pinned)");
    }
    // The prefix is decided when the element is written (`Writer::element`), so an attribute is made the same way everywhere.
    let prefix = reserved_prefix(&ns);
    let measured = by_set_attribute && prefix.is_none();
    // The same name in the same namespace takes the new value in place (assumed `xml-made-up-prefix`, corpus PR 3069,
    // X18_Overwrite), for an attribute `SetAttribute` made.
    let existing = attrs_of(&owner).into_iter().find(|x| {
        with(
            x,
            |d| matches!(d, XData::Attribute { local, ns: n, .. } if *local == name && *n == ns),
        )
    });
    if let Some(x) = existing {
        if !measured || origin_of(&x) != Origin::SetAttribute {
            return unsupported("XmlElement.SetAttribute with a namespace for an attribute that exists (not pinned)");
        }
        assume(Assumption::XmlMadeUpPrefix);
        with(&x, |d| {
            if let XData::Attribute { value: v, .. } = d {
                lone_halves::replace(v, value);
            }
        });
        return Ok(Value::Null);
    }
    if namespace_in_scope(&owner) {
        // Corpus PR 3069 sets with `SetAttribute` (and `Create` with `Add`, which needs no check here).
        if !measured {
            return unsupported(
                "XmlAttributeCollection.Set with a namespace on an element with a namespace or a namespaced attribute in scope (the prefix it gets is not pinned)",
            );
        }
        assume(Assumption::XmlMadeUpPrefix);
    }
    if prefix.is_some() {
        assume(Assumption::XmlCreatedAttributePrefix);
        if ns == XMLNS_URI && !is_declarable(&name, &value) {
            if by_set_attribute {
                return Err(nav_argument());
            }
            // BC stops the test (corpus PR 2676, the comment on these calls in XmlAttributes.al).
            return unsupported("XmlAttributeCollection.Set of a declaration XML does not allow");
        }
    }
    let origin = match (prefix, by_set_attribute) {
        (Some(_), _) => Origin::Reserved,
        (None, true) => Origin::SetAttribute,
        (None, false) => Origin::Other,
    };
    let attr = new_node(XData::Attribute {
        prefix: prefix.unwrap_or_default().into(),
        local: name,
        ns,
        value,
    });
    set_origin(&attr, origin);
    insert(&owner, None, vec![attr])?;
    Ok(Value::Null)
}

/// The collection sizes the corpus calls `Get` out of range on: the count is the element's attributes with its namespace
/// declarations (`attrs_of`), whether the element was read or built.
/// - 0 and 2, parsed: corpus:"LT Xml List Get Bounds"/AttributeCollection_NoAttributes and AttributeCollection_TwoAttributes
///   (xml/XmlListGetBounds.al:261, :234);
/// - 2, built with SetAttribute, Add(XmlAttribute), SetAttribute(Name, Namespace, Value) and CreateNamespaceDeclaration:
///   corpus:"LT Xml List Get Receivers"/Attributes_Created_SetAttribute_Two, Attributes_Created_Add_Two,
///   Attributes_Created_Namespaced_Two and Attributes_Created_NamespaceDeclaration_Added
///   (xml/XmlListGetReceivers.al:479, :506, :533, :560);
/// - 2, 1, 2 and 3, parsed with namespace declarations:
///   corpus:"LT Xml List Get Receivers"/Attributes_Parsed_PrefixDeclaration_And_Attribute,
///   Attributes_Parsed_PrefixDeclaration_Only, Attributes_Parsed_DefaultAndPrefixDeclaration and
///   Attributes_Parsed_Declaration_PrefixedAttribute_Plain (xml/XmlListGetReceivers.al:587, :609, :629, :651).
const MEASURED_ATTR_COUNTS: [i32; 4] = [0, 1, 2, 3];

/// `XmlAttributeCollection.Get(Index, var Attribute)` out of range as a statement raises the index itself as the text, with the
/// code `IndexOutOfBounds`; the Boolean form returns false and leaves the variable. Pinned for the counts
/// [`MEASURED_ATTR_COUNTS`] and the indexes of [`is_measured_get_index`]. Every other count or index keeps its refusal.
pub(super) fn attrs_get_index(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let res = attrs_get_index_lookup(c, r, a);
    marked_on_miss(&res, &a[1]);
    res
}

fn attrs_get_index_lookup(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let owner = owner_of(r)?;
    let Value::Integer(i) = a[0] else {
        return unsupported("attribute index that is not an Integer");
    };
    let attrs = attrs_of(&owner);
    match usize::try_from(i - 1).ok().and_then(|i| attrs.get(i).cloned()) {
        Some(at) => {
            a[1] = tagged("XmlAttribute", at);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        None => {
            let count = i32::try_from(attrs.len()).unwrap_or(i32::MAX);
            if !(MEASURED_ATTR_COUNTS.contains(&count) && is_measured_get_index(count, i)) {
                return unsupported(
                    "XmlAttributeCollection.Get out of range of a collection the corpus does not measure, result unused",
                );
            }
            crate::native::raise(i.to_string(), "IndexOutOfBounds")
        }
    }
}

pub(super) fn attrs_get_name(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let res = attrs_get_name_lookup(c, r, a);
    marked_on_miss(&res, &a[1]);
    res
}

/// `Get(Name, var Attribute)` finds the attribute of that local name that is in no namespace; a default declaration read from
/// text is found as `xmlns` (corpus:"LT XmT Attributes"/Attribute_Xmlns_Handling `get_xmlns`). One in a namespace is not found
/// (corpus:"LT XmT Attributes"/Attribute_Prefixed_Read `get_local_only`, SetGet_Attribute_Namespace `get_no_ns`), however it was
/// made and wherever it stands: the open probe "XML Attribute Get By Name" (assumption `xml-attribute-get-by-name`). A name
/// `{namespace}local` is an expanded name (the same probe).
fn attrs_get_name_lookup(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let owner = owner_of(r)?;
    let name = arg_text(a, 0)?;
    let found = if let Some((uri, local)) = expanded_name(&name) {
        assume(Assumption::XmlAttributeGetByName);
        attrs_of(&owner).into_iter().find(|x| {
            with(
                x,
                |d| matches!(d, XData::Attribute { local: l, ns, .. } if l == local && attribute_namespace(l, ns) == uri),
            )
        })
    } else if may_be_ncname(&name) {
        let plain = attrs_of(&owner)
            .into_iter()
            .find(|x| has_local_name(x, &name) && !in_unprefixed_namespace(x));
        if skips_a_namespaced_one(&owner, &name, c.ret_used() && plain.is_none()) {
            assume(Assumption::XmlAttributeGetByName);
        }
        plain
    } else {
        // BC stops the test with an exception no TryFunction or asserterror catches (the head comment of the probe).
        return unsupported("XmlAttributeCollection.Get of a name that is no XML name");
    };
    match found {
        Some(at) => {
            a[1] = tagged("XmlAttribute", at);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // The statement raises XmlNodeNotFound naming the attribute
        // (corpus:"LT Y7 Xml Attr Get Missing"/Y7_AttrGet_EmptyNamespace_Statement `missing, two arguments`).
        None => Err(attr_not_found(&name)),
    }
}

/// The namespace and the local name of `{namespace}local`.
fn expanded_name(name: &str) -> Option<(&str, &str)> {
    let (uri, local) = name.strip_prefix('{')?.rsplit_once('}')?;
    (!uri.is_empty() && may_be_ncname(local)).then_some((uri, local))
}

/// Whether the ASCII characters of `name` allow an XML name. Of the others only the superscript two is refused, at which BC was
/// measured to stop the test. The rest keeps its answer: BC takes a combining mark, which [`is_ncname`] has not.
fn may_be_ncname(name: &str) -> bool {
    name.chars().next().is_some_and(|c| !c.is_ascii() || is_name_start(c))
        && name
            .chars()
            .all(|c| if c.is_ascii() { is_name_char(c) } else { c != '\u{b2}' })
}

/// An attribute without a prefix whose local name is `name`.
fn has_local_name(x: &Handle, name: &str) -> bool {
    with(
        x,
        |d| matches!(d, XData::Attribute { prefix, local, .. } if prefix.is_empty() && local == name),
    )
}

/// An attribute in a namespace that has no prefix of its own: made by a call, not read from text.
fn in_unprefixed_namespace(x: &Handle) -> bool {
    with(
        x,
        |d| matches!(d, XData::Attribute { prefix, local, ns, .. } if prefix.is_empty() && !attribute_namespace(local, ns).is_empty()),
    )
}

/// Whether Get by `name` passes over an attribute only the probe measures: one in a namespace that a call made, with a reserved
/// prefix ([`Origin::Reserved`]) or without one. Of the one [`set_by_set_attribute`] the pin `get_no_ns` has a miss with the
/// result used, which `pinned_form` tells.
fn skips_a_namespaced_one(owner: &Handle, name: &str, pinned_form: bool) -> bool {
    attrs_of(owner).iter().any(|x| {
        let reserved = origin_of(x) == Origin::Reserved
            && with(x, |d| matches!(d, XData::Attribute { local, .. } if local == name));
        let unprefixed = has_local_name(x, name) && in_unprefixed_namespace(x);
        reserved || (unprefixed && !(pinned_form && set_by_set_attribute(x)))
    })
}

/// A Get that found nothing leaves its XmlAttribute variable empty and marked, so a later SelectNodes on it is told
/// apart from one on a never-assigned variable (`attr_context.rs`).
fn marked_on_miss(res: &NResult, out: &Value) {
    if !matches!(res, Ok(Value::Boolean(true))) {
        emptied::mark_not_found(out, false);
    }
}

/// An attribute that `XmlElement.SetAttribute(Name, NamespaceUri, Value)` made with a namespace and that still has no prefix:
/// Get by its plain name does not find it, pinned by corpus:"LT XmT Attributes"/SetGet_Attribute_Namespace `get_no_ns`. One
/// made by another call, or in the xml or xmlns namespace, is in the open probe only.
fn set_by_set_attribute(h: &Handle) -> bool {
    match &*h.borrow() {
        LibraryValue::Xml(c) => {
            c.origin == Origin::SetAttribute
                && matches!(&c.data, XData::Attribute { prefix, ns, .. } if prefix.is_empty() && !ns.is_empty() && ns != XMLNS_URI)
        }
        _ => false,
    }
}

/// `The XML node with the name '<name>' could not be found.` (XmlNodeNotFound): `<name>` is the name for the two-argument
/// Get and `{<namespace>}<local name>` for the three-argument one (corpus:"LT Y7 Xml Attr Get Missing"/Y7_AttrGet_EmptyNamespace_Expression, corpus:"LT Y7 Xml Attr Get Missing"/Y7_AttrGet_EmptyNamespace_Statement).
pub(super) fn attr_not_found(name: &str) -> Signal {
    error(
        format!("The XML node with the name '{name}' could not be found."),
        "XmlNodeNotFound",
    )
}

/// `Get(LocalName, NamespaceUri, var Attr)` finds the attribute by its local name and namespace: a prefixed attribute read
/// from text (corpus:"LT XmT Attributes"/Attribute_Prefixed_Read#'get_p_a' `get_p_a`), one set with a namespace (corpus:"LT XmT Attributes"/SetGet_Attribute_Namespace#'get_ns' `get_ns`, corpus:"LT XmT Attributes"/QZ_Attribute_ValueAssignment), not one in another
/// namespace (corpus:"LT XmT Attributes"/SetGet_Attribute_Namespace#'get_wrong_ns' `get_wrong_ns`), and an unprefixed attribute is not in the default namespace (corpus:"LT XmT Attributes"/Attribute_Xmlns_Handling
/// `get_a_default_ns`). A default declaration read from text is in no namespace ([`attribute_namespace`]; for Get only the open
/// probe "XML Attribute Get By Name" has it). An empty namespace URI or a qualified name is not pinned.
pub(super) fn attrs_get_name_ns(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let res = attrs_get_name_ns_lookup(c, r, a);
    marked_on_miss(&res, &a[2]);
    res
}

fn attrs_get_name_ns_lookup(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let owner = owner_of(r)?;
    let (name, uri) = (arg_text(a, 0)?, arg_text(a, 1)?);
    let default_declaration = |x: &Handle| {
        with(
            x,
            |d| matches!(d, XData::Attribute { local, ns, .. } if attribute_namespace(local, ns) != ns),
        )
    };
    if name == "xmlns" && (uri.is_empty() || uri == XMLNS_URI) && attrs_of(&owner).iter().any(default_declaration) {
        assume(Assumption::XmlAttributeGetByName);
    }
    // An empty namespace URI finds the attribute of that name that has no namespace (corpus:"LT WD Xml Empty Ns"
    // WD_XmlAttrCollection_Set_EmptyNamespace `Get with empty namespace` Yes; corpus branch al-runtime-rs-staging-1030c). When
    // there is none (also when the name is only in a namespace) it answers No and leaves the variable as it was, and the statement
    // raises XmlNodeNotFound for `{}<name>` (corpus master, corpus PR 886: xml/xml/
    // corpus:"LT Y7 Xml Attr Get Missing"/Y7_AttrGet_EmptyNamespace_Expression).
    if uri.is_empty() && !name.contains(':') {
        let found = attrs_of(&owner).into_iter().find(|x| {
            with(
                x,
                |d| matches!(d, XData::Attribute { local, ns, prefix, .. } if *local == name && attribute_namespace(local, ns).is_empty() && prefix.is_empty()),
            )
        });
        let Some(at) = found else {
            if c.ret_used() {
                return Ok(Value::Boolean(false));
            }
            return Err(attr_not_found(&format!("{{}}{name}")));
        };
        a[2] = tagged("XmlAttribute", at);
        return Ok(Value::Boolean(true));
    }
    if uri.is_empty() || name.contains(':') {
        return unsupported("XmlAttributeCollection.Get with an empty namespace URI or a qualified name (not pinned)");
    }
    let found = attrs_of(&owner).into_iter().find(|x| {
        with(
            x,
            |d| matches!(d, XData::Attribute { local, ns, .. } if *local == name && attribute_namespace(local, ns) == uri),
        )
    });
    match found {
        Some(at) => {
            a[2] = tagged("XmlAttribute", at);
            Ok(Value::Boolean(true))
        }
        None if c.ret_used() => Ok(Value::Boolean(false)),
        // corpus:"LT Y7 Xml Attr Get Missing"/Y7_AttrGet_EmptyNamespace_Statement `missing, other ns`: `{urn:x}zz`.
        None => Err(attr_not_found(&format!("{{{uri}}}{name}"))),
    }
}

// ----- node lists
