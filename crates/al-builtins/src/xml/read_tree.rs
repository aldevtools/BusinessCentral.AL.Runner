//! The element tree of a document for XmlPort import (`xmlport.rs`).

use super::*;
use crate::xmlport::Elem;

/// A parsed element written `<x />`: no children, and not `<x></x>` (`end_tag`).
pub(super) fn closed_in_start_tag(h: &Handle) -> bool {
    with(
        h,
        |d| matches!(d, XData::Element { end_tag: EndTag::No, children, .. } if children.is_empty()),
    )
}

/// The element `h` with everything below it. `inherit`: an unprefixed element may inherit a default namespace.
fn element_tree(h: &Handle, inherit: bool) -> Result<Elem, String> {
    use crate::xmlport::Node;
    let (prefix, local, ns, attrs) = with(h, |d| match d {
        XData::Element {
            prefix,
            local,
            ns,
            attrs,
            ..
        } => (prefix.clone(), local.clone(), ns.clone(), attrs.clone()),
        _ => unreachable!("callers pass elements"),
    });
    // A prefixed element keeps its prefix in its name (`p:Name`); the port checks the prefix against its own
    // `Namespaces`. A default namespace is carried over on the element that declares it, as its `xmlns` attribute
    // (the port names or skips that element: corpus:"LT Y XmlPort Tests"/UseLax_Import_AcceptsUnknownElements); an element that
    // inherits one is refused, except for a read of a `Prefixed` port (`prefixed_root`): there the element's namespace is
    // `Elem::ns` and where a declaration stands is no input (al-vm xmlports/sequence.rs `accept_resolved`).
    let declares_default = attrs.iter().any(|a| {
        with(
            a,
            |d| matches!(d, XData::Attribute { prefix, local, .. } if prefix.is_empty() && local == "xmlns"),
        )
    });
    if prefix.is_empty() != ns.is_empty() && !(prefix.is_empty() && (declares_default || inherit)) {
        return Err("namespaces in an XmlPort document".into());
    }
    let mut out = Elem::new(&if prefix.is_empty() {
        local.clone()
    } else {
        format!("{prefix}:{local}")
    });
    out.ns = ns.clone();
    for a in attrs {
        let (p, l, n, v) = with(&a, |d| match d {
            XData::Attribute {
                prefix,
                local,
                ns,
                value,
            } => (prefix.clone(), local.clone(), ns.clone(), value.clone()),
            _ => unreachable!("attributes of an element"),
        });
        // `xmlns:p="uri"` is kept as an attribute of that name; any other prefixed attribute is not carried over.
        if p == "xmlns" {
            out.attrs.push((format!("xmlns:{l}"), v.into()));
            continue;
        }
        if p.is_empty() && l == "xmlns" {
            out.attrs.push((l, v.into()));
            continue;
        }
        // A prefixed attribute keeps its prefix in the name: the import refuses or reports it (al-vm xmlports/import_xml.rs).
        if !p.is_empty() {
            out.attrs.push((format!("{p}:{l}"), v.into()));
            continue;
        }
        if !n.is_empty() {
            return Err("namespace declarations in an XmlPort document".into());
        }
        out.attrs.push((l, v.into()));
    }
    for c in children_of(h) {
        enum K {
            Element,
            Text(String, bool),
            Skip,
        }
        match with(&c, |d| match d {
            XData::Element { .. } => K::Element,
            XData::Text(t) => K::Text(t.to_string(), false),
            XData::CData(t) => K::Text(t.to_string(), true),
            _ => K::Skip,
        }) {
            K::Element => out.children.push(Node::Elem(element_tree(&c, inherit)?)),
            K::Text(t, cdata) => {
                out.text_source = out.text_source.with(cdata);
                out.children.push(Node::Text(t));
            }
            K::Skip => {}
        }
    }
    out.self_closed = closed_in_start_tag(h);
    Ok(out)
}

/// The element tree of a document, for XmlPort import (`xmlport.rs`). A root in a namespace is
/// `RootInNamespace`, unless `prefixed_root` names its prefix and namespace. Every element carries the namespace it is in
/// (`Elem::ns`). For a read of a `Prefixed` port (`prefixed_root`) an unprefixed element may inherit a default namespace;
/// otherwise none may (main's answer).
pub(crate) fn read_tree(
    text: &str,
    prefixed_root: Option<(&str, &str)>,
) -> Result<crate::xmlport::Elem, crate::xmlport::ReadFailure> {
    use crate::xmlport::ReadFailure;
    let doc = match parse_document_detail(text, false, RawChars::Unmeasured) {
        Ok(Ok(d)) => d,
        Ok(Err(f)) => return Err(ReadFailure::Malformed(f.map(|f| f.message))),
        Err(Signal::Unsupported(why)) => return Err(ReadFailure::Unsupported(why.into_reason())),
        Err(other) => return Err(ReadFailure::Unsupported(other.describe())),
    };
    let root = children_of(&doc)
        .into_iter()
        .find(|c| with(c, |d| matches!(d, XData::Element { .. })))
        .ok_or_else(|| ReadFailure::Unsupported("a document without a root element".into()))?;
    // The import of a port without namespaces fails on a root element in a namespace (al-vm xmlports/import_xml.rs).
    let (prefix, local, ns) = with(&root, |d| match d {
        XData::Element { prefix, local, ns, .. } => (prefix.clone(), local.clone(), ns.clone()),
        _ => unreachable!("the root is an element"),
    });
    if !ns.is_empty() && prefixed_root != Some((prefix.as_str(), ns.as_str())) {
        return Err(ReadFailure::RootInNamespace { prefix, local, ns });
    }
    element_tree(&root, prefixed_root.is_some()).map_err(ReadFailure::Unsupported)
}

/// The tree of a document that stops being well-formed inside its root, read as `read_tree` reads one with `prefixed_root`:
/// the innermost open element carries the error (`Elem::broken`). `None` for every other document and for another root.
pub(crate) fn read_broken_tree(text: &str, prefix: &str, uri: &str) -> Option<crate::xmlport::BrokenTree> {
    let broken = parse_broken(text)?;
    let mut root = element_tree(&broken.root, true).ok()?;
    if root.ns != uri || root.name.split_once(':').map(|(p, _)| p) != Some(prefix) {
        return None;
    }
    let mut innermost = &mut root;
    for _ in 1..broken.open {
        innermost = match innermost.children.last_mut()? {
            crate::xmlport::Node::Elem(e) => e,
            crate::xmlport::Node::Text(_) => return None,
        };
    }
    innermost.broken = Some(broken.message.clone());
    Some(crate::xmlport::BrokenTree {
        root,
        open: broken.open,
        kind: broken.kind,
        message: broken.message,
    })
}

/// The document forms an import into a port whose `Namespaces` no element uses is measured for (corpus PR 2280
/// XpNestedNsImportTests.al XNS_B1_Import, XNS_B6_Import `declarations and default ns`, `default ns only`, `declarations only`,
/// `other default ns`, `no namespace`): an unprefixed root whose attributes are namespace declarations only, the port's prefixes
/// in the port's order (`decls`) or none of them plus a default namespace or none, and no element below it that is prefixed or
/// declares a namespace. A document that differs (reordered, partial, foreign or child declarations, a plain attribute on the
/// root, a prefixed element) is not measured.
fn measured_document(root: &Handle, decls: &[(String, String)]) -> bool {
    fn names(h: &Handle) -> (String, Vec<(String, String, String)>) {
        with(h, |d| match d {
            XData::Element { prefix, attrs, .. } => (
                prefix.clone(),
                attrs
                    .iter()
                    .filter_map(|a| {
                        with(a, |d| match d {
                            XData::Attribute {
                                prefix, local, value, ..
                            } => Some((prefix.clone(), local.clone(), value.to_string())),
                            _ => None,
                        })
                    })
                    .collect(),
            ),
            _ => unreachable!("callers pass elements"),
        })
    }
    fn plain_below(h: &Handle) -> bool {
        children_of(h)
            .into_iter()
            .filter(|c| with(c, |d| matches!(d, XData::Element { .. })))
            .all(|c| {
                let (prefix, attrs) = names(&c);
                prefix.is_empty()
                    && attrs
                        .iter()
                        .all(|(p, l, _)| p != "xmlns" && !(p.is_empty() && l == "xmlns"))
                    && plain_below(&c)
            })
    }
    let (prefix, attrs) = names(root);
    let declared: Vec<(String, String)> = attrs
        .iter()
        .filter(|(p, _, _)| p == "xmlns")
        .map(|(_, l, v)| (l.clone(), v.clone()))
        .collect();
    prefix.is_empty()
        && attrs
            .iter()
            .all(|(p, l, _)| p == "xmlns" || (p.is_empty() && l == "xmlns"))
        && (declared.is_empty() || declared == decls)
        && plain_below(root)
}

/// Whether the document `text` is one an import into a port whose `Namespaces` are `decls` and no element uses is measured for
/// (`measured_document`). A document that does not parse is left to the reader.
pub(crate) fn unused_prefix_document_measured(text: &str, decls: &[(String, String)]) -> bool {
    let Ok(Ok(doc)) = parse_document_detail(text, false, RawChars::Unmeasured) else {
        return true;
    };
    children_of(&doc)
        .into_iter()
        .find(|c| with(c, |d| matches!(d, XData::Element { .. })))
        .is_none_or(|root| measured_document(&root, decls))
}

/// The element tree of a document for an import into a port whose elements are all in namespace `want`
/// (`UseDefaultNamespace = true`, al-builtins xmlport.rs `parse_in_namespace`). Pinned shapes only
/// (corpus:"BD XmlPort Tests"/SqUseDefaultNamespace_NoDefaultNamespace): every element in `want`, by default or by a prefix; the root elsewhere; the
/// root's first child in no namespace. Anything else in another namespace, and any other namespace declaration, is refused.
///
/// `root_decls`: the prefixes of a port whose Namespaces no element uses (al-sema xmlports/measured_shapes.rs
/// `unused_prefixes`, assumption `xmlport-unused-namespace-prefix`, corpus PR 1663 XpUnusedNsPrefix.al XUP_Both_ExportImport
/// :486). Then only the documents of that cell are read: a root in `want` that declares exactly these prefixes, in this order,
/// with every element in `want` (the port's own export), and a root in no namespace without attributes (`RootElsewhere`).
/// Every other document is refused. Empty: the rule above.
pub(crate) fn read_tree_in(
    text: &str,
    want: &str,
    root_decls: &[(String, String)],
) -> Result<Result<crate::xmlport::InNamespace, Option<String>>, String> {
    use crate::xmlport::{InNamespace, Node};
    fn element(h: &Handle) -> (String, String) {
        with(h, |d| match d {
            XData::Element { local, ns, .. } => (local.clone(), ns.clone()),
            _ => unreachable!("callers pass elements"),
        })
    }
    fn elements(h: &Handle) -> Vec<Handle> {
        children_of(h)
            .into_iter()
            .filter(|c| with(c, |d| matches!(d, XData::Element { .. })))
            .collect()
    }
    use crate::xmlport::UNUSED_PREFIX_DOCUMENT_OTHER as UNUSED_PREFIXES_OTHER;
    fn convert(h: &Handle, want: &str, root_decls: &[(String, String)]) -> Result<Elem, String> {
        let (local, ns) = element(h);
        if ns != want {
            return Err("an XmlPort document with an element outside the port's namespace (not pinned)".into());
        }
        let attrs = with(h, |d| match d {
            XData::Element { attrs, .. } => attrs.clone(),
            _ => unreachable!("an element"),
        });
        let mut out = Elem::new(&local);
        for a in attrs {
            let (p, l, n, v) = with(&a, |d| match d {
                XData::Attribute {
                    prefix,
                    local,
                    ns,
                    value,
                } => (prefix.clone(), local.clone(), ns.clone(), value.clone()),
                _ => unreachable!("attributes of an element"),
            });
            let declaration = p == "xmlns" || (p.is_empty() && l == "xmlns");
            if declaration && v == want {
                continue;
            }
            if p == "xmlns" && root_decls.iter().any(|(q, u)| *q == l && *u == v) {
                continue;
            }
            if declaration || !p.is_empty() || !n.is_empty() {
                return Err(
                    "an XmlPort document with another namespace declaration or a prefixed attribute (not pinned)"
                        .into(),
                );
            }
            out.attrs.push((l, v.into()));
        }
        for c in children_of(h) {
            match with(&c, |d| match d {
                XData::Element { .. } => None,
                XData::Text(t) => Some(Some((t.to_string(), false))),
                XData::CData(t) => Some(Some((t.to_string(), true))),
                _ => Some(None),
            }) {
                None => out.children.push(Node::Elem(convert(&c, want, &[])?)),
                Some(Some((t, cdata))) => {
                    out.text_source = out.text_source.with(cdata);
                    out.children.push(Node::Text(t));
                }
                Some(None) => {}
            }
        }
        out.self_closed = closed_in_start_tag(h);
        Ok(out)
    }
    let doc = match parse_document_detail(text, false, RawChars::Unmeasured) {
        Ok(Ok(d)) => d,
        Ok(Err(f)) => return Ok(Err(f.map(|f| f.message))),
        Err(Signal::Unsupported(why)) => return Err(why.into_reason()),
        Err(other) => return Err(other.describe()),
    };
    let root = elements(&doc)
        .into_iter()
        .next()
        .ok_or("a document without a root element")?;
    let (local, ns) = element(&root);
    if !root_decls.is_empty() && !measured_document(&root, root_decls) {
        return Err(UNUSED_PREFIXES_OTHER.into());
    }
    if ns != want {
        return Ok(Ok(InNamespace::RootElsewhere(local)));
    }
    let prefixed = with(&root, |d| match d {
        XData::Element { attrs, .. } => attrs
            .iter()
            .filter_map(|a| {
                with(a, |d| match d {
                    XData::Attribute { prefix, local, ns, .. }
                        if !prefix.is_empty() && prefix != "xmlns" && ns == want =>
                    {
                        Some(local.clone())
                    }
                    _ => None,
                })
            })
            .next(),
        _ => None,
    });
    if let Some(attr) = prefixed {
        if !root_decls.is_empty() {
            return Err(UNUSED_PREFIXES_OTHER.into());
        }
        return Ok(Ok(InNamespace::RootAttributeInNamespace(attr)));
    }
    if let Some(first) = elements(&root).first() {
        let (child, child_ns) = element(first);
        if child_ns.is_empty() {
            if !root_decls.is_empty() {
                return Err(UNUSED_PREFIXES_OTHER.into());
            }
            return Ok(Ok(InNamespace::FirstChildInNone { root: local, child }));
        }
    }
    convert(&root, want, root_decls).map(|e| Ok(InNamespace::Tree(e)))
}
