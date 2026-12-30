//! The namespaces of an XmlPort: which namespace the port's elements are in (`UseDefaultNamespace`), BC's own namespace of a
//! port, the refusals of declared `Namespaces` that no element uses, and (`resolve`) the model of a port whose `Namespaces`
//! no element uses. Owner of every rule on `Namespaces`; `xmlports.rs` calls `bc_default_namespace` and `namespace_reasons`.

use super::Layout;
use al_ir as ir;

/// The attributes of a port with Namespaces and UseDefaultNamespace = true that BC's export is pinned for: a field attribute on a
/// table element without a prefix, with or without a NamespacePrefix of its own, and a text attribute on a text element with a
/// prefix, neither on the root. The attribute is written without a namespace and the namespaces stay as without it (corpus
/// corpus:"LT XDN Namespace Tests" XDN_AttrDefault_Export, XDN_AttrNoDefault_Export, XDN_AttrPrefixed_Export,
/// BC 27.5, 28.5 and 29.0). An attribute elsewhere (on the root, on an element of another kind or prefix) is not pinned.
pub(super) fn udn_attributes_pinned(out: &Layout) -> bool {
    (0..out.nodes.len()).all(|i| {
        let n = &out.nodes[i];
        if !matches!(n.kind, ir::XmlNodeKind::FieldAttr | ir::XmlNodeKind::TextAttr) {
            return true;
        }
        let Some(owner) = n.parent else { return false };
        let o = &out.nodes[owner];
        o.parent.is_some()
            && match (n.kind, o.kind) {
                (ir::XmlNodeKind::FieldAttr, ir::XmlNodeKind::Table) => {
                    out.property(owner, "NamespacePrefix").is_none()
                }
                (ir::XmlNodeKind::TextAttr, ir::XmlNodeKind::Text) => {
                    out.property(owner, "NamespacePrefix").is_some() && out.property(i, "NamespacePrefix").is_none()
                }
                _ => false,
            }
    })
}

/// BC's own namespace of xmlport `id`, used for every element with UseDefaultNamespace = true and no DefaultNamespace
/// (corpus:"BD XmlPort Tests"/SqUseDefaultNamespace_NoDefaultNamespace).
pub(super) fn bc_own_namespace(id: u32) -> String {
    format!("urn:microsoft-dynamics-nav/xmlports/x{id}")
}

/// `UseDefaultNamespace = true`: which namespace the port's elements are in (`out.default_ns`), or why that is not pinned.
pub(super) fn bc_default_namespace(out: &mut Layout, own_namespace: Option<String>, utf8: bool, id: Option<u32>) {
    // With DefaultNamespace and a Namespaces list that holds the empty prefix, the default namespace takes the place of the
    // uri of `""`, and prefixed elements are written with their prefixes (xmlports/shapes-properties/
    // corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_UseDefault, an UTF8 export).
    // A port whose Namespaces no element uses is read as the same port without them (`resolve`).
    let unused = out.unused_prefixes.is_some();
    let namespaces = if unused { Vec::new() } else { out.namespaces.clone() };
    let any_prefixed = (0..out.nodes.len()).any(|i| {
        out.property(i, "NamespacePrefix").is_some() && !(unused && out.nodes[i].kind == ir::XmlNodeKind::TextAttr)
    });
    let empty_prefix_replaced = own_namespace.is_some() && utf8 && namespaces.iter().any(|(p, _)| p.is_empty());
    // Namespaces with named prefixes only, used by field elements only: the export declares them before the default
    // namespace; an import finds no root outside the port's namespace (corpus:"LT Y83 Namespace Tests"/Ns_UdnPrefix, Ns_UdnDnPrefixUtf8,
    // needs the corpus bump).
    let named_prefixes_on_fields = !namespaces.is_empty()
        && namespaces.iter().all(|(p, _)| !p.is_empty())
        && any_prefixed
        && (0..out.nodes.len())
            .all(|i| out.property(i, "NamespacePrefix").is_none() || out.nodes[i].kind == ir::XmlNodeKind::Field);
    // Without DefaultNamespace, named prefixes only, and prefixes on any elements (no attributes): the export drops the root's
    // prefix and takes its uri as the default namespace, an element without a prefix declares the port's namespace where the
    // namespace in scope differs; every import fails (corpus
    // corpus:"LT XUD Namespace Tests" XUD_*_Export, XUD_*_Import, BC 27.5, 28.5 and 29.0). UseLax,
    // InlineSchema, V11, PreserveWhiteSpace and attributes with it are not pinned; the import is refused.
    // With DefaultNamespace the same, with the DefaultNamespace in place of the port's namespace (corpus PR 1158,
    // corpus:"LT XDN Namespace Tests" XDN_*_Export, XDN_*_Import, BC 27.5,
    // 28.5 and 29.0).
    let udn_root_prefix = !named_prefixes_on_fields
        && !namespaces.is_empty()
        && namespaces.iter().all(|(p, _)| !p.is_empty())
        && !(out.use_lax || out.inline_schema || out.xml_v11 || out.preserve_whitespace)
        && udn_attributes_pinned(out);
    let unpinned = if out.format != ir::XmlFormat::Xml {
        Some("a text format")
    } else if named_prefixes_on_fields {
        None
    } else if udn_root_prefix && out.direction == ir::XmlDirection::Import {
        Some("Namespaces on an import port")
    } else if udn_root_prefix {
        out.udn_root_prefix = true;
        None
    } else if !namespaces.is_empty() && !empty_prefix_replaced {
        Some("Namespaces")
    } else if own_namespace.is_some() && out.use_lax {
        // UseLax, InlineSchema and V11 are pinned with BC's own namespace of the port (no DefaultNamespace): corpus:"LT Y83 Namespace Tests":
        // Ns_UdnLax, Ns_UdnInline, Ns_UdnV11, needs the corpus bump.
        Some("UseLax")
    } else if own_namespace.is_some() && out.inline_schema {
        Some("InlineSchema")
    } else if own_namespace.is_some() && out.xml_v11 {
        Some("XmlVersionNo = V11")
    } else if out.preserve_whitespace && own_namespace.is_none() {
        // With DefaultNamespace on an UTF8 port it is pinned (above: export; corpus PR 896 corpus:"LT NP4 XmlPort Tests" Y9_XmlPort_Import_*: import).
        Some("PreserveWhiteSpace")
    } else if !empty_prefix_replaced && any_prefixed {
        Some("a NamespacePrefix")
    } else {
        None
    };
    match (unpinned, id) {
        (None, _) if own_namespace.is_some() => {
            out.default_ns = own_namespace;
            out.default_ns_declared = true;
        }
        (None, Some(id)) => out.default_ns = Some(bc_own_namespace(id)),
        (Some(what), _) => out.run_reasons.push(format!(
            "xmlport property usedefaultnamespace = true{}, with {what} (not pinned)",
            if own_namespace.is_some() {
                " with DefaultNamespace"
            } else {
                " without DefaultNamespace"
            }
        )),
        (None, None) => out
            .run_reasons
            .push("xmlport property usedefaultnamespace = true without an object id".into()),
    }
}

/// Pinned: one declared namespace that a field element of the port uses (corpus:"LT Y XmlPort Tests":
/// NodeProperties_Export_NamesPrefixesAutoCalc); beside a used one or the empty prefix `""`, also a namespace no element uses:
/// the root still declares it (corpus:"BD XmlPort Tests"/BdNamespaces_PrefixNoNodeUses `q`; xmlports/shapes-properties/
/// corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_Export `u`). Every namespace unused runs in the layouts `measured_shapes::unused_prefixes` names
/// (corpus PR 1663, an assumption) and is refused elsewhere; a prefix that is not declared is not pinned. A prefix on a
/// field attribute alone is pinned (corpus:"LT Y83 Namespace Tests"/Ns_PrefixAttrOnly, needs the corpus bump).
pub(super) fn namespace_reasons(layout: &Layout, nodes: &[ir::XmlNode], run_reasons: &mut Vec<String>) {
    let used: Vec<&str> = nodes.iter().filter_map(|n| n.ns_prefix.as_deref()).collect();
    let element_uses = |prefix: &str| {
        nodes.iter().any(|n| {
            matches!(
                n.kind,
                ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr | ir::XmlNodeKind::Text | ir::XmlNodeKind::Table
            ) && n.ns_prefix.as_deref() == Some(prefix)
        })
    };
    // A measured layout whose Namespaces no element uses (corpus PR 1663, assumption `xmlport-unused-namespace-prefix`).
    let any_used =
        layout.unused_prefixes.is_some() || layout.namespaces.iter().any(|(p, _)| p.is_empty() || element_uses(p));
    for (prefix, _) in &layout.namespaces {
        if !any_used && !element_uses(prefix) {
            run_reasons.push(format!(
                "xmlport namespace `{prefix}` that no field element uses (not pinned)"
            ));
        }
    }
    for u in used {
        if !layout.namespaces.iter().any(|(p, _)| p == u) {
            run_reasons.push(format!(
                "NamespacePrefix `{u}` is not a declared namespace (not pinned)"
            ));
        }
    }
}

/// What the model of a port whose `Namespaces` no element uses tells besides "serve it" (`resolve`).
#[derive(Clone, Debug, PartialEq)]
pub struct UnusedPrefixes {
    /// The prefix every element below the root is written with: the one whose uri equals the DefaultNamespace (corpus PR 2280
    /// XpNestedNsPrefixTests.al XNS_N6_Export, XNS_N9_Export). The root and the attributes are written without it.
    pub element_prefix: Option<String>,
}

/// How the uris of the declared prefixes relate to the namespaces of the elements.
enum Relation {
    /// No uri is shared, equals the DefaultNamespace or equals BC's own namespace of the port.
    Distinct,
    /// One or more prefixes with the uri of the DefaultNamespace; the one declared last (XNS_N6_Export, XNS_N9_Export one prefix;
    /// XNS_K1_Export, XNS_K1b_Export two; corpus PR 2522 XpNestedNsOwnPrefixTests.al XNS_W1_Export to XNS_W9_Export three
    /// and four, also with another uri between or after them: the elements take the last, whatever the order of the names).
    DefaultNamespace(String),
    /// One prefix with BC's own namespace of the port (XNS_N8_Export, XNS_N11_Export).
    Own,
    /// Two prefixes with one uri, no other relation (XNS_N7_Export).
    Pair,
}

/// The one relation the prefix uris are in, or `None` when there are more (K5 of corpus PR 2280: not served yet).
fn relation(ns: &[(String, String)], default_namespace: Option<&str>, own: &str) -> Option<Relation> {
    let sharing = |u: &str| ns.iter().filter(|(_, v)| v == u).count();
    let related: Vec<&(String, String)> = ns
        .iter()
        .filter(|(_, u)| Some(u.as_str()) == default_namespace || u == own || sharing(u) > 1)
        .collect();
    let Some((last, uri)) = related.last().copied() else {
        return Some(Relation::Distinct);
    };
    if related.iter().any(|(_, u)| u != uri) {
        return None;
    }
    match related.len() {
        _ if Some(uri.as_str()) == default_namespace => Some(Relation::DefaultNamespace(last.clone())),
        1 if uri == own => Some(Relation::Own),
        2 if Some(uri.as_str()) != default_namespace && uri != own => Some(Relation::Pair),
        _ => None,
    }
}

/// The prefix list is one the cells of corpus PR 2280 declare: one or more prefixes, each named (the empty prefix, `xml` and
/// `xmlns` are not measured), declared once, with a non-empty uri (an empty uri is not measured); no empty DefaultNamespace.
fn prefix_list_measured(layout: &Layout, default_namespace: Option<&str>) -> bool {
    let ns = &layout.namespaces;
    !ns.is_empty()
        && ns.iter().enumerate().all(|(i, (p, u))| {
            !p.is_empty() && p != "xml" && p != "xmlns" && !u.is_empty() && !ns[..i].iter().any(|(q, _)| q == p)
        })
        && default_namespace.is_none_or(|d| !d.is_empty())
}

/// No node names a declared prefix, except a text attribute that names the second of two (XNS_A4_Export, XpUnusedNsPrefix.al
/// XUP_TextAttr_Export :452): BC writes that attribute without a namespace.
fn no_node_uses_a_prefix(layout: &Layout) -> bool {
    (0..layout.nodes.len()).all(|i| {
        let Some(p) = layout.property(i, "NamespacePrefix") else {
            return true;
        };
        let p = crate::scan::unquote_xmlport(&p);
        layout.nodes[i].kind == ir::XmlNodeKind::TextAttr
            && matches!(&layout.namespaces[..], [_, (second, _)] if *second == p)
    })
}

/// The model of an Xml port whose `Namespaces` no element uses (corpus PR 2280 XpNestedNs*.al, assumption
/// `xmlport-unused-namespace-prefix`; the layouts of XpUnusedNsPrefix.al, corpus PR 1663, are cells of it).
/// BC reads and writes by (namespace uri, local name); a prefix is spelling. `Namespaces` is one step: the root start tag
/// declares one `xmlns:<prefix>` per entry in the order of the property, and the name matching of an import ignores them. The
/// port is therefore read as the same port without `Namespaces`, and main's rules decide the rest (`bc_default_namespace`,
/// `namespace_reasons`, triggers, tables, Encoding, MinOccurs, XmlName: a port main refuses without `Namespaces` stays refused).
/// The gate reads, each by equality: `Format = Xml`, a prefix list (`prefix_list_measured`), no node that uses a prefix
/// (`no_node_uses_a_prefix`) and the one relation of the prefix uris (`relation`): a prefix uri equal to the
/// DefaultNamespace, to BC's own namespace or to another prefix's is measured for an export with DefaultNamespace and
/// UseDefaultNamespace = true (and, for the DefaultNamespace, text elements only: XNS_N6_Export, XNS_N9_Export).
///
/// `default_namespace` is the DefaultNamespace as declared, `udn` is `UseDefaultNamespace = true`, `id` the object id.
pub(super) fn resolve(
    layout: &Layout,
    default_namespace: Option<&str>,
    udn: bool,
    id: Option<u32>,
) -> Option<UnusedPrefixes> {
    let relation = relation(&layout.namespaces, default_namespace, &bc_own_namespace(id?))?;
    let nested_export = udn && default_namespace.is_some() && layout.direction == ir::XmlDirection::Export;
    let element_prefix = match relation {
        Relation::Distinct => None,
        Relation::DefaultNamespace(prefix)
            if nested_export && layout.nodes.iter().all(|n| n.kind == ir::XmlNodeKind::Text) =>
        {
            Some(prefix)
        }
        Relation::Own | Relation::Pair if nested_export => None,
        _ => return None,
    };
    (layout.format == ir::XmlFormat::Xml
        && prefix_list_measured(layout, default_namespace)
        && no_node_uses_a_prefix(layout))
    .then_some(UnusedPrefixes { element_prefix })
}

/// The `NamespacePrefix` an element is written with: its own property, else for a text element below the root of a port
/// whose `Namespaces` no element uses, the prefix of the uri that equals the DefaultNamespace (`resolve`).
pub(super) fn element_ns_prefix(layout: &Layout, i: usize, kind: ir::XmlNodeKind) -> Option<String> {
    if layout.nodes[i].parent.is_none() && layout.empty_prefix.is_some_and(|e| e.unprefixed_root) {
        return None;
    }
    layout
        .property(i, "NamespacePrefix")
        .map(|v| crate::scan::unquote_xmlport(&v))
        .or_else(|| {
            layout
                .unused_prefixes
                .as_ref()
                .and_then(|u| u.element_prefix.clone())
                .filter(|_| layout.nodes[i].parent.is_some() && kind == ir::XmlNodeKind::Text)
        })
}

/// The port's assumptions (`ir::XmlPort::assumes`; al-vm reads it to know an unused-prefix port's import).
pub(super) fn port_assumes(layout: &Layout) -> Vec<al_builtins::assumptions::Assumption> {
    use al_builtins::assumptions::Assumption;
    let unused = layout
        .unused_prefixes
        .as_ref()
        .map(|_| Assumption::XmlportUnusedNamespacePrefix);
    let empty = layout.empty_prefix.map(|_| Assumption::XmlportEmptyNamespacePrefix);
    unused.into_iter().chain(empty).collect()
}
