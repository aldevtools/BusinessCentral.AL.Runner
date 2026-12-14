//! Namespace resolution of an Xml import into a port whose elements carry a NamespacePrefix: which ports import a prefixed
//! document, which fail whatever the document, and how a schema error names a prefixed element. Entry: `layout`, then
//! `Session::xp_import_prefixed`.
//!
//! The layouts are the ports of corpus PR 1859 (tests/al-language/xmlports/import/XpPrefixedImport.al, xmlports 71778 to
//! 71790, and XpPrefixedImportWhole.al, xmlports 74154 to 74170; measured on BC 27.5, 28.5 and 29.0), served through the
//! assumption `xmlport-prefixed-import` until a bump pins the files. A root text element and a table element with a prefix
//! and field elements without one is pinned (xmlports/import/XpTNamespaces.al:44-97, :231 Import_PrefixedAsExported).
//! Every other port, and every document `Session::xp_import_prefixed` does not take, keeps the rules of `import_xml.rs`.
//!
//! What BC does with a `Prefixed` port (XpPrefixedImportWhole.al:1297 Error_After_GoodRecords, :1383
//! RowErrors_AfterGoodRow_SubscriberCount): it checks the document against the schema while it reads, inserts each complete
//! row with its triggers and subscribers before it reads the next, and at the first wrong element raises the error, after
//! which the import rolls back. Below the root an element is matched by its namespace and local name, whatever prefix the
//! document gives it (:1383 `row redeclares p`, `row binds x to the uri`).

use super::import_xml::element_not_found;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::xmlport::Node;

/// Which elements of a measured schema carry a prefix the port declares.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Layout<'a> {
    /// The root text element, the table element and every field element carry a prefix, each prefix of its own uri; a
    /// field attribute carries none (`prefixed_nodes`).
    Prefixed,
    /// A field element in the root's prefix below a table element of another prefix: every import fails, naming `field`
    /// in the root's `uri` (`prefixed_nodes`).
    FieldInRootNs { uri: &'a str, field: &'a str },
    /// Both field elements only (xmlport 71781 "LT XpP Fields Only").
    FieldsOnly { prefix: &'a str, uri: &'a str },
    /// The root text element only (xmlport 71779 "LT XpP Root Only").
    RootOnly,
    /// The table element only (xmlport 71780 "LT XpP Table Only").
    TableOnly,
}

/// The layout of a port that has a measured schema, else `None`.
pub(super) fn layout(xp: &ir::XmlPort) -> Option<Layout<'_>> {
    if let Some(layout) = prefixed_nodes(xp) {
        return Some(layout);
    }
    let [(prefix, uri)] = &xp.namespaces[..] else {
        return None;
    };
    let (root, table, leaves) = measured_nodes(xp)?;
    let p = Some(prefix.as_str());
    let at = |i: usize| xp.nodes[i].ns_prefix.as_deref();
    let leaf_prefixes: Vec<Option<&str>> = leaves.iter().map(|&i| at(i)).collect();
    let fields_only = leaves.iter().all(|&i| xp.nodes[i].kind == ir::XmlNodeKind::Field);
    match (at(root), at(table)) {
        (None, None) if fields_only && leaf_prefixes == [p, p] => Some(Layout::FieldsOnly { prefix, uri }),
        (r, None) if r == p && fields_only && leaf_prefixes == [None, None] => Some(Layout::RootOnly),
        (None, t) if t == p && fields_only && leaf_prefixes == [None, None] => Some(Layout::TableOnly),
        _ => None,
    }
}

/// The port facts every port of XpPrefixedImport.al and XpPrefixedImportWhole.al has: Format = Xml, Direction = Both, no
/// DefaultNamespace, UseDefaultNamespace, InlineSchema, PreserveWhiteSpace, XmlVersionNo = V11, TextEncoding or
/// DefaultFieldsValidation = false.
fn measured_port(xp: &ir::XmlPort) -> bool {
    xp.format == ir::XmlFormat::Xml
        && xp.direction == ir::XmlDirection::Both
        && xp.default_ns.is_none()
        && !xp.udn_root_prefix
        && !xp.inline_schema
        && !xp.preserve_whitespace
        && !xp.xml_v11
        && !xp.utf8
        && !xp.text_encoding_declared
        && !xp.no_default_fields_validation
}

/// The table element facts of every measured port: AutoSave and nothing else of a table element set.
fn plain_table(n: &ir::XmlNode) -> bool {
    n.kind == ir::XmlNodeKind::Table
        && n.link_node.is_none()
        && n.source_view.is_none()
        && n.calc_fields.is_empty()
        && n.auto_save
        && !n.auto_update
        && !n.auto_replace
        && !n.use_temporary
}

/// The node facts of every measured node: no MaxOccurs, Occurrence, Width, AutoCalcField, Unbound or FieldValidate.
fn plain_node(n: &ir::XmlNode) -> bool {
    n.max_unbounded.is_none()
        && n.required.is_none()
        && n.width.is_none()
        && n.auto_calc.is_none()
        && !n.unbound
        && n.field_validate.is_none()
}

/// The `Prefixed` and `FieldInRootNs` ports of XpPrefixedImportWhole.al:152-560 and XpPrefixedImport.al: one root text element
/// without triggers or MinOccurs, one table element below it, and below that field elements (1 to 7 measured, :871, :896,
/// :935) after at most one field attribute (:1501, xmlport 74167). Measured on them: UseLax (:983), FormatEvaluate = Xml
/// (:935), Encoding = UTF8, a request page, OnInitXmlPort, OnPreXmlPort and OnPostXmlPort (:1546), triggers of the table
/// and field elements (:962), MinOccurs = Zero on the table and field elements (:1022), XmlName (:1061).
fn prefixed_nodes(xp: &ir::XmlPort) -> Option<Layout<'_>> {
    let format_evaluate = xp.format_evaluate_declared == xp.format_evaluate_xml;
    if !measured_port(xp) || !format_evaluate || xp.namespaces.is_empty() || xp.namespaces.len() > 2 {
        return None;
    }
    let [root, table, leaves @ ..] = &xp.nodes[..] else {
        return None;
    };
    let uri_of = |n: &ir::XmlNode| {
        let p = n.ns_prefix.as_deref()?;
        xp.namespaces.iter().find(|(q, _)| q == p).map(|(_, u)| u.as_str())
    };
    let shape = root.kind == ir::XmlNodeKind::Text
        && root.parent.is_none()
        && root.triggers.is_empty()
        && !root.min_zero
        && plain_node(root)
        && plain_table(table)
        && table.parent == Some(0)
        && plain_node(table)
        && !leaves.is_empty()
        && leaves.iter().all(|n| n.parent == Some(1) && plain_node(n))
        && leaves.iter().skip(1).all(|n| n.kind == ir::XmlNodeKind::Field)
        && matches!(leaves[0].kind, ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr);
    // A field attribute is in no namespace with or without a prefix (XpPrefixedImport.al:558 Attribute_Outcomes, xmlport
    // 71784 with `p`; XpPrefixedImportWhole.al:1501, xmlport 74167 without).
    let elements = std::iter::once(root)
        .chain(std::iter::once(table))
        .chain(leaves.iter().filter(|n| n.kind == ir::XmlNodeKind::Field));
    if !shape || !elements.clone().all(|n| uri_of(n).is_some()) {
        return None;
    }
    // A field element in the root's prefix below a table element of another prefix: every import fails, naming the first
    // such field element (XpPrefixedImport.al TwoPrefixes_Outcomes, xmlport 71783: root p, item q, Code q, Name p;
    // XpPrefixedImportWhole.al:1082, xmlport 74161: root p, item q, Code p, two prefixes of one uri).
    let in_root_ns = leaves
        .iter()
        .find(|n| n.kind == ir::XmlNodeKind::Field && n.ns_prefix != table.ns_prefix && n.ns_prefix == root.ns_prefix);
    match (&xp.namespaces[..], in_root_ns) {
        (_, Some(field)) => Some(Layout::FieldInRootNs {
            uri: uri_of(root)?,
            field: &field.xml_name,
        }),
        ([_], None) => Some(Layout::Prefixed),
        // Two uris: the field element of the other prefix last (74162) or first (74165), the table element and its fields
        // (74163), the root (74164).
        ([(_, a), (_, b)], None) if a != b => Some(Layout::Prefixed),
        _ => None,
    }
}

/// The schema the ports of XpPrefixedImport.al:30-177 have, as (root, table, the two leaves): an Xml port with Direction =
/// Both, without DefaultNamespace, UseDefaultNamespace, UseLax, InlineSchema, PreserveWhiteSpace, XmlVersionNo = V11,
/// FormatEvaluate or DefaultFieldsValidation = false; a root text element; one table element below it with AutoSave and
/// nothing else set; two field elements (or a field attribute, then a field element) below that. No node has an XmlName,
/// a trigger or a MinOccurs, MaxOccurs, Occurrence, Width, AutoCalcField, Unbound or FieldValidate.
fn measured_nodes(xp: &ir::XmlPort) -> Option<(usize, usize, [usize; 2])> {
    let port = measured_port(xp) && !xp.format_evaluate_declared && !xp.use_lax;
    let plain = |n: &ir::XmlNode| n.xml_name == n.name && n.triggers.is_empty() && !n.min_zero && plain_node(n);
    let [root, table, a, b] = [0, 1, 2, 3];
    let shape = xp.nodes.len() == 4
        && xp.nodes[root].kind == ir::XmlNodeKind::Text
        && xp.nodes[root].parent.is_none()
        && plain_table(&xp.nodes[table])
        && xp.nodes[table].parent == Some(root)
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
/// (XpPrefixedImport.al:357 "LT XpP Import Root Only", :402 "LT XpP Import Table Only"). A `Prefixed` port keeps this
/// answer, as on main, for a document `Session::xp_import_prefixed` does not take.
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

/// corpus:"LT XpT Namespaces"/Import_PrefixedMatching: the prefix in the text is empty whatever the document holds.
pub(super) fn empty_prefix_error() -> Signal {
    xerr(
        "The prefix  is not defined in the Namespaces property of the XMLPort.",
        "XmlPortNodeProcess",
    )
}

/// The schema error of a root element `local` in namespace `ns` that the schema does not declare
/// (XpPrefixedImportWhole.al:1203 `other root name, prefixed p`, `other root name, plain`).
fn not_declared(ns: &str, local: &str) -> Signal {
    schema_error(format!("The '{ns}:{local}' element is not declared."))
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
    Some(not_declared(ns, local))
}

/// The schema error of an attribute `name` that element `node` of a `Prefixed` port does not declare, `None` for another
/// port or another shape. Prefixed into a namespace of the port, on a table element: `'urn:xp:foo'`
/// (XpPrefixedImportWhole.al:1383 RowErrors_AfterGoodRow_SubscriberCount `prefixed attribute on a row`; :1501
/// AttributeLayout_AllPrefixed `prefixed attribute`, `p:Code` beside the field attribute `Code`, which wins over the missing
/// attribute).
pub(super) fn undeclared_attribute(schema: &Schema, node: usize, name: &str) -> Option<Signal> {
    let xp = schema.xp();
    if layout(xp) != Some(Layout::Prefixed) {
        return None;
    }
    let uri_name = match (name.split_once(':'), schema.node(node).kind) {
        (Some((p, local)), ir::XmlNodeKind::Table) => {
            let (_, uri) = xp.namespaces.iter().find(|(q, _)| q == p)?;
            format!("{uri}:{local}")
        }
        _ => return None,
    };
    assume(Assumption::XmlportPrefixedImport);
    Some(attribute_not_declared(&uri_name))
}

/// Whether an attribute named `name` declares a namespace (`xmlns` or `xmlns:p`) rather than carrying a value.
fn declares_namespace(name: &str) -> bool {
    name == "xmlns" || name.starts_with("xmlns:")
}

/// The schema error of a row of a `Prefixed` port whose table element has only field elements below it and that carries an
/// attribute: BC raises it before OnAfterInitRecord of that row (XpPrefixedImportWhole.al:1383
/// RowErrors_AfterGoodRow_SubscriberCount `unknown attribute on a row` 'foo', `prefixed attribute on a row` 'urn:xp:foo', both
/// with the trace `PreXmlPort,`). `None` for another port, element or shape (the rules of `import_xml.rs` after the trigger).
pub(super) fn row_attribute_error(schema: &Schema, node: usize, elem: &Elem) -> Option<Signal> {
    let xp = schema.xp();
    let only_elements = schema
        .children(node)
        .into_iter()
        .all(|c| schema.node(c).kind == ir::XmlNodeKind::Field);
    let table = schema.node(node).kind == ir::XmlNodeKind::Table;
    if !(layout(xp) == Some(Layout::Prefixed) && table && only_elements) {
        return None;
    }
    let (name, _) = elem.attrs.iter().find(|(n, _)| !declares_namespace(n))?;
    if name.contains(':') {
        return undeclared_attribute(schema, node, name);
    }
    assume(Assumption::XmlportPrefixedImport);
    Some(attribute_not_declared(name))
}

/// Whether a Date text that FormatEvaluate = Xml does not read fails with the long text and the code Evaluate
/// (`Session::xp_date_format_error`): in a `Prefixed` port (XpPrefixedImportWhole.al:935 Many_Fields_AllPrefixed `doc bad
/// date`, xmlport 74156). Another port keeps its short text (only its start is pinned:
/// corpus:"Probe XmlPort FormatEvaluate"/Import_XmlPort_TakesTheXmlForms_AndRefusesTheDisplayText).
pub(super) fn long_date_error(xp: &ir::XmlPort) -> bool {
    let prefixed = layout(xp) == Some(Layout::Prefixed);
    if prefixed {
        assume(Assumption::XmlportPrefixedImport);
    }
    prefixed
}

/// How the child-order check (`sequence.rs`) names elements in a measured layout.
pub(super) struct Naming {
    /// The namespace of the parent element, for a parent that carries a prefix (`Prefixed`).
    pub(super) parent_ns: Option<String>,
    /// The port's prefixes and their namespaces: a child written `p:Name` is shown as `Name` in that namespace (`Prefixed`,
    /// `FieldsOnly`).
    child_ns: Vec<(String, String)>,
    /// The port is a `Prefixed` layout, where an element in a port namespace by default is found by no node.
    prefixed: bool,
}

impl Naming {
    pub(super) fn of(schema: &Schema, node: usize) -> Naming {
        let xp = schema.xp();
        match layout(xp) {
            // XpPrefixedImportWhole.al:1246 Document_WrongChild_And_Incomplete, :1203 `prefixed wrong child first`, `wrong
            // child in the root`, `plain wrong child last`; XpPrefixedImport.al:312 `doc 7`, `doc 10`.
            Some(Layout::Prefixed) => Naming {
                parent_ns: schema
                    .node(node)
                    .ns_prefix
                    .as_deref()
                    .and_then(|p| xp.namespaces.iter().find(|(q, _)| q == p))
                    .map(|(_, u)| u.clone()),
                child_ns: xp.namespaces.clone(),
                prefixed: true,
            },
            // XpPrefixedImport.al:447 `doc 8`, XpPrefixedImportWhole.al:1444 FieldsOnly_ChildNaming_Positions: `The element
            // 'Items' has invalid child element 'Item' in namespace 'urn:xp'. List of possible elements expected: 'Item'.`
            Some(Layout::FieldsOnly { prefix, uri }) => Naming {
                parent_ns: None,
                child_ns: vec![(prefix.to_string(), uri.to_string())],
                prefixed: false,
            },
            _ => Naming {
                parent_ns: None,
                child_ns: Vec::new(),
                prefixed: false,
            },
        }
    }

    /// Whether `ns` is a namespace of a `Prefixed` port.
    pub(super) fn is_port_uri(&self, ns: &str) -> bool {
        self.prefixed && self.child_ns.iter().any(|(_, u)| u == ns)
    }

    /// The ` in namespace 'uri'` ending of an expected element in the parent's namespace.
    pub(super) fn shown_ns(&self) -> String {
        format!(" in namespace '{}'", self.parent_ns.as_deref().unwrap_or_default())
    }

    /// The name of an invalid child element `name` as the error shows it, read as `'{shown}'`.
    pub(super) fn child(&self, name: &str) -> String {
        if let Some((p, local)) = name.split_once(':') {
            if let Some((_, uri)) = self.child_ns.iter().find(|(q, _)| q == p) {
                assume(Assumption::XmlportPrefixedImport);
                return format!("{local}' in namespace '{uri}");
            }
        }
        name.to_string()
    }
}

/// What `Session::xp_import_prefixed` does with a document.
enum Decision {
    /// Walk this tree: every element named with the port's prefix of its namespace (`p:Name`), an element of another
    /// namespace named by its local name with that namespace as its `xmlns` (which the child-order check names), and no
    /// namespace declarations left.
    Walk(Elem),
    /// Fail with this error before any row is read.
    Fail(Signal),
}

/// The decision on a document with root `root` into a `Prefixed` port, `None` for a document the probe does not measure
/// (main's answer).
fn decide(xp: &ir::XmlPort, top: usize, root: Result<Elem, ReadFailure>, text: &str) -> Option<Decision> {
    let node = &xp.nodes[top];
    let prefix = node.ns_prefix.as_deref()?;
    let (_, uri) = xp.namespaces.iter().find(|(q, _)| q == prefix)?;
    let port_prefix = |p: &str| xp.namespaces.iter().any(|(q, _)| q == p);
    let port_uri = |u: &str| xp.namespaces.iter().any(|(_, v)| v == u);
    let (doc_prefix, local, ns) = match root {
        Ok(root) => {
            let (p, l) = root.name.split_once(':').unwrap_or(("", &root.name));
            if p == prefix && l == node.xml_name {
                return walk_tree(xp, &root).map(Decision::Walk);
            }
            // `parse_prefixed_root` reads a root in a namespace only when it is written with the port's root prefix and uri.
            let ns = if p == prefix { uri.as_str() } else { "" };
            (p.to_string(), l.to_string(), ns.to_string())
        }
        Err(ReadFailure::RootInNamespace { prefix, local, ns }) => (prefix, local, ns),
        Err(_) => return None,
    };
    // XpPrefixedImportWhole.al:1203 `other root name, prefixed p`, `other root name, plain`; :983 `doc other root name`
    // (UseLax); :1061 `doc by element name`.
    if local != node.xml_name {
        return (!ns.is_empty()).then(|| Decision::Fail(not_declared(&ns, &local)));
    }
    // The root name with a prefix of the port bound to a uri of the port, other than the port's own pair: the schema does
    // not declare it (:1109, :1134, :1159, :1182 `doc namespaces swapped`, `doc all p`, `doc all q`).
    if port_prefix(&doc_prefix) && port_uri(&ns) {
        return Some(Decision::Fail(not_declared(&ns, &local)));
    }
    // Another prefix of the port's uri, a default namespace, no namespace, or the prefix bound to another uri: BC does not
    // find the root (:871, :896, :935, :962, :1022, :1061 `doc x same uri`, `doc default ns`, `doc no ns`, `doc p declared
    // unused`; :1203 `p bound to another namespace`, `default namespace on the root, p children`). With UseLax some of those
    // documents import (`lax_tree`).
    match xp.use_lax {
        true => lax_tree(xp, top, text).map(Decision::Walk),
        false => Some(Decision::Fail(element_not_found(&local))),
    }
}

/// The tree a UseLax port with one prefix walks for a document whose root it does not find by the port's prefix, `None` for
/// a document the probe does not measure (main's answer). Every element in the port's namespace by another prefix or by
/// default (XpPrefixedImportWhole.al:983 UseLax_AllPrefixed, xmlport 74158, `doc x same uri`, `doc default ns`), or every
/// element in no namespace (`doc no ns`), imports as the port's own document. Measured: no attribute, the root's children
/// are rows, and each row holds the port's field elements once each in the port's order.
fn lax_tree(xp: &ir::XmlPort, top: usize, text: &str) -> Option<Elem> {
    use al_builtins::xmlport::InNamespace;
    let [(prefix, uri)] = &xp.namespaces[..] else {
        return None;
    };
    let tree = match al_builtins::xmlport::parse_in_namespace(text, uri, &[]) {
        Ok(InNamespace::Tree(tree)) => tree,
        _ => al_builtins::xmlport::parse(text).ok()?,
    };
    // `prefixed_nodes`: the root text element, the table element, then its leaves.
    let [_, table, leaves @ ..] = &xp.nodes[..] else {
        return None;
    };
    if !leaves.iter().all(|n| n.kind == ir::XmlNodeKind::Field) {
        return None;
    }
    let row = |e: &Elem| {
        e.attrs.is_empty()
            && e.name == table.xml_name
            && e.children.iter().all(|c| matches!(c, Node::Elem(_)))
            && e.elements().all(|f| f.attrs.is_empty())
            && holds_the_fields(xp, e, false)
    };
    let measured = tree.name == xp.nodes[top].xml_name
        && tree.attrs.is_empty()
        && tree.children.iter().all(|c| matches!(c, Node::Elem(_)))
        && tree.elements().next().is_some()
        && tree.elements().all(row);
    if !measured {
        return None;
    }
    fn renamed(e: &Elem, prefix: &str) -> Elem {
        let mut out = e.clone();
        out.name = format!("{prefix}:{}", e.name);
        out.children = e
            .children
            .iter()
            .map(|c| match c {
                Node::Elem(c) => Node::Elem(renamed(c, prefix)),
                Node::Text(t) => Node::Text(t.clone()),
            })
            .collect();
        out
    }
    Some(renamed(&tree, prefix))
}

/// Where an element stands in the document: its `depth` below the root, its `index` among the elements of its parent, the
/// `index` of that parent, and whether that parent holds the port's field elements, each once, in order (`row_complete`).
#[derive(Clone, Copy)]
struct At {
    depth: usize,
    index: usize,
    parent_index: usize,
    row_complete: bool,
}

/// Whether the elements of `row` are the port's field elements, each once, in the port's order, with nothing below them.
/// With `local` a prefix is ignored (a row written with prefixed or default-namespace children).
fn holds_the_fields(xp: &ir::XmlPort, row: &Elem, local: bool) -> bool {
    let name = |n: &str| match local {
        true => n.split_once(':').map_or(n, |(_, l)| l).to_string(),
        false => n.to_string(),
    };
    let fields = xp
        .nodes
        .iter()
        .filter(|n| n.parent == Some(1) && n.kind == ir::XmlNodeKind::Field);
    row.elements().all(|c| c.elements().next().is_none())
        && row
            .elements()
            .map(|c| name(&c.name))
            .eq(fields.map(|f| f.xml_name.clone()))
}

/// Whether element `e` (at `at`) of a `Prefixed` port, written without a prefix and with a default namespace, is a shape
/// BC answers (`Sequence::accept` raises it). The port is the probe's: no UseLax, no MinOccurs Zero and no XmlName on any
/// node, and three field elements below the table element (XpPrefixedImportWhole.al:1203 and :1383 measure xmlport 74157
/// only). The shapes:
/// - the first table element, in the table element's uri, holding the three field elements, plain or all with a prefix
///   (:1203 `default namespace on the item`, `default namespace on the item, p fields`);
/// - the table element after exactly one row, in the table element's uri, holding the three field elements plain (:1383
///   `good row then item with default namespace urn:xp and plain children`);
/// - the table element after exactly one row, in a namespace the port does not have, empty (:1383 `good row then item
///   with default namespace urn:z`);
/// - the second field element of the first row, which holds the three field elements, in the table element's uri (:1203
///   `default namespace on a field`).
///
/// Any other default namespace below the root keeps main's answer. The shapes still to measure (assumption
/// `xmlport-prefixed-import`): other port properties, other field counts and positions, the table element after two or
/// more rows, prefixed field elements after a row.
fn default_ns_measured(xp: &ir::XmlPort, e: &Elem, at: At) -> bool {
    let At {
        depth,
        index,
        parent_index,
        row_complete,
    } = at;
    let Some(table) = xp.nodes.get(1) else {
        return false;
    };
    let Some((_, uri)) = table
        .ns_prefix
        .as_deref()
        .and_then(|p| xp.namespaces.iter().find(|(q, _)| q == p))
    else {
        return false;
    };
    let fields = xp
        .nodes
        .iter()
        .filter(|n| n.parent == Some(1) && n.kind == ir::XmlNodeKind::Field);
    let (second, three) = (fields.clone().nth(1), fields.count() == 3);
    let probe_port = !xp.use_lax && xp.nodes.iter().all(|n| !n.min_zero && n.xml_name == n.name);
    let ns = e.attr("xmlns").unwrap_or_default();
    // The measured elements carry the declaration only.
    if !probe_port || !three || ns.is_empty() || e.attrs.len() != 1 {
        return false;
    }
    let plain_children = e.elements().all(|c| !c.name.contains(':'));
    let prefixed_children = e.elements().all(|c| c.name.contains(':'));
    match depth {
        1 if e.name == table.xml_name => {
            let foreign = !xp.namespaces.iter().any(|(_, u)| u == ns);
            let own = ns == uri && holds_the_fields(xp, e, true);
            match index {
                0 => own && (plain_children || prefixed_children),
                1 => (own && plain_children) || (foreign && e.children.is_empty()),
                _ => false,
            }
        }
        2 => {
            parent_index == 0 && row_complete && index == 1 && ns == uri && second.is_some_and(|f| f.xml_name == e.name)
        }
        _ => false,
    }
}

/// The tree `Decision::Walk` reads for `root`, `None` for a document the probe does not measure. A prefix is resolved by
/// the declarations in scope; a default namespace below the root other than an empty one on a prefixed element is
/// served for the shapes of `default_ns_measured` only. An attribute prefixed into a namespace of the port is named with the port's prefix
/// of that namespace; it is measured on a row only (`undeclared_attribute`).
fn walk_tree(xp: &ir::XmlPort, root: &Elem) -> Option<Elem> {
    fn resolve(xp: &ir::XmlPort, e: &Elem, scope: &[(String, String)], at: At) -> Option<Elem> {
        let At { depth, index, .. } = at;
        let mut scope = scope.to_vec();
        let mut default_ns = None;
        for (name, value) in &e.attrs {
            match name.strip_prefix("xmlns:") {
                Some(p) => scope.insert(0, (p.to_string(), value.clone())),
                None if name == "xmlns" && !e.name.contains(':') && default_ns_measured(xp, e, at) => {
                    default_ns = Some(value.clone());
                }
                None if name == "xmlns" && (depth == 0 || !value.is_empty() || !e.name.contains(':')) => return None,
                None => {}
            }
        }
        // The port's prefix of the namespace that `p` is bound to here, with that namespace.
        let port_name = |p: &str| {
            let (_, ns) = scope.iter().find(|(q, _)| q == p)?;
            Some((
                xp.namespaces.iter().find(|(_, u)| u == ns).map(|(q, _)| q.clone()),
                ns.clone(),
            ))
        };
        let (name, foreign) = match e.name.split_once(':') {
            Some((p, local)) => match port_name(p)? {
                (Some(q), _) => (format!("{q}:{local}"), None),
                (None, ns) => (local.to_string(), Some(ns)),
            },
            None => (e.name.clone(), None),
        };
        // An element below a field element, and an attribute of a field element, are measured on BC (:1383 `element child
        // inside a field element`, `unknown attribute on a field element`) but not served: main's answer.
        if depth >= 3 || (depth == 2 && e.attrs.iter().any(|(n, _)| !declares_namespace(n))) {
            return None;
        }
        // A row's attribute that the table element does not declare fails before OnAfterInitRecord on BC (:1383 `unknown
        // attribute on a row`, `prefixed attribute on a row`): `row_attribute_error` checks it there when the table element has
        // field elements only. With an attribute of the table element beside it, the order is not measured: main's answer.
        let init_trigger = xp.nodes.get(1)?.trigger("onafterinitrecord").is_some();
        let declared = |n: &str| {
            xp.nodes
                .iter()
                .any(|a| a.parent == Some(1) && a.kind == ir::XmlNodeKind::FieldAttr && a.xml_name == n)
        };
        let row_attrs = xp
            .nodes
            .iter()
            .any(|a| a.parent == Some(1) && a.kind == ir::XmlNodeKind::FieldAttr);
        let unmeasured_order = depth == 1 && init_trigger && row_attrs;
        let mut out = Elem::new(&name);
        for (n, v) in &e.attrs {
            match n.split_once(':') {
                Some(("xmlns", _)) => {}
                Some(_) if unmeasured_order => return None,
                Some((p, local)) if depth == 1 => match port_name(p)? {
                    (Some(q), _) => out.attrs.push((format!("{q}:{local}"), v.clone())),
                    (None, _) => return None,
                },
                Some(_) => return None,
                None if n == "xmlns" => {}
                None if unmeasured_order && !declared(n) && n != "xmlns" => return None,
                None => out.attrs.push((n.clone(), v.clone())),
            }
        }
        if let Some(ns) = foreign.or(default_ns) {
            out.attrs.push(("xmlns".into(), ns));
        }
        out.self_closed = e.self_closed;
        out.text_source = e.text_source;
        let mut elements = 0;
        for c in &e.children {
            out.children.push(match c {
                Node::Elem(c) => {
                    elements += 1;
                    let child = At {
                        depth: depth + 1,
                        index: elements - 1,
                        parent_index: index,
                        row_complete: depth == 1 && holds_the_fields(xp, e, true),
                    };
                    Node::Elem(resolve(xp, c, &scope, child)?)
                }
                Node::Text(t) => Node::Text(t.clone()),
            });
        }
        Some(out)
    }
    resolve(
        xp,
        root,
        &[],
        At {
            depth: 0,
            index: 0,
            parent_index: 0,
            row_complete: false,
        },
    )
}

/// The tree of a document for a `FieldsOnly` port whose rows declare a prefix again (XpPrefixedImportWhole.al:1444
/// FieldsOnly_ChildNaming_Positions, xmlport 74166, `p bound to urn:xp again on the row` imports, `p bound to urn:other on
/// the row` names `Code` in namespace `urn:other`): each element named as `walk_tree` names it, the root as it is. Any other
/// document is returned as it is (the rules of `import_xml.rs`).
pub(super) fn fields_only_rows(xp: &ir::XmlPort, root: Elem) -> Elem {
    let declares = |e: &Elem| e.attrs.iter().any(|(n, _)| n.starts_with("xmlns"));
    fn deep(e: &Elem, declares: &dyn Fn(&Elem) -> bool) -> bool {
        e.elements().any(|c| declares(c) || deep(c, declares))
    }
    let rows_only = root.elements().any(declares) && !root.elements().any(|r| deep(r, &declares));
    if !matches!(layout(xp), Some(Layout::FieldsOnly { .. })) || !rows_only {
        return root;
    }
    match walk_tree(xp, &root) {
        Some(mut tree) => {
            assume(Assumption::XmlportPrefixedImport);
            tree.attrs = root.attrs;
            tree
        }
        None => root,
    }
}

impl Session {
    /// An import into a port of a measured `layout` that this module answers, `None` to keep the rules of `import_xml.rs`.
    /// The document is decided as a whole before the first row is read (`decide`).
    pub(super) fn xp_import_prefixed(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        top: usize,
        text: &str,
        layout: Layout<'_>,
    ) -> Option<Result<(), Signal>> {
        let xp = schema.xp();
        match layout {
            Layout::Prefixed => {}
            // Every document fails, the port's own export too (XpPrefixedImportWhole.al:1082; XpPrefixedImport.al
            // TwoPrefixes_Outcomes); a document that is not well-formed is not measured.
            Layout::FieldInRootNs { uri, field } => {
                match al_builtins::xmlport::parse(text) {
                    Ok(_) | Err(ReadFailure::RootInNamespace { .. }) => {}
                    // A row element with a prefix the document does not declare fails the same way: the port's schema error
                    // comes before the document's namespaces are resolved (XpPrefixedImportWhole.al:1095, :1103).
                    Err(ReadFailure::Malformed(Some(m))) if al_builtins::xmlport::is_undeclared_prefix(&m) => {}
                    Err(_) => return None,
                }
                assume(Assumption::XmlportPrefixedImport);
                return Some(Err(xerr(
                    format!("The '{uri}:{field}' element is not declared."),
                    "XmlPortImport:XmlSchema",
                )));
            }
            _ => return None,
        }
        let node = schema.node(top);
        let prefix = node.ns_prefix.as_deref()?;
        let (_, uri) = xp.namespaces.iter().find(|(q, _)| q == prefix)?;
        let root = al_builtins::xmlport::parse_prefixed_root(text, prefix, uri);
        match decide(xp, top, root, text)? {
            Decision::Fail(e) => {
                assume(Assumption::XmlportPrefixedImport);
                Some(Err(e))
            }
            Decision::Walk(tree) => {
                assume(Assumption::XmlportPrefixedImport);
                Some(self.xp_import_container(inst, schema, top, &tree))
            }
        }
    }
}
