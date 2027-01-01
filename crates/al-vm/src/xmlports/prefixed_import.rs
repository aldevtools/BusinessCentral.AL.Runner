//! Namespace resolution of an Xml import into a port whose elements carry a NamespacePrefix: which ports import a prefixed
//! document, which fail whatever the document, and how a schema error names a prefixed element. Entry: `layout`, then
//! `Session::xp_import_prefixed`.
//!
//! The layouts are the ports of tests/al-language/xmlports/import/XpPrefixedImport.al (xmlports 71778 to 71790) and
//! XpPrefixedImportWhole.al (74154 to 74170), measured on BC 27.5, 28.5 and 29.0 and served through the assumption
//! `xmlport-prefixed-import` while corpus PRs 2263 and 2281 are open. A root text element and a table element with a prefix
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
    let no_triggers = xp.nodes[table].triggers.is_empty();
    match (at(root), at(table)) {
        (None, None) if fields_only && leaf_prefixes == [p, p] => Some(Layout::FieldsOnly { prefix, uri }),
        (r, None) if r == p && fields_only && leaf_prefixes == [None, None] && no_triggers => Some(Layout::RootOnly),
        (None, t) if t == p && fields_only && leaf_prefixes == [None, None] && no_triggers => Some(Layout::TableOnly),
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

/// Whether the table element's triggers are exactly OnBeforeInsertRecord and OnAfterInsertRecord (XpDefaultNsMatrix.al:825
/// xmlport 62929 "LT XpM FO", corpus PR 2281: the `FieldsOnly` port of the `H_fo_*` cells).
fn table_triggers(n: &ir::XmlNode) -> bool {
    let mut names: Vec<&str> = n.triggers.iter().map(|(t, _)| t.as_str()).collect();
    names.sort_unstable();
    names == ["onafterinsertrecord", "onbeforeinsertrecord"]
}

/// Whether no table element of the port has a trigger: the `FieldsOnly` port main read as a layout. The port with the two insert
/// triggers is a layout for the walk of `xp_import_prefixed` (the six `H_fo_*` documents) and for `Naming::of` in a document
/// the walk took (`Schema::resolves`); every other consumer of the layout keeps main's answer for it.
fn triggerless(xp: &ir::XmlPort) -> bool {
    xp.nodes
        .iter()
        .all(|n| n.kind != ir::XmlNodeKind::Table || n.triggers.is_empty())
}

/// The schema the ports of XpPrefixedImport.al:30-177 have, as (root, table, the two leaves): an Xml port with Direction =
/// Both, without DefaultNamespace, UseDefaultNamespace, UseLax, InlineSchema, PreserveWhiteSpace, XmlVersionNo = V11,
/// FormatEvaluate or DefaultFieldsValidation = false; a root text element; one table element below it with AutoSave and
/// nothing else set; two field elements (or a field attribute, then a field element) below that. No node has an XmlName,
/// a trigger (the table element of a `FieldsOnly` port: `table_triggers`) or a MinOccurs, MaxOccurs, Occurrence, Width, AutoCalcField, Unbound or FieldValidate.
fn measured_nodes(xp: &ir::XmlPort) -> Option<(usize, usize, [usize; 2])> {
    let port = measured_port(xp) && !xp.format_evaluate_declared && !xp.use_lax;
    // The table element of a `FieldsOnly` port may also have OnBeforeInsertRecord and OnAfterInsertRecord (`table_triggers`).
    let plain = |n: &ir::XmlNode| {
        n.xml_name == n.name
            && (n.triggers.is_empty() || (n.kind == ir::XmlNodeKind::Table && table_triggers(n)))
            && !n.min_zero
            && plain_node(n)
    };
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
pub(super) fn not_declared(ns: &str, local: &str) -> Signal {
    schema_error(format!("The '{ns}:{local}' element is not declared."))
}

/// The error of a root `local` in namespace `ns` in the `FieldsOnly` layout: in the port's namespace, by any prefix or by
/// default, the schema does not declare it (XpPrefixedImport.al:447 "LT XpP Import Fields Only" `doc 1`, `doc 2`, `doc 3`,
/// `doc 7`, `doc 10`; :469 `two rows`). `None` for another root: `import_xml.rs` answers it.
pub(super) fn fields_only_root(xp: &ir::XmlPort, top: usize, prefix: &str, local: &str, ns: &str) -> Option<Signal> {
    let Some(Layout::FieldsOnly { prefix: port, uri }) = layout(xp) else {
        return None;
    };
    // The port with the two insert triggers is measured for a root in the port's own prefix
    // (corpus:"LT XpW Import"/FieldsOnly_ChildNaming_Positions `p:Items root`); a default namespace or another prefix: main's
    // answer (issue 10970).
    if !triggerless(xp) && prefix != port {
        return None;
    }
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

/// The field elements of a strict `Prefixed` port with one prefix whose table element holds nothing else, as positions in
/// `XmlPort::nodes`: the port of corpus:"LT XpW Import" that the shapes of `field_content_measured` and `broken_document.rs` are
/// measured on (xmlport 74157). `None` for every other port.
pub(super) fn one_prefix_fields(xp: &ir::XmlPort) -> Option<std::ops::Range<usize>> {
    let fields = 2..xp.nodes.len();
    let measured = layout(xp) == Some(Layout::Prefixed)
        && xp.namespaces.len() == 1
        && !xp.use_lax
        && fields.clone().all(|i| xp.nodes[i].kind == ir::XmlNodeKind::Field);
    measured.then_some(fields)
}

/// Whether the document writes `e` as the port's schema node `node`: the node's prefix and name.
pub(super) fn spelled_as(xp: &ir::XmlPort, node: usize, e: &Elem) -> bool {
    let n = &xp.nodes[node];
    e.name
        .split_once(':')
        .is_some_and(|(p, l)| n.ns_prefix.as_deref() == Some(p) && n.xml_name == l)
}

/// Whether `field`, the first element of a row, is a field element with more than its text that BC was measured to refuse
/// (corpus:"LT XpW Import"/RowErrors_AfterGoodRow_SubscriberCount): one attribute without prefix (`unknown attribute on a field
/// element`), or nothing but one empty element in the port's prefix (`element child inside a field element`). Any other
/// attribute, element, mix or place is measured by no pinned cell.
fn field_content_measured(xp: &ir::XmlPort, field: &Elem) -> bool {
    let [(_, uri)] = &xp.namespaces[..] else {
        return false;
    };
    let Some(first) = one_prefix_fields(xp).map(|fields| fields.start) else {
        return false;
    };
    let content = match (&field.attrs[..], &field.children[..]) {
        ([(name, _)], [Node::Text(_)]) => !name.contains(':') && !declares_namespace(name),
        ([], [Node::Elem(inner)]) => {
            inner.self_closed && inner.attrs.is_empty() && inner.name.contains(':') && inner.ns == *uri
        }
        _ => false,
    };
    content && spelled_as(xp, first, field) && field.ns == *uri
}

/// The schema error of a field element of a `Prefixed` port that holds more than its text, raised when the import reaches the
/// element, before its field is assigned. `walk_tree` lets only `field_content_measured` through.
pub(super) fn check_field_content(schema: &Schema, node: usize, field: &Elem) -> Result<(), Signal> {
    if !schema.resolves() || layout(schema.xp()) != Some(Layout::Prefixed) {
        return Ok(());
    }
    if let Some((name, _)) = field.attrs.first() {
        return Err(attribute_not_declared(name));
    }
    let Some(inner) = field.elements().next() else {
        return Ok(());
    };
    let local = inner.name.rsplit_once(':').map_or(inner.name.as_str(), |(_, l)| l);
    Err(schema_error(format!(
        "The element '{}:{}' cannot contain child element '{}:{local}' because the parent element's content model is text only.",
        field.ns,
        schema.node(node).xml_name,
        inner.ns
    )))
}

/// Whether an attribute named `name` declares a namespace (`xmlns` or `xmlns:p`) rather than carrying a value.
fn declares_namespace(name: &str) -> bool {
    name == "xmlns" || name.starts_with("xmlns:")
}

/// Whether `e` or an element below it declares a namespace.
fn declares_below(e: &Elem) -> bool {
    e.attrs.iter().any(|(n, _)| declares_namespace(n)) || e.elements().any(declares_below)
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

/// The schema errors of a row that BC raises before OnAfterInitRecord of that row.
pub(super) fn check_row_before_init(schema: &Schema, node: usize, elem: &Elem) -> Result<(), Signal> {
    if let Some(e) = row_attribute_error(schema, node, elem) {
        return Err(e);
    }
    if empty_row_checked_first(schema, node, elem) {
        Sequence::new(schema, node).finish(schema)?;
    }
    Ok(())
}

/// Whether BC checks the row `<p:Item/>` for its missing content before OnAfterInitRecord of the row
/// (corpus:"LT XpW Import"/Document_WrongChild_And_Incomplete `empty item`, trace `PreXmlPort,`): a port whose first field
/// element is required. A row written `<p:Item></p:Item>` is not measured: main's answer, the same error after the trigger.
fn empty_row_checked_first(schema: &Schema, node: usize, elem: &Elem) -> bool {
    let xp = schema.xp();
    schema.resolves()
        && elem.self_closed
        && elem.attrs.is_empty()
        && schema.node(node).kind == ir::XmlNodeKind::Table
        && one_prefix_fields(xp).is_some_and(|fields| !xp.nodes[fields.start].min_zero)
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

/// Whether `e` binds a prefix to a uri not in `uris`.
fn binds_other_uri<'a>(e: &Elem, uris: impl Iterator<Item = &'a str> + Clone) -> bool {
    e.attrs
        .iter()
        .any(|(n, v)| n.starts_with("xmlns:") && !uris.clone().any(|u| u == v))
}

/// How the child-order check (`sequence.rs`) names elements in a measured layout.
pub(super) struct Naming {
    /// The namespace of the parent element, for a parent that carries a prefix (`Prefixed`).
    pub(super) parent_ns: Option<String>,
    /// The port's prefixes and their namespaces: a child written `p:Name` is shown as `Name` in that namespace (`Prefixed`,
    /// `FieldsOnly`).
    child_ns: Vec<(String, String)>,
    /// The port is a `Prefixed` or `FieldsOnly` layout: its children are read by their resolved namespace
    /// (`Sequence::accept_resolved`) in a document `Schema::resolves` says so for.
    prefixed: bool,
    /// The port is a `FieldsOnly` layout.
    fields_only: bool,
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
                fields_only: false,
            },
            // XpPrefixedImport.al:447 `doc 8`, XpPrefixedImportWhole.al:1444 FieldsOnly_ChildNaming_Positions: `The element
            // 'Items' has invalid child element 'Item' in namespace 'urn:xp'. List of possible elements expected: 'Item'.`
            // The port with the two insert triggers is named so only in a document the walk took (`Schema::resolves`).
            Some(Layout::FieldsOnly { prefix, uri }) if triggerless(xp) || schema.resolves() => Naming {
                parent_ns: None,
                child_ns: vec![(prefix.to_string(), uri.to_string())],
                prefixed: true,
                fields_only: true,
            },
            _ => Naming {
                parent_ns: None,
                child_ns: Vec::new(),
                prefixed: false,
                fields_only: false,
            },
        }
    }

    /// Whether the children are read by their resolved namespace.
    pub(super) fn is_prefixed(&self) -> bool {
        self.prefixed
    }

    /// Whether `ce` is a child of a `FieldsOnly` port that binds a prefix to a uri other than the port's: no cell of
    /// XpDefaultNsMatrix.al (`H_fo_*`) measures it, so it keeps the answer main gave (assumption `XmlportPrefixedImport`, probe
    /// PR 2281; the matrix field cells bind the port's uri only), by its written name.
    pub(super) fn keeps_main(&self, ce: &Elem) -> bool {
        self.fields_only && binds_other_uri(ce, self.child_ns.iter().map(|(_, u)| u.as_str()))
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
    /// Walk this tree: every element as the document writes it with the namespace it is in (`Elem::ns`), and no namespace
    /// declarations left.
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
                return walk_tree(xp, &root, Names::Written).map(Decision::Walk);
            }
            // `parse_prefixed_root` reads a root in a namespace only when it is written with the port's root prefix and uri.
            let ns = if p == prefix { uri.as_str() } else { "" };
            (p.to_string(), l.to_string(), ns.to_string())
        }
        Err(ReadFailure::RootInNamespace { prefix, local, ns }) => (prefix, local, ns),
        Err(_) => return None,
    };
    // XpPrefixedImportWhole.al:1203 `other root name, prefixed p`, `other root name, plain`; :983 `doc other root name`
    // (UseLax); :1061 `doc by element name`. A root in no namespace, or in the default namespace `urn:z`, of another name is no root of
    // the port, and the root in `urn:z` is none either, in a UseLax port too: the port's root is not found
    // (XpDefaultNsMatrix.al `G_*_R4_*`, `G_*_R5_*`, `G_*_R7_*`, corpus PR 2281).
    let not_found = doc_prefix.is_empty() && ns == FOREIGN;
    if not_found || (local != node.xml_name && ns.is_empty()) {
        assume(Assumption::XmlportPrefixedImport);
        return Some(Decision::Fail(element_not_found(&node.xml_name)));
    }
    if local != node.xml_name {
        return Some(Decision::Fail(not_declared(&ns, &local)));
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
            && holds_the_fields(xp, e)
    };
    let measured = tree.name == xp.nodes[top].xml_name
        && tree.attrs.is_empty()
        && tree.children.iter().all(|c| matches!(c, Node::Elem(_)))
        && tree.elements().next().is_some()
        && tree.elements().all(row);
    if !measured {
        return None;
    }
    fn renamed(e: &Elem, prefix: &str, uri: &str) -> Elem {
        let mut out = e.clone();
        out.name = format!("{prefix}:{}", e.name);
        out.ns = uri.to_string();
        out.children = e
            .children
            .iter()
            .map(|c| match c {
                Node::Elem(c) => Node::Elem(renamed(c, prefix, uri)),
                Node::Text(t) => Node::Text(t.clone()),
            })
            .collect();
        out
    }
    Some(renamed(&tree, prefix, uri))
}

/// Whether the elements of `row` are the port's field elements, each once, in the port's order, with nothing below them.
fn holds_the_fields(xp: &ir::XmlPort, row: &Elem) -> bool {
    let fields = xp
        .nodes
        .iter()
        .filter(|n| n.parent == Some(1) && n.kind == ir::XmlNodeKind::Field);
    row.elements().all(|c| c.elements().next().is_none())
        && row
            .elements()
            .map(|c| c.name.clone())
            .eq(fields.map(|f| f.xml_name.clone()))
}

/// How `walk_tree` names the elements of its tree.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Names {
    /// As the document writes them, with the namespace each is in (`Elem::ns`): the tree `Sequence::accept_resolved` reads.
    Written,
    /// With the port's prefix of their namespace (`p:Name`), a foreign one by its local name and an `xmlns`: the tree the
    /// generic import reads (`fields_only_rows`, main's answer).
    PortPrefix,
}

/// The tree `Decision::Walk` reads for `root`, `None` for a document the probe does not measure. A declaration is no input
/// (`Spelling::Written`): it only binds the prefix of an attribute. An attribute prefixed into a namespace of the port is
/// named with the port's prefix of that namespace; it is measured on a row only (`undeclared_attribute`). An element below a
/// field element and an attribute of a field element are measured in two forms (`field_content_measured`).
fn walk_tree(xp: &ir::XmlPort, root: &Elem, names: Names) -> Option<Elem> {
    fn resolve(xp: &ir::XmlPort, e: &Elem, scope: &[(String, String)], depth: usize, names: Names) -> Option<Elem> {
        let mut scope = scope.to_vec();
        let two_prefixes = xp.namespaces.len() == 2;
        for (name, value) in &e.attrs {
            match name.strip_prefix("xmlns:") {
                Some(p) => scope.insert(0, (p.to_string(), value.clone())),
                // A declaration of the root and a default namespace on a prefixed element are not measured: main's answer. On
                // a port with two prefixes an unprefixed element below the root is read in the namespace it declares,
                // whichever it is, empty included (XpDefaultNsMatrix.al `H_emp_*`, `H_gate_*`, corpus PR 2281, ports
                // 62892, 62897, 62899). On a port with one prefix no cell measures that: only `default_ns_measured`.
                None if name == "xmlns" => {
                    let prefixed = e.name.contains(':');
                    // No cell declares a prefix beside the default namespace of a row or field element (`H_gate_attr_row` has an
                    // attribute `a` beside it): main's answer.
                    let alone = e.attrs.iter().all(|(n, _)| !n.starts_with("xmlns:"))
                        // A row with an attribute beside its default namespace is measured with unprefixed field elements and
                        // every namespace of the port declared on the root (`H_gate_attr_row`, port 62892).
                        && (e.attrs.len() == 1
                            || depth != 1
                            || (e.elements().all(|c| !c.name.contains(':'))
                                && xp.namespaces.iter().all(|(q, _)| scope.iter().any(|(p, _)| p == q))));
                    let served = names == Names::Written
                        && depth >= 1
                        && !prefixed
                        && alone
                        && (two_prefixes || default_ns_measured(xp, e, value));
                    if !served && (depth == 0 || !value.is_empty() || !prefixed) {
                        return None;
                    }
                }
                None => {}
            }
        }
        // On a port with one prefix, an unprefixed element that inherits a default namespace carries no attribute either.
        if !two_prefixes && !e.name.contains(':') && !e.ns.is_empty() && e.attrs.iter().any(|(n, _)| n != "xmlns") {
            return None;
        }
        // The port's prefix of the namespace that `p` is bound to here, with that namespace.
        let port_name = |p: &str| {
            let (_, ns) = scope.iter().find(|(q, _)| q == p)?;
            Some((
                xp.namespaces.iter().find(|(_, u)| u == ns).map(|(q, _)| q.clone()),
                ns.clone(),
            ))
        };
        // An element below a field element and an attribute of a field element: `field_content_measured`, else main's answer.
        let text_only = |f: &Elem| f.elements().next().is_none() && f.attrs.iter().all(|(n, _)| declares_namespace(n));
        let measured = |(at, f): (usize, &Elem)| {
            text_only(f) || (at == 0 && names == Names::Written && field_content_measured(xp, f))
        };
        if depth == 1 && !e.elements().enumerate().all(measured) {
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
        let (name, foreign) = match (names, e.name.split_once(':')) {
            (Names::PortPrefix, Some((p, local))) => match port_name(p)? {
                (Some(q), _) => (format!("{q}:{local}"), None),
                (None, ns) => (local.to_string(), Some(ns)),
            },
            _ => (e.name.clone(), None),
        };
        let mut out = Elem::new(&name);
        if names == Names::Written {
            out.ns = e.ns.clone();
        }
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
        if let Some(ns) = foreign {
            out.attrs.push(("xmlns".into(), ns));
        }
        out.self_closed = e.self_closed;
        out.text_source = e.text_source;
        for c in &e.children {
            out.children.push(match c {
                Node::Elem(c) => Node::Elem(resolve(xp, c, &scope, depth + 1, names)?),
                Node::Text(t) => Node::Text(t.clone()),
            });
        }
        Some(out)
    }
    text_measured(xp, root)
        .then(|| resolve(xp, root, &[], 0, names))
        .flatten()
}

/// Whether the unprefixed element `e` of a port with one prefix, which declares the default namespace `uri`, is one the probe
/// measured: `uri` is a namespace of the port or `FOREIGN` (corpus PR 2263, XpDefaultNsShapes.al), and the element carries no other attribute.
fn default_ns_measured(xp: &ir::XmlPort, e: &Elem, uri: &str) -> bool {
    e.attrs.len() == 1 && (uri == FOREIGN || xp.namespaces.iter().any(|(_, u)| u == uri))
}

/// Whether the rest of the document is still checked against the schema after a Break in OnAfterInitRecord of a row element
/// (`Row::InitBroke`), as BC does (XpDefaultNsMatrix.al `H_brk1_*`, `D_T3_tp_r2_brk1`, `D_T3_f2_r2_brk1`, xmlport 62899, corpus
/// PR 2281): a strict `Prefixed` port with two prefixes and a document `xp_import_prefixed` walked. A Break anywhere else, a
/// document it declined and any other port keep main's answer: the import ends at the Break.
pub(super) fn break_measured(schema: &Schema) -> bool {
    let xp = schema.xp();
    let measured = schema.resolves() && layout(xp) == Some(Layout::Prefixed) && !xp.use_lax && xp.namespaces.len() == 2;
    if measured {
        assume(Assumption::XmlportPrefixedImport);
    }
    measured
}

/// Whether the document `root`, which declares a default namespace below its root, holds no text beside elements other than
/// white space: white space between the elements changes nothing (XpDefaultNsMatrix.al `H_gate_ws_dflt`, `H_gate_ws_dflt_lax`,
/// corpus PR 2281); other text beside elements is not measured, main's answer.
fn text_measured(xp: &ir::XmlPort, root: &Elem) -> bool {
    fn declares(e: &Elem) -> bool {
        e.elements()
            .any(|c| (!c.name.contains(':') && c.attr("xmlns").is_some_and(|d| !d.is_empty())) || declares(c))
    }
    fn mixed(e: &Elem, white_space_counts: bool) -> bool {
        // The cells with white space between the elements are of ports with two prefixes (`H_gate_ws_*`).
        let text = e
            .children
            .iter()
            .any(|c| matches!(c, Node::Text(t) if white_space_counts || !t.trim().is_empty()));
        (text && e.elements().next().is_some()) || e.elements().any(|c| mixed(c, white_space_counts))
    }
    !declares(root) || !mixed(root, xp.namespaces.len() != 2)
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
    // Main read only the port without triggers as a `FieldsOnly` layout: the port with the two insert triggers is answered
    // by `xp_import_prefixed`, a document it declines keeps main's answer (no renaming here).
    if !triggerless(xp) || !matches!(layout(xp), Some(Layout::FieldsOnly { .. })) || !rows_only {
        return root;
    }
    match walk_tree(xp, &root, Names::PortPrefix) {
        Some(mut tree) => {
            assume(Assumption::XmlportPrefixedImport);
            tree.attrs = root.attrs;
            tree
        }
        None => root,
    }
}

/// Whether the namespace declarations below the root of `root` are exactly those of a cell of a `FieldsOnly` port with the two
/// insert triggers (XpDefaultNsMatrix.al:7883-7943 `H_fo_*`, corpus PR 2281, xmlport 62929, `uri` its namespace). A row
/// that binds the port's uri to another prefix is measured by `H_fo_x_row` (first field in that prefix, second in the port's),
/// a field that does by `H_fo_x_field` (the first, no declaration elsewhere), a default namespace on a field by `H_fo_dflt_field`
/// (the first, unprefixed) and on a row by `H_fo_dflt_row` (every field unprefixed). A row that binds the port's prefix to another
/// uri, with all fields of the port in their order in that prefix, is pinned by corpus:"LT XpW Import"/FieldsOnly_ChildNaming_Positions `p bound to urn:other
/// on the row`. Any other declaration: main's answer.
fn declarations_measured(xp: &ir::XmlPort, root: &Elem, uri: &str) -> bool {
    let Some((port, _)) = xp.namespaces.iter().find(|(_, u)| u == uri) else {
        return false;
    };
    let decls = |e: &Elem| {
        e.attrs
            .iter()
            .filter(|(n, _)| declares_namespace(n))
            .cloned()
            .collect::<Vec<_>>()
    };
    let bound = |d: &[(String, String)]| match d {
        [(n, v)] if v == uri => n.strip_prefix("xmlns:").map(str::to_string),
        _ => None,
    };
    let prefixed_with = |e: &Elem, q: &str| e.name.strip_prefix(q).is_some_and(|r| r.starts_with(':'));
    root.elements().all(|row| {
        let fields: Vec<&Elem> = row.elements().collect();
        let field_decls: Vec<Vec<(String, String)>> = fields.iter().map(|f| decls(f)).collect();
        let row_decls = decls(row);
        let none = |d: &Vec<(String, String)>| d.is_empty();
        if row_decls.is_empty() && field_decls.iter().all(none) {
            return true;
        }
        if row_decls.is_empty() {
            let (first, rest) = field_decls.split_first().expect("a declaration is on a field");
            return rest.iter().all(none)
                && match bound(first) {
                    Some(q) => prefixed_with(fields[0], &q),
                    None => {
                        first.as_slice() == [("xmlns".to_string(), uri.to_string())] && !fields[0].name.contains(':')
                    }
                };
        }
        let rebinds_port =
            matches!(&row_decls[..], [(n, v)] if v != uri && !v.is_empty() && n.strip_prefix("xmlns:") == Some(port));
        if rebinds_port {
            let nodes = xp.nodes.iter().filter(|n| n.kind == ir::XmlNodeKind::Field);
            let names: Vec<&str> = nodes.map(|n| n.xml_name.as_str()).collect();
            let written: Vec<&str> = fields.iter().filter_map(|f| f.name.split(':').nth(1)).collect();
            return field_decls.iter().all(none) && fields.iter().all(|f| prefixed_with(f, port)) && written == names;
        }
        field_decls.iter().all(none)
            && match bound(&row_decls) {
                Some(q) => {
                    fields.len() == xp.nodes.len() - 2 && prefixed_with(fields[0], &q) && prefixed_with(fields[1], port)
                }
                None => {
                    row_decls.as_slice() == [("xmlns".to_string(), uri.to_string())]
                        && fields.iter().all(|f| !f.name.contains(':'))
                }
            }
    })
}

/// The one default namespace of an unprefixed root that the probe measured outside the port's own (`G_*_R5_*`): the port's
/// root is not found in it. An unprefixed root in another uri is not measured: main's answer.
const FOREIGN: &str = "urn:z";

/// Main refuses a document with a row that binds the port's prefix to another uri when no pinned cell covers it.
const ENDED_BEFORE_REBOUND_ROW: &str =
    "XmlPort import that ended before a row that binds the port's prefix to another namespace (not pinned)";

impl Session {
    /// An import into a port of a measured `layout` that this module answers, `None` to keep the rules of `import_xml.rs`.
    /// The root is decided before the first row (`decide`); each element below it is read when the import reaches it
    /// (`Sequence::accept_resolved`).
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
            // A strict port whose field elements alone carry the prefix: its root is read like an unprefixed one, its rows and
            // fields by the same per-element rule as a `Prefixed` port (XpDefaultNsMatrix.al:8308 `H_fo_*`, corpus PR 2281;
            // XpPrefixedImport.al:447 "LT XpP Import Fields Only"). A document the walk does not measure keeps `import_xml.rs`.
            Layout::FieldsOnly { uri, .. } => {
                // Measured on the port with exactly OnBeforeInsertRecord and OnAfterInsertRecord on the table element (XpDefaultNsMatrix.al
                // `H_fo_*`, xmlport 62929); the port without triggers keeps main's answer until it is measured (issue 10890).
                if triggerless(xp) {
                    return None;
                }
                let root = al_builtins::xmlport::parse_prefixed_root(text, "", "").ok()?;
                if root.name != xp.nodes[top].xml_name {
                    return None;
                }
                // A field element that binds a prefix to another uri is measured by no cell (`H_fo_*` bind the port's uri only):
                // main's answer, by `Naming::keeps_main` in the generic path.
                if root
                    .elements()
                    .flat_map(|row| row.elements())
                    .any(|f| binds_other_uri(f, [uri].into_iter()))
                {
                    return None;
                }
                if !declarations_measured(xp, &root, uri) {
                    return None;
                }
                let tree = walk_tree(xp, &root, Names::Written)?;
                // The port's own document imports by its written names, without the assumption, as before this module read
                // the layout (XpPrefixedImport.al:447 `doc 8`). The assumption is passed where the namespace an element is in
                // decides: at a declaration below the root here, at another spelling or a schema error in
                // `Sequence::accept_resolved`.
                let rebinds = root.elements().any(|row| binds_other_uri(row, [uri].into_iter()));
                if rebinds && self.xp_may_end_early(inst, schema, &tree) {
                    return None;
                }
                if root.elements().any(declares_below) {
                    assume(Assumption::XmlportPrefixedImport);
                }
                schema.walked.set(true);
                let result = self.xp_import_container(inst, schema, top, &tree);
                return Some(match rebinds {
                    true => self.xp_early_end(result, Signal::unsupported(ENDED_BEFORE_REBOUND_ROW)),
                    false => result,
                });
            }
            _ => return None,
        }
        let node = schema.node(top);
        let prefix = node.ns_prefix.as_deref()?;
        let (_, uri) = xp.namespaces.iter().find(|(q, _)| q == prefix)?;
        let root = al_builtins::xmlport::parse_prefixed_root(text, prefix, uri);
        if matches!(root, Err(ReadFailure::Malformed(_))) {
            return self.xp_import_broken(inst, schema, top, text, (prefix, uri));
        }
        match decide(xp, top, root, text)? {
            Decision::Fail(e) => {
                assume(Assumption::XmlportPrefixedImport);
                Some(Err(e))
            }
            Decision::Walk(tree) => {
                let bad_field = (tree.elements().flat_map(Elem::elements))
                    .any(|f| !f.attrs.is_empty() || f.elements().next().is_some());
                if bad_field && self.xp_may_end_early(inst, schema, &tree) {
                    return None;
                }
                assume(Assumption::XmlportPrefixedImport);
                schema.walked.set(true);
                let result = self.xp_import_container(inst, schema, top, &tree);
                Some(match bad_field {
                    true => self.xp_early_end(result, empty_prefix_error()),
                    false => result,
                })
            }
        }
    }
}
