//! `NamespacePrefix = ''` on a node of an XmlPort. BC reads it as the omitted property (assumption
//! `xmlport-empty-namespace-prefix`), so there is no second path: where `serve` finds the port in a measured shape, the property
//! lookup (`Layout::property`) answers nothing for such a node and main's rules decide the rest. Elsewhere the node keeps its
//! `''`, and the port gets main's answer; an export that would then write an element name without a prefix before its colon is
//! refused.
//!
//! The module also owns the root of an export with a `""` entry in `Namespaces` and a named prefix on the root: BC writes it
//! without the prefix, whether the port has a `''` node or not.

use super::Layout;
use al_ir as ir;

/// The port is one whose `''` nodes are read as nodes without the property.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct EmptyPrefix {
    /// A `""` entry in `Namespaces`, a root with a named prefix, and no DefaultNamespace in use: BC writes the root without the
    /// prefix, with the prefix's uri as the default namespace in place of the entry's (corpus PR 3084 LTY17XpNsTests
    /// XpNs_BlankPrefix_DefaultNamespaceSettings_WrittenAsWithoutProperty, cell "empty entry").
    pub unprefixed_root: bool,
}

/// The namespace settings of a port, one flag per property.
#[derive(Clone, Copy)]
struct Settings<'a> {
    /// `Namespaces` has a `""` entry.
    entry: bool,
    default_namespace: Option<&'a str>,
    /// `UseDefaultNamespace = true`.
    udn: bool,
}

/// Decides for the whole port. Runs before anything reads a `NamespacePrefix`. `udn` is `UseDefaultNamespace = true`.
///
/// For an export with a `""` entry and a named prefix on its text root it also sets how the root is written:
/// - DefaultNamespace not in use: the `""` entry gets the root's uri (`EmptyPrefix::unprefixed_root`).
/// - DefaultNamespace in use: the root is written as in a port without the entry (`Layout::udn_root_prefix`).
/// - UseDefaultNamespace without DefaultNamespace: `namespaces::bc_default_namespace` refuses the port.
pub(super) fn serve(layout: &mut Layout, default_namespace: Option<&str>, udn: bool, utf8: bool) {
    if layout.nodes.is_empty() {
        return;
    }
    let blank = (0..layout.nodes.len()).any(|i| prefix_of(layout, i).as_deref() == Some(""));
    let settings = Settings {
        entry: layout.namespaces.iter().any(|(p, _)| p.is_empty()),
        default_namespace,
        udn,
    };
    let exporting = layout.direction == ir::XmlDirection::Export;
    let named_root_uri = prefix_of(layout, 0).and_then(|prefix| {
        let named = layout.namespaces.iter().find(|(p, _)| !p.is_empty() && *p == prefix);
        named.map(|(_, uri)| uri.clone()).filter(|_| settings.entry && exporting)
    });
    if !(utf8 && port_measured(layout) && uris_measured(layout, settings) && direction_measured(layout, settings))
        || (named_root_uri.is_some() && layout.nodes[0].kind != ir::XmlNodeKind::Text)
    {
        if blank
            && settings.entry
            && layout.format == ir::XmlFormat::Xml
            && layout.direction != ir::XmlDirection::Import
        {
            layout.run_reasons.push(
                "xmlport property namespaceprefix = '' with an empty prefix in Namespaces, in this port (not pinned)"
                    .into(),
            );
        }
        return;
    }
    if !blank && named_root_uri.is_none() {
        return;
    }
    let mut unprefixed_root = false;
    if let Some(uri) = named_root_uri {
        if !udn {
            unprefixed_root = true;
            for (_, u) in layout.namespaces.iter_mut().filter(|(p, _)| p.is_empty()) {
                u.clone_from(&uri);
            }
        } else if default_namespace.is_some() {
            layout.udn_root_prefix = true;
        }
    }
    layout.empty_prefix = Some(EmptyPrefix { unprefixed_root });
}

fn prefix_of(layout: &Layout, i: usize) -> Option<String> {
    layout
        .property(i, "NamespacePrefix")
        .map(|v| crate::scan::unquote_xmlport(&v))
}

fn port_measured(layout: &Layout) -> bool {
    layout.format == ir::XmlFormat::Xml
        && !(layout.use_lax || layout.inline_schema || layout.xml_v11 || layout.preserve_whitespace)
}

/// `Namespaces` is one named entry and at most one `""` entry, and all uris of the port, DefaultNamespace included, are set and
/// differ from each other.
fn uris_measured(layout: &Layout, settings: Settings) -> bool {
    let ns = &layout.namespaces;
    let named: Vec<&str> = ns.iter().map(|(p, _)| p.as_str()).filter(|p| !p.is_empty()).collect();
    let uris: Vec<&str> = ns
        .iter()
        .map(|(_, u)| u.as_str())
        .chain(settings.default_namespace)
        .collect();
    named.len() == 1
        && !matches!(named[0], "xml" | "xmlns")
        && ns.len() - named.len() <= 1
        && uris
            .iter()
            .enumerate()
            .all(|(i, u)| !u.is_empty() && !uris[..i].contains(u))
}

/// The settings the cells have per `Direction`: an export with every combination; `Both` with none; an import with none, or with
/// text elements only and one of the three: DefaultNamespace in use, UseDefaultNamespace alone, a `""` entry alone.
fn direction_measured(layout: &Layout, settings: Settings) -> bool {
    let none = !settings.entry && !settings.udn && settings.default_namespace.is_none();
    match layout.direction {
        ir::XmlDirection::Export => true,
        ir::XmlDirection::Both => none,
        ir::XmlDirection::Import => {
            let one = matches!(
                (settings.entry, settings.default_namespace, settings.udn),
                (false, _, true) | (true, None, false)
            );
            none || (one && layout.nodes.iter().all(|n| n.kind == ir::XmlNodeKind::Text))
        }
    }
}
