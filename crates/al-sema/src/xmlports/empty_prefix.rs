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

/// Which nodes may name a declared prefix:
/// - a root that names one is a text element;
/// - with an empty-prefix entry and a root that names a prefix (the root is rewritten), another node that names one is a text
///   element, and with DefaultNamespace or UseDefaultNamespace no other node names one;
/// - in an import with a namespace setting no node names one (XpBlankNsImportPorts.al 69280 to 69285).
fn naming_measured(layout: &Layout, settings: Settings, rewritten_root: bool) -> bool {
    let named = |i: usize| prefix_of(layout, i).is_some_and(|p| !p.is_empty());
    let text = |i: usize| layout.nodes[i].kind == ir::XmlNodeKind::Text;
    let below = || (1..layout.nodes.len()).filter(|i| named(*i));
    let defaulted = settings.udn || settings.default_namespace.is_some();
    (!named(0) || text(0))
        && (!rewritten_root || below().all(|i| !defaulted && text(i)))
        && (layout.direction != ir::XmlDirection::Import || settings.none() || !(0..layout.nodes.len()).any(named))
}

/// `Namespaces` has each prefix once, none of them `xml` or `xmlns`, and every uri of the port is set. The uris, DefaultNamespace
/// included, differ and one prefix is named, except in:
/// - an export of text elements with a `""` entry alone: several named prefixes, also with one uri, under a root that names one
///   (XpBlankNsPrefixPorts.al 69286 to 69289); or one prefix with the uri of the `""` entry (69290, 69291);
/// - an import of text elements into a port without `Namespaces` and settings (69292, 69293).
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
    let named = prefixes.iter().filter(|p| !p.is_empty()).count();
    let entry_alone = settings.entry && !settings.udn && settings.default_namespace.is_none();
    let all_text = layout.nodes.iter().all(|n| n.kind == ir::XmlNodeKind::Text);
    let root_names_one = prefix_of(layout, 0).is_some_and(|p| !p.is_empty() && prefixes.contains(&p.as_str()));
    let entry_uri = layout.namespaces.iter().find(|(p, _)| p.is_empty()).map(|(_, u)| u);
    let shared = layout
        .namespaces
        .iter()
        .any(|(p, u)| !p.is_empty() && Some(u) == entry_uri);
    let count_measured = match layout.direction {
        ir::XmlDirection::Export if entry_alone => match (named, shared) {
            (0, _) => false,
            (1, false) => true,
            (1, true) => all_text,
            (_, false) => all_text && root_names_one,
            (_, true) => false,
        },
        ir::XmlDirection::Import if prefixes.is_empty() => settings.none() && all_text,
        _ => named == 1 && differ(&uris),
    };
    count_measured
        && differ(&prefixes)
        && !prefixes.iter().any(|p| matches!(*p, "xml" | "xmlns"))
        && !uris.iter().any(|u| u.is_empty())
}

/// The settings the cells have per `Direction`: an export with every combination; `Both` with none; an import with none, or with
/// text elements only and one of the three: DefaultNamespace in use, UseDefaultNamespace alone, a `""` entry alone.
fn direction_measured(layout: &Layout, settings: Settings) -> bool {
    let none = settings.none();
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
