//! Namespace resolution of an Xml import into a port whose elements carry a NamespacePrefix: which layouts import a
//! prefixed document, which fail with the empty-prefix error whatever the document, and how a schema error names a
//! prefixed element. Entry: `layout`.
//!
//! The layouts are the ports of corpus PR 1859 (tests/al-language/xmlports/import/XpPrefixedImport.al, xmlports 71778 to
//! 71784, measured on BC 27.5, 28.5 and 29.0), served through the assumption `xmlport-prefixed-import` until a bump pins
//! the file. A root text element and a table element with a prefix and field elements without one is pinned
//! (xmlports/import/XpTNamespaces.al:44-97, :231 Import_PrefixedAsExported). Every other layout keeps the rules of
//! `import_xml.rs`.

use super::import_xml::{foreign_prefix, read_failure};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// Which elements of a measured schema (`measured_nodes`) carry the one prefix `p` the port declares.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Layout<'a> {
    /// Every node (xmlports 71778 "LT XpP All", 71784 "LT XpP Attribute").
    AllPrefixed { prefix: &'a str, uri: &'a str },
    /// Both field elements only (xmlport 71781 "LT XpP Fields Only").
    FieldsOnly { prefix: &'a str, uri: &'a str },
    /// The root text element only (xmlport 71779 "LT XpP Root Only").
    RootOnly,
    /// The table element only (xmlport 71780 "LT XpP Table Only").
    TableOnly,
}

/// The layout of a port that has the measured schema, else `None`.
pub(super) fn layout(xp: &ir::XmlPort) -> Option<Layout<'_>> {
    let [(prefix, uri)] = &xp.namespaces[..] else {
        return None;
    };
    let (root, table, leaves) = measured_nodes(xp)?;
    let p = Some(prefix.as_str());
    let at = |i: usize| xp.nodes[i].ns_prefix.as_deref();
    let leaf_prefixes: Vec<Option<&str>> = leaves.iter().map(|&i| at(i)).collect();
    let fields_only = leaves.iter().all(|&i| xp.nodes[i].kind == ir::XmlNodeKind::Field);
    match (at(root), at(table)) {
        (r, t) if r == p && t == p && leaf_prefixes == [p, p] => Some(Layout::AllPrefixed { prefix, uri }),
        (None, None) if fields_only && leaf_prefixes == [p, p] => Some(Layout::FieldsOnly { prefix, uri }),
        (r, None) if r == p && fields_only && leaf_prefixes == [None, None] => Some(Layout::RootOnly),
        (None, t) if t == p && fields_only && leaf_prefixes == [None, None] => Some(Layout::TableOnly),
        _ => None,
    }
}

/// The schema the ports of XpPrefixedImport.al:30-177 have, as (root, table, the two leaves): an Xml port with Direction =
/// Both, without DefaultNamespace, UseDefaultNamespace, UseLax, InlineSchema, PreserveWhiteSpace, XmlVersionNo = V11,
/// FormatEvaluate or DefaultFieldsValidation = false; a root text
/// element; one table element below it with AutoSave and nothing else set; two field elements (or a field attribute, then
/// a field element) below that. No node has an XmlName, a trigger or a MinOccurs, MaxOccurs, Occurrence, Width,
/// AutoCalcField, Unbound or FieldValidate.
fn measured_nodes(xp: &ir::XmlPort) -> Option<(usize, usize, [usize; 2])> {
    let port = xp.format == ir::XmlFormat::Xml
        && xp.direction == ir::XmlDirection::Both
        && !xp.format_evaluate_declared
        && !xp.no_default_fields_validation
        && xp.default_ns.is_none()
        && !xp.udn_root_prefix
        && !xp.use_lax
        && !xp.inline_schema
        && !xp.preserve_whitespace
        && !xp.xml_v11;
    let plain = |n: &ir::XmlNode| {
        n.xml_name == n.name
            && n.triggers.is_empty()
            && !n.min_zero
            && n.max_unbounded.is_none()
            && n.required.is_none()
            && n.width.is_none()
            && n.auto_calc.is_none()
            && !n.unbound
            && n.field_validate.is_none()
    };
    let [root, table, a, b] = [0, 1, 2, 3];
    let shape = xp.nodes.len() == 4
        && xp.nodes[root].kind == ir::XmlNodeKind::Text
        && xp.nodes[root].parent.is_none()
        && xp.nodes[table].kind == ir::XmlNodeKind::Table
        && xp.nodes[table].parent == Some(root)
        && xp.nodes[table].link_node.is_none()
        && xp.nodes[table].source_view.is_none()
        && xp.nodes[table].calc_fields.is_empty()
        && xp.nodes[table].auto_save
        && !xp.nodes[table].auto_update
        && !xp.nodes[table].auto_replace
        && !xp.nodes[table].use_temporary
        && [a, b].iter().all(|&i| xp.nodes[i].parent == Some(table))
        && matches!(
            (xp.nodes[a].kind, xp.nodes[b].kind),
            (ir::XmlNodeKind::Field, ir::XmlNodeKind::Field) | (ir::XmlNodeKind::FieldAttr, ir::XmlNodeKind::Field)
        )
        && xp.nodes.iter().all(plain);
    (port && shape).then_some((root, table, [a, b]))
}

/// Whether every import into the port fails with the empty-prefix error, whatever the document: a prefix on the root text
/// element and a table element (XpTNamespaces.al:44-97, :231), and the root-only and table-only layouts
/// (XpPrefixedImport.al:357 "LT XpP Import Root Only", :402 "LT XpP Import Table Only"). A port whose every element carries
/// a prefix outside the measured layouts (three fields, a trigger, two prefixes, ...) keeps this answer, as on main, until a
/// probe measures it; `AllPrefixed` does not reach here.
pub(super) fn empty_prefix_port(xp: &ir::XmlPort, top: usize) -> bool {
    if matches!(layout(xp), Some(Layout::RootOnly | Layout::TableOnly)) {
        assume(Assumption::XmlportPrefixedImport);
        return true;
    }
    prefixed_root_and_table(xp, top)
}

/// Whether the root text element and a table element below it both carry a NamespacePrefix that the port declares.
fn prefixed_root_and_table(xp: &ir::XmlPort, top: usize) -> bool {
    let declared = |n: &ir::XmlNode| {
        n.ns_prefix
            .as_ref()
            .is_some_and(|p| xp.namespaces.iter().any(|(q, _)| q == p))
    };
    xp.nodes[top].kind == ir::XmlNodeKind::Text
        && declared(&xp.nodes[top])
        && xp.nodes.iter().any(|n| n.kind == ir::XmlNodeKind::Table && declared(n))
}

/// XpTNamespaces.al:52: the prefix in the text is empty whatever the document holds.
pub(super) fn empty_prefix_error() -> Signal {
    xerr(
        "The prefix  is not defined in the Namespaces property of the XMLPort.",
        "XmlPortNodeProcess",
    )
}

/// The error of a root `local` in namespace `ns` in the `FieldsOnly` layout: in the port's namespace, by any prefix or by
/// default, the schema does not declare it (XpPrefixedImport.al:447 "LT XpP Import Fields Only" `doc 1`, `doc 2`, `doc 3`,
/// `doc 7`, `doc 10`; :469 `two rows`). `None` for another root: `import_xml.rs` answers it.
pub(super) fn fields_only_root(xp: &ir::XmlPort, top: usize, local: &str, ns: &str) -> Option<Signal> {
    let Some(Layout::FieldsOnly { uri, .. }) = layout(xp) else {
        return None;
    };
    if ns != uri || local != xp.nodes[top].xml_name {
        return None;
    }
    assume(Assumption::XmlportPrefixedImport);
    Some(schema_error(format!("The '{ns}:{local}' element is not declared.")))
}

/// How the child-order check (`sequence.rs`) names elements in a measured layout.
pub(super) struct Naming {
    /// The port's namespace, for a parent element that carries the prefix (`AllPrefixed`).
    pub(super) parent_ns: Option<String>,
    /// The layout is `AllPrefixed`: an error other than an unprefixed child where another is expected is `unmeasured`.
    pub(super) all_prefixed: bool,
    /// The prefix and namespace of a `FieldsOnly` port: a child written `p:Name` is shown as `Name` in that namespace.
    pub(super) child_ns: Option<(String, String)>,
}

impl Naming {
    pub(super) fn of(schema: &Schema, node: usize) -> Naming {
        match layout(schema.xp()) {
            // XpPrefixedImport.al:312 `doc 7` (below the root) and `doc 10` (below the table element): `The element 'Items'
            // in namespace 'urn:xp' has invalid child element 'Item'. List of possible elements expected: 'Item' in namespace
            // 'urn:xp'.`
            Some(Layout::AllPrefixed { uri, .. }) => Naming {
                parent_ns: schema.node(node).ns_prefix.is_some().then(|| uri.to_string()),
                all_prefixed: true,
                child_ns: None,
            },
            // XpPrefixedImport.al:447 `doc 8`: `The element 'Items' has invalid child element 'Item' in namespace 'urn:xp'.
            // List of possible elements expected: 'Item'.`
            Some(Layout::FieldsOnly { prefix, uri }) => Naming {
                parent_ns: None,
                all_prefixed: false,
                child_ns: Some((prefix.to_string(), uri.to_string())),
            },
            _ => Naming {
                parent_ns: None,
                all_prefixed: false,
                child_ns: None,
            },
        }
    }

    /// The error of a child the `AllPrefixed` port's check does not model (a prefixed child where another is expected,
    /// an element that declares a default namespace, incomplete content): main's answer for this port, the empty-prefix
    /// error (XpTNamespaces.al:52), until a probe measures it. `None` in any other port.
    pub(super) fn unmeasured(&self) -> Option<Signal> {
        self.all_prefixed.then(empty_prefix_error)
    }

    /// The name of an invalid child element `name` as the error shows it, the `unmeasured` error when it is not modelled.
    pub(super) fn child(&self, name: &str) -> Result<String, Signal> {
        let prefixed = name.split_once(':');
        if self.all_prefixed {
            if prefixed.is_some() {
                return Err(empty_prefix_error());
            }
            assume(Assumption::XmlportPrefixedImport);
            return Ok(name.to_string());
        }
        match (prefixed, &self.child_ns) {
            (Some((p, local)), Some((q, uri))) if p == q => {
                assume(Assumption::XmlportPrefixedImport);
                Ok(format!("{local}' in namespace '{uri}"))
            }
            _ => Ok(name.to_string()),
        }
    }
}

impl Session {
    /// An import into an `AllPrefixed` port (XpPrefixedImport.al:312 Import_Documents_Outcomes, :334
    /// Import_TwoRows_AndExportRoundTrip, :558 Attribute_Outcomes): the root written `p:<root name>` with `p` declared as
    /// the port's uri is walked with prefixed element names; a root of the root name in no namespace, in a default
    /// namespace, with another prefix or with `p` bound to another uri is not found. A document the probe does not measure
    /// (a root of another name, a namespace the port does not declare, a child the child-order check does not model, `Naming::unmeasured`) keeps
    /// main's answer for this port, the empty-prefix error (XpTNamespaces.al:52), until a probe measures it.
    pub(super) fn xp_import_all_prefixed(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        top: usize,
        text: &str,
        (prefix, uri): (&str, &str),
    ) -> Result<(), Signal> {
        let name = &schema.node(top).xml_name;
        let not_found = || {
            assume(Assumption::XmlportPrefixedImport);
            xerr(
                format!("The element <{name}> cannot be found in the object description."),
                "XmlPortElementNotFound",
            )
        };
        let root = match al_builtins::xmlport::parse_prefixed_root(text, prefix, uri) {
            Ok(root) => root,
            Err(ReadFailure::RootInNamespace { local, .. }) if local == *name => return Err(not_found()),
            Err(ReadFailure::RootInNamespace { .. }) => return Err(empty_prefix_error()),
            Err(failure) => return Err(read_failure(failure)),
        };
        if root.name == *name {
            return Err(not_found());
        }
        if root.name != format!("{prefix}:{name}") || foreign_prefix(&root, &schema.xp().namespaces) {
            return Err(empty_prefix_error());
        }
        assume(Assumption::XmlportPrefixedImport);
        self.xp_import_container(inst, schema, top, &root)
    }
}
