//! `NamespacePrefix = ''` on a node of an XmlPort. BC reads it as the omitted property (assumption
//! `xmlport-empty-namespace-prefix`), so there is no second path: where `serve` finds the port in a measured shape, the property
//! lookup (`Layout::property`) answers nothing for such a node and main's rules decide the rest. Elsewhere the node keeps its
//! `''`, and the port gets main's answer; an export that would then write an element name without a prefix before its colon is
//! refused.
//!
//! The module also owns the root of an export with a `""` entry in `Namespaces` and a named prefix on the root: BC writes it
//! without the prefix, whether the port has a `''` node or not.
//!
//! The XpBlankNs*.al files cited below are the ones of corpus PR 3111; XpEmptyNsPrefixPorts.al is corpus PR 3084.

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

impl Settings<'_> {
    fn none(&self) -> bool {
        !self.entry && !self.udn && self.default_namespace.is_none()
    }
}

/// Decides for the whole port. Runs before anything reads a `NamespacePrefix`. `udn` is `UseDefaultNamespace = true`.
///
/// For an export with a `""` entry and a named prefix on its root it also sets how the root is written:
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
    let exporting = layout.direction != ir::XmlDirection::Import;
    let named_root_uri = prefix_of(layout, 0).and_then(|prefix| {
        let named = layout.namespaces.iter().find(|(p, _)| !p.is_empty() && *p == prefix);
        named
            .map(|(_, uri)| uri.clone())
            .filter(|_| settings.entry && exporting)
    });
    if !(utf8
        && port_measured(layout)
        && uris_measured(layout, settings)
        && direction_measured(layout, settings)
        && naming_measured(layout, settings, named_root_uri.is_some()))
    {
        // Main writes a `''` element as `<:Name>`, and a `''` attribute as an attribute without the property.
        let blank_element =
            (0..layout.nodes.len()).any(|i| !is_attribute(layout, i) && prefix_of(layout, i).as_deref() == Some(""));
        if blank_element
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

fn is_attribute(layout: &Layout, i: usize) -> bool {
    matches!(
        layout.nodes[i].kind,
        ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr
    )
}

fn port_measured(layout: &Layout) -> bool {
    layout.format == ir::XmlFormat::Xml
        && !(layout.use_lax || layout.inline_schema || layout.xml_v11 || layout.preserve_whitespace)
}

/// Which nodes may name a declared prefix:
/// - a root that names one is a text element; a table element with a `""` entry or DefaultNamespace in use
///   (XpBlankNsCountPorts.al 69337, 69352);
/// - under a root that is written without its prefix, the other nodes that name one are elements (69320 to 69336, 69346 to 69351),
///   and with DefaultNamespace in use none of these has an attribute;
/// - in an import with a namespace setting no node names one (XpBlankNsImportPorts.al 69280 to 69285).
fn naming_measured(layout: &Layout, settings: Settings, rewritten_root: bool) -> bool {
    let named = |i: usize| prefix_of(layout, i).is_some_and(|p| !p.is_empty());
    let used = settings.udn && settings.default_namespace.is_some();
    let root_kind = match layout.nodes[0].kind {
        ir::XmlNodeKind::Text => true,
        ir::XmlNodeKind::Table => settings.entry || used,
        _ => false,
    };
    let below = || 1..layout.nodes.len();
    let attributes_measured = below().filter(|i| is_attribute(layout, *i)).all(|i| {
        let owner_named = layout.nodes[i].parent.is_some_and(|p| p != 0 && named(p));
        !named(i) && !(settings.udn && owner_named)
    });
    (!named(0) || root_kind)
        && (!rewritten_root || attributes_measured)
        && (layout.direction != ir::XmlDirection::Import || settings.none() || !(0..layout.nodes.len()).any(named))
}

/// `Namespaces` names one or more prefixes, each once, none of them `xml` or `xmlns`, and every uri of the port is set. The uris,
/// DefaultNamespace included, differ, except in an export of text elements without DefaultNamespace and UseDefaultNamespace, with a
/// `""` entry (XpBlankNsCountPorts.al 69324 to 69335) or a root that names no prefix (69341). DefaultNamespace in use with two
/// prefixes on one uri is another rule in BC (69344: an element that names the first is written with the second).
///
/// A port without `Namespaces` is measured for an import of text elements without settings (XpBlankNsPrefixPorts.al 69292, 69293).
fn uris_measured(layout: &Layout, settings: Settings) -> bool {
    fn differ(items: &[&str]) -> bool {
        items.iter().enumerate().all(|(i, item)| !items[..i].contains(item))
    }
    let prefixes: Vec<&str> = layout.namespaces.iter().map(|(p, _)| p.as_str()).collect();
    let uris: Vec<&str> = layout
        .namespaces
        .iter()
        .map(|(_, u)| u.as_str())
        .chain(settings.default_namespace)
        .collect();
    let all_text = layout.nodes.iter().all(|n| n.kind == ir::XmlNodeKind::Text);
    if prefixes.is_empty() {
        return layout.direction == ir::XmlDirection::Import && settings.none() && all_text;
    }
    let shared_measured = layout.direction == ir::XmlDirection::Export
        && !settings.udn
        && settings.default_namespace.is_none()
        && all_text
        && (settings.entry || prefix_of(layout, 0).is_none_or(|p| p.is_empty()));
    prefixes.iter().any(|p| !p.is_empty())
        && (differ(&uris) || shared_measured)
        && differ(&prefixes)
        && !prefixes.iter().any(|p| matches!(*p, "xml" | "xmlns"))
        && !uris.iter().any(|u| u.is_empty())
}

/// The settings the cells have per `Direction`: an export with every combination; `Both` and an import with none, or with one of:
/// - UseDefaultNamespace = true, with or without DefaultNamespace, no attribute, and no node that names a prefix
///   (XpBlankNsBodyPorts.al 69360 to 69369);
/// - a `""` entry and text elements: an import, or `Both` with a root that names a prefix (69372; al-vm refuses its import).
fn direction_measured(layout: &Layout, settings: Settings) -> bool {
    let named = |i: usize| prefix_of(layout, i).is_some_and(|p| !p.is_empty());
    if layout.direction == ir::XmlDirection::Export || settings.none() {
        return true;
    }
    match (settings.entry, settings.default_namespace, settings.udn) {
        (false, _, true) => (0..layout.nodes.len()).all(|i| {
            let kind = layout.nodes[i].kind;
            !named(i)
                && matches!(
                    kind,
                    ir::XmlNodeKind::Text | ir::XmlNodeKind::Table | ir::XmlNodeKind::Field
                )
        }),
        (true, None, false) => {
            layout.nodes.iter().all(|n| n.kind == ir::XmlNodeKind::Text)
                && (layout.direction == ir::XmlDirection::Import || named(0))
        }
        _ => false,
    }
}
