//! The element tree of a document for XmlPort import (`xmlport.rs`).

use super::*;

/// A parsed element written `<x />`: no children, and not `<x></x>` (`open`).
pub(super) fn closed_in_start_tag(h: &Handle) -> bool {
    with(
        h,
        |d| matches!(d, XData::Element { open: false, children, .. } if children.is_empty()),
    )
}

/// The element tree of a document, for XmlPort import (`xmlport.rs`). A root in a namespace is
/// `RootInNamespace`, unless `prefixed_root` names its prefix and namespace. For a read of a `Prefixed` port (`prefixed_root`)
/// an unprefixed element may inherit a default namespace, and carries it as its `xmlns`; otherwise none may (main's answer).
pub(crate) fn read_tree(
    text: &str,
    prefixed_root: Option<(&str, &str)>,
) -> Result<crate::xmlport::Elem, crate::xmlport::ReadFailure> {
    use crate::xmlport::{Elem, Node, ReadFailure};
    fn convert(h: &Handle, inherit: bool) -> Result<Elem, String> {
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
        // `Namespaces`. A default namespace is carried over only on the element that declares it, as its `xmlns` attribute
        // (the port names or skips that element: corpus:"LT Y XmlPort Tests"/UseLax_Import_AcceptsUnknownElements); an element that
        // inherits one is not: refused, except for a read of a `Prefixed` port (`prefixed_root`), which keeps the namespace
        // an element inherits (al-vm xmlports/default_ns.rs `default_ns_measured` lets only the measured shapes through,
        // and `walk_tree` returns main's answer for the rest).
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
        // An unprefixed element in a namespace it inherits carries it as its `xmlns` attribute, as one that declares it does: the
        // element is named by its resolved namespace, not by where the declaration stands (`walk_tree`).
        if prefix.is_empty() && !ns.is_empty() && !declares_default {
            out.attrs.push(("xmlns".into(), ns.clone()));
        }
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
                out.attrs.push((format!("xmlns:{l}"), v));
                continue;
            }
            if p.is_empty() && l == "xmlns" {
                out.attrs.push((l, v));
                continue;
            }
            // A prefixed attribute keeps its prefix in the name: the import refuses or reports it (al-vm xmlports/import_xml.rs).
            if !p.is_empty() {
                out.attrs.push((format!("{p}:{l}"), v));
                continue;
            }
            if !n.is_empty() {
                return Err("namespace declarations in an XmlPort document".into());
            }
            out.attrs.push((l, v));
        }
        for c in children_of(h) {
            enum K {
                Element,
                Text(String, bool),
                Skip,
            }
            match with(&c, |d| match d {
                XData::Element { .. } => K::Element,
                XData::Text(t) => K::Text(t.clone(), false),
                XData::CData(t) => K::Text(t.clone(), true),
                _ => K::Skip,
            }) {
                K::Element => out.children.push(Node::Elem(convert(&c, inherit)?)),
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
    let doc = match parse_document_detail(text, false, false) {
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
    convert(&root, prefixed_root.is_some()).map_err(ReadFailure::Unsupported)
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
    use crate::xmlport::{Elem, InNamespace, Node};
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
    const UNUSED_PREFIXES_OTHER: &str =
        "an XmlPort document other than the measured ones, for a port whose Namespaces no element uses (not pinned)";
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
            out.attrs.push((l, v));
        }
        for c in children_of(h) {
            match with(&c, |d| match d {
                XData::Element { .. } => None,
                XData::Text(t) => Some(Some((t.clone(), false))),
                XData::CData(t) => Some(Some((t.clone(), true))),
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
    let doc = match parse_document_detail(text, false, false) {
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
    let root_attrs = with(&root, |d| match d {
        XData::Element { attrs, .. } => attrs.clone(),
        _ => unreachable!("the root is an element"),
    });
    if !root_decls.is_empty() {
        let declared: Vec<(String, String)> = root_attrs
            .iter()
            .filter_map(|a| {
                with(a, |d| match d {
                    XData::Attribute {
                        prefix, local, value, ..
                    } if prefix == "xmlns" => Some((local.clone(), value.clone())),
                    _ => None,
                })
            })
            .collect();
        let measured = if ns == want {
            declared == root_decls
        } else {
            ns.is_empty() && root_attrs.is_empty()
        };
        if !measured {
            return Err(UNUSED_PREFIXES_OTHER.into());
        }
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
