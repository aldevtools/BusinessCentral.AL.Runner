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
    let empty_prefix_replaced = own_namespace.is_some() && utf8 && out.namespaces.iter().any(|(p, _)| p.is_empty());
    // Namespaces with named prefixes only, used by field elements only: the export declares them before the default
    // namespace; an import finds no root outside the port's namespace (corpus:"LT Y83 Namespace Tests"/Ns_UdnPrefix, Ns_UdnDnPrefixUtf8,
    // needs the corpus bump).
    let named_prefixes_on_fields = !out.namespaces.is_empty()
        && out.namespaces.iter().all(|(p, _)| !p.is_empty())
        && (0..out.nodes.len()).any(|i| out.property(i, "NamespacePrefix").is_some())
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
        && !out.namespaces.is_empty()
        && out.namespaces.iter().all(|(p, _)| !p.is_empty())
        && !(out.use_lax || out.inline_schema || out.xml_v11 || out.preserve_whitespace)
        && udn_attributes_pinned(out);
    let unpinned = if out.format != ir::XmlFormat::Xml {
        Some("a text format")
    } else if out.unused_prefixes.is_some() {
        // Namespaces that no element uses: the elements are in the port's namespace and the root declares the prefixes
        // before it (`declare_namespaces`; corpus PR 1663, xmlports/shapes-properties/XpUnusedNsPrefix.al
        // XUP_TwoUnused_Export :359, XUP_UdnNoDn_Export :444; assumption `xmlport-unused-namespace-prefix`).
        None
    } else if named_prefixes_on_fields {
        None
    } else if udn_root_prefix && out.direction == ir::XmlDirection::Import {
        Some("Namespaces on an import port")
    } else if udn_root_prefix {
        out.udn_root_prefix = true;
        None
    } else if !out.namespaces.is_empty() && !empty_prefix_replaced {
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
    } else if !empty_prefix_replaced && (0..out.nodes.len()).any(|i| out.property(i, "NamespacePrefix").is_some()) {
        Some("a NamespacePrefix")
    } else {
        None
    };
    match (unpinned, id) {
        (None, _) if own_namespace.is_some() => out.default_ns = own_namespace,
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
