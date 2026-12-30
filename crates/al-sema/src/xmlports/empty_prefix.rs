//! `NamespacePrefix = ''` on a node of an XmlPort. BC reads it as the omitted property (corpus PR 3084, assumption
//! `xmlport-empty-namespace-prefix`), so there is no second path: where `serve` finds the port in a measured shape, the property
//! lookup (`Layout::property`) answers nothing for such a node and main's rules decide the rest. Elsewhere the node keeps its
//! `''`, and the port gets main's answer.

use super::Layout;
use al_ir as ir;

/// The port is one whose `''` nodes are read as nodes without the property.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct EmptyPrefix {
    /// A `""` entry in `Namespaces` and a root with a named prefix: BC writes the root without the prefix, with the prefix's uri
    /// as the default namespace in place of the entry's (corpus PR 3084 LTY17XpNsTests
    /// XpNs_BlankPrefix_DefaultNamespaceSettings_WrittenAsWithoutProperty, cell "empty entry").
    pub unprefixed_root: bool,
}

/// Decides for the whole port, and rewrites the `""` entry of `Namespaces` for `unprefixed_root`. Runs before anything reads a
/// `NamespacePrefix`. `udn` is `UseDefaultNamespace = true`. Every condition is a fact of the cells of corpus PR 3084
/// (XpEmptyNsPrefixPorts.al):
/// - `Format = Xml`, `Encoding = UTF8`, no UseLax, InlineSchema, V11 or PreserveWhiteSpace; `Namespaces` with named entries
///   (not `xml` or `xmlns`, each once, with a uri) and at most one `""` entry.
/// - A node names a declared prefix. Without one, only an importing port is measured (cell "blank root and child").
/// - `Direction = Export` or `Import`; no cell has `Both`.
/// - An export: text, table and field elements; attributes of a table element below the root (69201), there without
///   DefaultNamespace, UseDefaultNamespace and a `""` entry.
/// - An import: text elements only, none of the three settings. A successful import of a
///   table or field element is not measured.
/// - With one of the three settings the root is a text element with a `NamespacePrefix`; `''` on it is measured with
///   DefaultNamespace and UseDefaultNamespace = true (69208) and with a `""` entry alone (69209).
pub(super) fn serve(layout: &mut Layout, default_namespace: Option<&str>, udn: bool, utf8: bool) {
    let prefixes: Vec<Option<String>> = (0..layout.nodes.len())
        .map(|i| {
            layout
                .property(i, "NamespacePrefix")
                .map(|v| crate::scan::unquote_xmlport(&v))
        })
        .collect();
    if !prefixes.iter().any(|p| p.as_deref() == Some("")) || !port_measured(layout, utf8) {
        return;
    }
    let ns = &layout.namespaces;
    let entry = ns.iter().any(|(p, _)| p.is_empty());
    let uri_of = |prefix: &str| {
        ns.iter()
            .find(|(p, _)| !p.is_empty() && p == prefix)
            .map(|(_, u)| u.clone())
    };
    let named_use = prefixes.iter().flatten().any(|p| uri_of(p).is_some());
    let importing = layout.direction == ir::XmlDirection::Import;
    let settings = entry || udn || default_namespace.is_some();
    let all_text = layout.nodes.iter().all(|n| n.kind == ir::XmlNodeKind::Text);
    let root_measured = || {
        let root = &layout.nodes[0];
        let Some(prefix) = &prefixes[0] else {
            return false;
        };
        root.kind == ir::XmlNodeKind::Text
            && (!prefix.is_empty()
                || (entry && !udn && default_namespace.is_none())
                || (!entry && udn && default_namespace.is_some()))
    };
    if layout.direction == ir::XmlDirection::Both
        || (importing && (!all_text || settings))
        || (!importing && !named_use)
        || (entry && (udn || default_namespace.is_some()))
        || default_namespace.is_some_and(str::is_empty)
        || (settings && !root_measured())
        || !(0..layout.nodes.len()).all(|i| node_measured(layout, i, prefixes[i].as_deref(), settings))
    {
        return;
    }
    let root_uri = prefixes[0].as_deref().and_then(uri_of).filter(|_| entry);
    let unprefixed_root = root_uri.is_some();
    if let Some(uri) = root_uri {
        for (_, u) in layout.namespaces.iter_mut().filter(|(p, _)| p.is_empty()) {
            u.clone_from(&uri);
        }
    }
    layout.empty_prefix = Some(EmptyPrefix { unprefixed_root });
}

fn port_measured(layout: &Layout, utf8: bool) -> bool {
    let ns = &layout.namespaces;
    layout.format == ir::XmlFormat::Xml
        && utf8
        && !(layout.use_lax || layout.inline_schema || layout.xml_v11 || layout.preserve_whitespace)
        && !layout.nodes.is_empty()
        && ns
            .iter()
            .enumerate()
            .all(|(i, (p, u))| p != "xml" && p != "xmlns" && !u.is_empty() && !ns[..i].iter().any(|(q, _)| q == p))
}

/// Node `i` with its `NamespacePrefix` (`prefix`) is one a cell has: an attribute belongs to a table element below the root of a
/// port without `settings`; a `''` text or table element is the root or a child of a text element.
fn node_measured(layout: &Layout, i: usize, prefix: Option<&str>, settings: bool) -> bool {
    let kind = layout.nodes[i].kind;
    let parent = layout.nodes[i].parent.map(|p| &layout.nodes[p]);
    match kind {
        ir::XmlNodeKind::FieldAttr | ir::XmlNodeKind::TextAttr => {
            !settings && parent.is_some_and(|p| p.kind == ir::XmlNodeKind::Table && p.parent.is_some())
        }
        ir::XmlNodeKind::Text | ir::XmlNodeKind::Table => {
            prefix != Some("") || parent.is_none_or(|p| p.kind == ir::XmlNodeKind::Text)
        }
        _ => true,
    }
}
