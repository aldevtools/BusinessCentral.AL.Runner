//! Which XmlPorts take BC's measured namespace rule (assumption `xmlport-empty-namespace-prefix`; al-vm
//! `xmlports/namespace_rule.rs` owns the rule itself, one for the export and one for the import). In such a port
//! `NamespacePrefix = ''` is the omitted property (`Layout::property`).
//!
//! `measured` is the axes of the cells; a port outside them keeps main's result. `differs` is where main's rules, written for
//! single layouts, answer something else; a port in neither stays with them and needs no assumption.

use super::Layout;
use al_ir as ir;

/// The namespace settings of a port.
#[derive(Clone, Copy)]
pub(super) struct Settings<'a> {
    pub default_namespace: Option<&'a str>,
    /// `UseDefaultNamespace = true`.
    pub used: bool,
    pub utf8: bool,
    pub id: Option<u32>,
}

/// Sets `Layout::namespace_rule` for a measured port that main's rules answer differently, and tells whether it did. Runs before
/// anything reads a `NamespacePrefix`.
pub(super) fn serve(layout: &mut Layout, settings: Settings) -> bool {
    layout.namespace_rule = measured(layout, settings) && differs(layout, settings);
    if layout.namespace_rule && settings.used {
        layout.default_ns = settings
            .default_namespace
            .map(str::to_string)
            .or_else(|| settings.id.map(super::namespaces::bc_own_namespace));
        layout.default_ns_declared = settings.default_namespace.is_some();
    } else if !layout.namespace_rule && writes_a_blank_name(layout) {
        layout.run_reasons.push(
            "xmlport property namespaceprefix = '' with an empty prefix in Namespaces, in this port (not pinned)"
                .into(),
        );
    }
    layout.namespace_rule
}

fn prefix_of(layout: &Layout, i: usize) -> Option<String> {
    layout
        .property(i, "NamespacePrefix")
        .map(|v| crate::scan::unquote_xmlport(&v))
}

fn names_a_prefix(layout: &Layout, i: usize) -> bool {
    prefix_of(layout, i).is_some_and(|p| !p.is_empty())
}

/// Any number of named prefixes (the cells have none to five) and at most one `""` entry, each declared once, every uri set;
/// every prefix a node names is declared. Equal uris, a uri equal to the default namespace, the order of the entries, and which node names which prefix are
/// axes with all their values in the cells. An optional node (`MinOccurs = Zero`) is in no cell.
fn measured(layout: &Layout, settings: Settings) -> bool {
    let ns = &layout.namespaces;
    let once = ns
        .iter()
        .enumerate()
        .all(|(i, (p, _))| ns[..i].iter().all(|(q, _)| q != p));
    layout.format == ir::XmlFormat::Xml
        && settings.utf8
        && !(layout.use_lax || layout.inline_schema || layout.xml_v11 || layout.preserve_whitespace)
        && settings.default_namespace.is_none_or(|d| !d.is_empty())
        && (!settings.used || settings.default_namespace.is_some() || settings.id.is_some())
        && once
        && ns.iter().all(|(p, u)| !u.is_empty() && p != "xml" && p != "xmlns")
        && layout.nodes.iter().enumerate().all(|(i, n)| {
            matches!(
                n.kind,
                ir::XmlNodeKind::Text
                    | ir::XmlNodeKind::Table
                    | ir::XmlNodeKind::Field
                    | ir::XmlNodeKind::TextAttr
                    | ir::XmlNodeKind::FieldAttr
            ) && layout
                .property(i, "MinOccurs")
                .is_none_or(|v| v.trim().eq_ignore_ascii_case("once"))
                && prefix_of(layout, i).is_none_or(|p| p.is_empty() || ns.iter().any(|(q, _)| *q == p))
        })
}

/// A node has `NamespacePrefix = ''`; or the port has a `""` entry and names a prefix on its root; or a used default namespace
/// meets a node that names a prefix while two uris of the port are equal (BC writes the last entry of the uri, main the named
/// one).
fn differs(layout: &Layout, settings: Settings) -> bool {
    let nodes = 0..layout.nodes.len();
    let blank = nodes.clone().any(|i| prefix_of(layout, i).as_deref() == Some(""));
    let entry = layout.namespaces.iter().any(|(p, _)| p.is_empty());
    let shared = {
        let own = settings.id.map(super::namespaces::bc_own_namespace);
        let default = settings.default_namespace.map(str::to_string).or(own);
        let named = layout.namespaces.iter().filter(|(p, _)| !p.is_empty());
        let uris: Vec<&String> = named.map(|(_, u)| u).chain(default.as_ref()).collect();
        uris.iter().enumerate().any(|(i, u)| uris[..i].contains(u))
    };
    blank
        || (entry && !layout.nodes.is_empty() && names_a_prefix(layout, 0))
        || (settings.used && shared && nodes.clone().any(|i| names_a_prefix(layout, i)))
}

/// Main writes a `''` element as `<:Name>`: refused with a `""` entry in an export.
fn writes_a_blank_name(layout: &Layout) -> bool {
    layout.format == ir::XmlFormat::Xml
        && layout.direction != ir::XmlDirection::Import
        && layout.namespaces.iter().any(|(p, _)| p.is_empty())
        && (0..layout.nodes.len()).any(|i| {
            !matches!(
                layout.nodes[i].kind,
                ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr
            ) && prefix_of(layout, i).as_deref() == Some("")
        })
}
